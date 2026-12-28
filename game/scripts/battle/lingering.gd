class_name Lingering
extends Node3D
## Spells that stay on the battlefield: walls of flame, storms, banks of fog and
## the Augur's and Druid's birds for a few turns, and swamps until something dries
## them.

## Paths that avoid a peril keep this much further from it than it reaches,
## because path points are up to a third of a metre from the real route.
const BERTH := 0.35

var battle: Battle
var flames: Array[WallOfFlame] = []
var storms: Array[StormCloud] = []
var fogs: Array[FogBank] = []
## Buildings and scenery on fire. See Fires.
var blazes: Array[Blaze] = []
var swamps: Array[Swamp] = []
var sights: Array[WatchingBirds] = []
var mobs: Array[CrowMob] = []
## All of them, by class. Each kind has a list of its own, because fog is looked
## through hundreds of times for every step that somebody takes.
var _lists := {WallOfFlame: flames, StormCloud: storms, Blaze: blazes, FogBank: fogs, SmokeBank: fogs, Swamp: swamps, WatchingBirds: sights, CrowMob: mobs}
## Places to stand or walk that are on fire or in a storm, as nodes of the walkable area.
var hot := {}


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Puts something new on the map, and lets everything there answer it.
func add(spell: LastingSpell) -> void:
	_lists[spell.get_script()].append(spell)
	add_child(spell.view)
	var blaze := spell as Blaze
	if blaze:
		blaze.smoke = SmokeBank.new(battle, blaze)
		add(blaze.smoke)
	for other in every():
		if other != spell:
			other.meet(spell)
	spell.change_ground()


## Takes something away for good.
func remove(spell: LastingSpell) -> void:
	_lists[spell.get_script()].erase(spell)
	spell.vanish()
	spell.change_ground()


func every() -> Array[LastingSpell]:
	var found: Array[LastingSpell] = []
	for kind: Script in _lists:
		# Smoke is kept with the fog.
		if kind != SmokeBank:
			found.append_array(_lists[kind])
	return found


## Counts down at the start of each of the player's turns.
func pass_turn() -> void:
	for spell in every():
		if spell.turns != LastingSpell.FOREVER:
			spell.turns -= 1
			if spell.turns <= 0:
				remove(spell)


## What there is at a spot, for the player.
func describe(p: Vector3) -> String:
	var lines := PackedStringArray()
	for spell in every():
		var line := spell.describe(p)
		if line and line not in lines:
			lines.append(line)
	return "\n".join(lines)


## Hides whatever is on floors that are hidden.
func show_by_level() -> void:
	for spell in every():
		spell.show_on_floor()


## Lets fire at these points do what it does to everything within `reach`.
## Buildings and scenery catch fire, if it `burns`. Returns whether it
## ended any of the rest.
func heat(points: PackedVector3Array, reach: float, burns := true) -> bool:
	if burns:
		battle.fires.ignite(points, reach + Fires.LICKS, battle.harm.culprit)
	var ended := false
	for spell in every():
		ended = spell.heat(points, reach) or ended
	return ended


## Lets a gust blow through everything on its path.
func blow(path: PackedVector3Array) -> void:
	for spell in every():
		spell.blow(path)


func _ready() -> void:
	# The ground's material outlives a battle, and may remember the last one.
	paint_swamps()


# --- Wall of flame ---

## Where a wall of flame would burn between two points. It follows the ground
## and stops at the first thing in its way.
func flame_line(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z).limit_length(Rules.FLAME_LENGTH)
	var steps := ceili(flat.length() / Rules.FLAME_STEP)
	var y := from.y
	for i in steps + 1:
		var p := from + flat * (float(i) / maxi(1, steps))
		p.y = y
		p = battle.nav.ground_below(p, 0.9, 2.0)
		if battle.nav.node_at(p) < 0:
			break
		y = p.y
		if not every().any(func(spell: LastingSpell) -> bool: return spell.soaks(p)):
			points.append(p)
	return points


func flames_at(p: Vector3) -> Array[WallOfFlame]:
	return flames.filter(func(flame: WallOfFlame) -> bool: return flame.covers(p))


## `by` is the side that is to blame for whomever it burns.
func light_flames(points: PackedVector3Array, data: Dictionary, by := Unit.Team.WIZARDS) -> WallOfFlame:
	var flame := WallOfFlame.new(battle, points, data)
	flame.by = by
	add(flame)
	return flame


## What a gust going that way from `eye` would do to fires: the tongues that it
## would blow out of each one that it reaches, which may be none.
func fanned(path: PackedVector3Array, eye: Vector3) -> Dictionary[Peril, Array]:
	var found: Dictionary[Peril, Array] = {}
	if path[0].is_equal_approx(path[1]):
		return found
	for peril in perils():
		if peril.is_fanned(path, eye):
			found[peril] = peril.tongues(path, eye)
	return found


# --- Storms ---

func raise_storm(at: Vector3, data: Dictionary, by := Unit.Team.WIZARDS) -> StormCloud:
	var storm := StormCloud.new(battle, at, data, by)
	add(storm)
	return storm


func storms_at(p: Vector3) -> Array[StormCloud]:
	return storms.filter(func(storm: StormCloud) -> bool: return storm.covers(p))


# --- Whatever hurts those who are in it ---

func perils() -> Array[Peril]:
	var found: Array[Peril] = []
	found.append_array(flames)
	found.append_array(storms)
	found.append_array(blazes)
	return found


func perils_at(p: Vector3) -> Array[Peril]:
	return perils().filter(func(peril: Peril) -> bool: return peril.covers(p))


## Whether somebody could stay there.
func is_safe(p: Vector3) -> bool:
	return not perils().any(func(peril: Peril) -> bool: return peril.menaces(p))


## Hurts someone who is in a fire or a storm, once for each that isn't in `already`.
func suffer(unit: Unit, already: Array[Peril] = []) -> void:
	for crows: CrowMob in mobs.duplicate():
		crows.leave_if_they_must()
	for peril in perils_at(unit.global_position):
		if peril in already or not unit.alive:
			continue
		already.append(peril)
		if unit.spotted:
			battle.hud.say("%s %s for %d" % [unit.title, peril.deed(), peril.damage])
			peril.show_harm(unit)
		battle.harm.hurt(unit, peril.damage, peril.by)
		if unit.alive and unit.team == Unit.Team.FOE:
			battle.watch.alarm(unit, peril.middle())


## Called when fires, storms or the ground under them change.
func find_hot_ground() -> void:
	var found := {}
	for peril in perils():
		peril.find_nodes(found)
	hot = found


## How far out of the way someone would go rather than be hurt, in metres.
func dread(unit: Unit) -> float:
	var worst := 0
	for peril in perils():
		worst = maxi(worst, peril.damage)
	return Rules.FLAME_DREAD * (5.0 if worst >= unit.hp or unit.is_shaken() else 1.0)


## How much worse a place is for whatever would hurt somebody there.
func dread_at(p: Vector3) -> float:
	var sum := 0.0
	for peril in perils():
		sum += peril.dread_at(p)
	return sum


# --- Fog ---

func spread_fog(at: Vector3, data: Dictionary, suspect := true) -> void:
	add(FogBank.new(battle, at, data, suspect))
	battle.watch.beware_of_fog()


## Where a gust blown towards a point would go.
func gust_path(from: Vector3, towards: Vector3) -> PackedVector3Array:
	var along := Vector3(towards.x - from.x, 0.0, towards.z - from.z).normalized()
	return PackedVector3Array([from, from + along * Rules.ABILITIES["gust"]["range"]])


## Whether there is fog or smoke in a gust's way.
func is_fog_across(path: PackedVector3Array) -> bool:
	return fogs.any(func(fog: FogBank) -> bool: return fog.is_across(path))


func in_fog(p: Vector3) -> bool:
	return fogs.any(func(fog: FogBank) -> bool: return fog.covers(p))


## Whether there is too much fog between two points to see through.
func hides(from: Vector3, to: Vector3) -> bool:
	var thickness := 0.0
	for fog in fogs:
		thickness += fog.between(from, to)
	return thickness > Rules.FOG_SIGHT


## The swamps that somebody made, as {"at", "radius"}, and not those of the land.
func made_swamps() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for swamp in swamps:
		if not swamp.natural:
			made.append({"at": swamp.at, "radius": swamp.radius})
	return made


# --- Swamp ---

func make_swamp(at: Vector3, radius: float, natural := false) -> void:
	var swamp := Swamp.new(battle, at, radius, natural)
	add(swamp)
	swamp.well_up()


## Called when a swamp or the ground under one changes.
func find_mire() -> void:
	var found := {}
	for swamp in swamps:
		var r := ceili(swamp.radius / NavField.CELL)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var p := swamp.at + Vector3(dx, 0, dz) * NavField.CELL
				if not swamp.covers(p) or not battle.map.is_soft(p):
					continue
				p.y = battle.map.surface_height(p)
				var id := battle.nav.node_at(p, 1.0)
				if id >= 0:
					found[id] = true
	battle.nav.mire = found


func paint_swamps() -> void:
	var shapes := PackedVector3Array()
	for swamp in swamps:
		shapes.append(Vector3(swamp.at.x, swamp.at.z, swamp.spread))
	var ground := Masonry.material("ground")
	# The shader has room for the latest twelve.
	shapes = shapes.slice(maxi(0, shapes.size() - 12))
	ground.set_shader_parameter("swamp_count", shapes.size())
	shapes.resize(12)
	ground.set_shader_parameter("swamps", shapes)


## People stand knee deep in swamp.
func sink_people(delta: float) -> void:
	for unit in battle.units:
		var depth := -unit.figure.depth_in_mire() if unit.alive and battle.nav.is_mired(unit.global_position) else 0.0
		if unit.figure.position.y != depth:
			unit.figure.position.y = move_toward(unit.figure.position.y, depth, delta * 0.7)


# --- Scrying ---

func scry(caster: Unit, at: Vector3, data: Dictionary) -> void:
	add(WatchingBirds.new(battle, caster, at, data))


## Whether that side's birds are watching a spot.
func scried(p: Vector3, by := Unit.Team.WIZARDS) -> bool:
	return sights.any(func(sight: WatchingBirds) -> bool: return sight.caster.team == by and sight.covers(p))


## Whether an Augur close to `unit` can guide its spell to someone that the
## Augur's own birds are watching.
func guided(unit: Unit, target: Unit) -> bool:
	return sights.any(func(sight: WatchingBirds) -> bool:
		return sight.caster.alive and sight.caster.team == unit.team and sight.covers(target.global_position) \
				and sight.caster.global_position.distance_to(unit.global_position) <= Rules.GUIDE_REACH)


# --- Crows ---

func mob(caster: Unit, target: Unit, data: Dictionary) -> void:
	add(CrowMob.new(battle, caster.eye(), target, data))


## Has any crows around someone tear at them, at the start of their turn.
func peck(unit: Unit) -> void:
	for crows: CrowMob in mobs.duplicate():
		if crows.target == unit and unit.alive:
			crows.peck()


func _process(_delta: float) -> void:
	for crows: CrowMob in mobs.duplicate():
		if not crows.target.alive:
			remove(crows)


## Why crows won't go near a spot, or empty if they will.
func keeps_crows_off(p: Vector3) -> String:
	for fog in fogs:
		if fog.covers(p):
			return "Crows won't fly into %s" % ("smoke" if fog is SmokeBank else "fog")
	if not storms_at(p).is_empty():
		return "Crows won't fly into a storm"
	return "" if flames_at(p).is_empty() and not blazes.any(func(blaze: Blaze) -> bool: return blaze.covers(p)) else "Crows won't fly into fire"


func crows_left(unit: Unit) -> String:
	for crows in mobs:
		if crows.target == unit:
			return "Mobbed by crows: %s" % crows.left()
	return ""
