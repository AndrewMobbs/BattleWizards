class_name Gunnery
extends RefCounted
## The bombard that witchfinders bring against a stronghold: where it stands, who serves
## it, and what it is fired at. It is in place before the battle, trained on a door from
## further off than spells carry well, so it must be silenced by going out to it.

## The gun is fired once in so many turns, from the first.
const LOADING := 2
## How many of the attackers serve it, and how near they have to be.
const CREW := 2
const AT_HAND := 3.0
## Nobody places it nearer to a wall than they must. Further than this is far enough.
const FAR_ENOUGH := 28.0
## Places this much worse than the best are as good, so that it isn't always the same.
const NEARLY := 2.0
## How far from the edge of the map it stands, and how much room it takes up.
const FROM_EDGE := 3.0
const ROOM := 2.4
## How far to the side of a door it can be, as the cosine of the angle.
const SQUARE_ON := 0.75
## It isn't fired where its own side stand so near.
const OWN_SIDE := 2.6
## How far from somebody on a wall it can strike and still be worth the powder.
const NEAR_MISS := 2.0
## What the powder does to those near it when the gun is broken.
const POWDER := 45
const POWDER_REACH := 3.5

var battle: Battle
var gun: Bombard
## The door that it was laid on.
var mark: Door
var crew: Array[Unit] = []
var _ready_on := 1


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Puts the gun and those who serve it in their places, if this enemy has one.
func bring_up() -> void:
	var mission := battle.setup.mission
	if mission == null or mission.enemy != Faction.WITCHFINDERS or not battle.siege.is_ours():
		return
	var at := _emplacement()
	if mark == null:
		return
	gun = Bombard.emplace(battle.map, at)
	gun.add_child(GunSign.new(self))
	await battle.harm.ground_changed(gun.global_position, ROOM)
	var men := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return not foe.is_chief and not foe.ability(foe.usual_attack()).get("melee", false))
	for i in mini(CREW, men.size()):
		var man: Unit = men[i]
		var place := battle.nav.node_at(gun.stations()[i], 1.5)
		if place < 0:
			continue
		man.global_position = battle.nav.ground_below(battle.nav.position_of(place))
		man.post = man.global_position
		man.on_wall = false
		man.face(mark.global_position)
		crew.append(man)


## Somewhere in plain view of a door, and as far as can be from every wall.
func _emplacement() -> Transform3D:
	var found: Array[Dictionary] = []
	var most := 0.0
	var edge := battle.map.half_size - FROM_EDGE
	for door in battle.siege.doors():
		var out := door.global_basis.z
		for x in range(-roundi(edge), roundi(edge) + 1, 2):
			for z in range(-roundi(edge), roundi(edge) + 1, 2):
				var p := Vector3(x, 0, z)
				var way := p - door.global_position
				way.y = 0.0
				if way.normalized().dot(out) < SQUARE_ON:
					continue
				var far := minf(battle.map.distance_to_house(p), FAR_ENOUGH) + way.normalized().dot(out)
				if far < most - NEARLY or not _has_room(p):
					continue
				p.y = battle.map.ground_height(p)
				var facing := Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), p)
				if _met(facing * Bombard.MOUTH, _middle(door)).get("collider") != door:
					continue
				most = maxf(most, far)
				found.append({"far": far, "at": facing, "door": door})
	found = found.filter(func(each: Dictionary) -> bool: return each["far"] >= most - NEARLY)
	if found.is_empty():
		return Transform3D()
	var chosen: Dictionary = found[battle.rng.randi() % found.size()]
	mark = chosen["door"]
	return chosen["at"]


## Whether there is level ground for it that people can get to, with nobody on it.
func _has_room(p: Vector3) -> bool:
	var level := battle.map.ground_height(p)
	for i in 8:
		var by := p + Vector3(ROOM * 0.75, 0, 0).rotated(Vector3.UP, i * TAU / 8)
		by.y = battle.map.ground_height(by)
		if absf(by.y - level) > 0.5 or battle.map.is_deep(by) or battle.nav.node_at(by, 0.6) < 0:
			return false
	return battle.units.all(func(unit: Unit) -> bool: return Vector2(unit.global_position.x - p.x, unit.global_position.z - p.z).length() > ROOM)


# --- Serving it ---

func can_fire() -> bool:
	return gun != null and not gun.spiked


## Whether somebody stays by the gun, whatever the rest of them do.
func serves(unit: Unit) -> bool:
	return can_fire() and unit in crew and unit.alive and not unit.nerve.broken and not unit.leaving and gun.gap_to(unit.global_position + Vector3.UP) < AT_HAND


func is_manned() -> bool:
	return crew.any(serves)


## What anyone can see of its state.
func describe() -> String:
	if gun.spiked:
		return "spiked"
	if not is_manned():
		return "nobody to fire it"
	return "loaded" if battle.turn >= _ready_on else "loading"


## Fires it at the start of the enemy's turn, if it is loaded and there is a mark.
func fire() -> void:
	if not is_manned() or battle.turn < _ready_on:
		return
	var at := _choose_mark()
	if at == Vector3.INF:
		return
	_ready_on = battle.turn + LOADING
	var gunner: Unit = crew.filter(serves)[0]
	var shot := Cast.new(battle, gunner, "bombard", at)
	battle.harm.blame(shot)
	battle.hud.say("The bombard fires")
	if battle.setup.camera:
		await battle.rig.frame(gun.global_position, at)
	battle.watch.noise(gun.global_position, Senses.BLAST_NOISE, gun.global_position)
	await battle.fx.bolts.loose("shot", gun.muzzle(), at, at, true)
	await shot.spell.happen(shot)
	battle.watch.look()
	battle.rig.unframe()
	battle.check_over()


## The door it was laid on, while that is shut. After that, or if their own people are
## in the way, whatever wall a wizard is sheltering behind.
func _choose_mark() -> Vector3:
	if is_instance_valid(mark) and mark.hp > 0 and not mark.is_open:
		var hit := _met(gun.muzzle(), _middle(mark))
		if hit.get("collider") == mark and _is_clear(hit["position"]):
			return hit["position"]
	var best := Vector3.INF
	var nearest := NEAR_MISS
	for wizard in battle.watch.targets():
		if not battle.warband.is_on_wall(wizard.global_position):
			continue
		var chest := wizard.global_position + Vector3.UP * 0.6
		var hit := _met(gun.muzzle(), chest)
		if hit.is_empty() or not (hit["collider"] is Piece and hit["collider"].can_crack()):
			continue
		if chest.distance_to(hit["position"]) < nearest and _is_clear(hit["position"]):
			nearest = chest.distance_to(hit["position"])
			best = hit["position"]
	return best


func _is_clear(at: Vector3) -> bool:
	return battle.living(Unit.Team.FOE).all(func(foe: Unit) -> bool: return foe.global_position.distance_to(at) > OWN_SIDE)


static func _middle(door: Door) -> Vector3:
	return door.global_transform * Vector3(0, minf(1.3, door.tall / 2.0), 0)


## The first solid thing on the way.
func _met(from: Vector3, to: Vector3) -> Dictionary:
	return battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to + from.direction_to(to) * 0.3, 1))


# --- Silencing it ---

func tasks(unit: Unit) -> Array[Dictionary]:
	if not can_fire() or unit.dragging or gun.gap_to(unit.global_position + Vector3.UP) >= Siege.ARMS_REACH:
		return []
	return [{"name": "Spike the bombard", "cost": Rules.HACK_COST, "reason": "not enough movement points" if unit.mp < Rules.HACK_COST else "", "act": spike.bind(unit)}]


func spike(unit: Unit) -> void:
	unit.mp -= Rules.HACK_COST
	unit.face(gun.global_position)
	if battle.siege.blow_of(unit):
		await unit.perform(battle.siege.blow_of(unit))
	gun.spiked = true
	battle.hud.say("%s drives a nail into the bombard. It won't fire again" % unit.title)


## What a blast there would do to it, in words, or nothing.
func harm_to(at: Vector3, radius: float, damage: int) -> String:
	if gun == null or gun.gap_to(at) >= radius * 0.75:
		return ""
	return "Breaks the bombard, and its powder goes up" if gun.hp <= damage else "Damages the bombard: %d of %d" % [damage, gun.hp]


## When the gun itself is broken, the powder beside it goes too.
func blow_up(destroyed: Array[Piece]) -> void:
	if gun == null or gun not in destroyed:
		return
	var at := gun.global_position + Vector3.UP * 0.6
	gun = null
	# It isn't a part of the place, so nobody finds it gone at the next visit.
	battle.map.lost.erase("")
	battle.fx.explosion(at, POWDER_REACH)
	battle.hud.say("The powder goes up, and the bombard with it")
	for unit in battle.units:
		if unit.alive and unit.global_position.distance_to(at) < POWDER_REACH:
			battle.harm.hurt(unit, POWDER)
