class_name Lingering
extends Node3D
## Spells that stay on the battlefield: walls of flame, storms, banks of fog and
## the Augur's and Druid's birds for a few turns, and swamps until something dries
## them.

## Paths that avoid a peril keep this much further from it than it reaches,
## because path points are up to a third of a metre from the real route.
const BERTH := 0.35
## The most swamps that the ground's shader can show.
const MOST_SWAMPS := 24

var battle: Battle
## All of them, and the same by kind, because fog is looked through hundreds of times
## for every step that somebody takes.
var _all: Array[LastingSpell] = []
var _by_kind: Dictionary[Script, Array] = {}
## Those of them that hurt people.
var _perils: Array[Peril] = []
## Places to stand or walk that are on fire or in a storm, as nodes of the walkable area.
var hot := {}
## Places on the grid where the river runs, once they have been looked for.
var _riverbed := PackedVector3Array()
## See waters_from.
var _waters: Inundation
var _waters_version := 0


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Puts something new on the map, and lets everything there answer it. Whoever adds
## several at once can leave the ground until the end, and see to it themselves.
func add(spell: LastingSpell, changes_ground := true) -> void:
	_all.append(spell)
	of(spell.kind()).append(spell)
	if spell is Peril:
		_perils.append(spell)
	add_child(spell.view)
	spell.arrive()
	for other in every():
		if other != spell:
			other.meet(spell)
	if changes_ground:
		spell.change_ground()


## Takes something away for good.
func remove(spell: LastingSpell) -> void:
	_all.erase(spell)
	of(spell.kind()).erase(spell)
	if spell is Peril:
		_perils.erase(spell)
	spell.vanish()
	spell.change_ground()


func every() -> Array[LastingSpell]:
	return _all.duplicate()


## Everything of one kind, which is the class of any lasting spell. Smoke counts as
## fog. It isn't a copy, so nobody else may change it.
func of(kind: Script) -> Array:
	if kind not in _by_kind:
		_by_kind[kind] = Array([], TYPE_OBJECT, &"RefCounted", kind)
	return _by_kind[kind]


## Counts down at the start of each of the player's turns. This takes a few frames if
## the ground changes, and none if it doesn't.
func pass_turn() -> void:
	for spell in every():
		if spell.turns != LastingSpell.FOREVER:
			spell.turns -= 1
			if spell.turns <= 0:
				remove(spell)
				await spell.leave_behind()


## What there is at a spot, for the player.
func describe(p: Vector3) -> String:
	var lines := PackedStringArray()
	for spell in every():
		var line := spell.describe(p)
		if line and line not in lines:
			lines.append(line)
	if battle.nav.drag_at(p) == Elements.WADE_COST:
		lines.append(slowness("Shallow water", Elements.WADE_COST))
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
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z).limit_length(Elements.FLAME_LENGTH)
	var steps := ceili(flat.length() / Elements.FLAME_STEP)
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


func flames_at(p: Vector3) -> Array:
	return of(WallOfFlame).filter(func(flame: WallOfFlame) -> bool: return flame.covers(p))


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
	for peril in _perils:
		if peril.is_fanned(path, eye):
			found[peril] = peril.tongues(path, eye)
	return found


# --- Storms ---

func raise_storm(at: Vector3, data: Dictionary, by := Unit.Team.WIZARDS) -> StormCloud:
	var storm := StormCloud.new(battle, at, data, by)
	add(storm)
	return storm


func storms_at(p: Vector3) -> Array:
	return of(StormCloud).filter(func(storm: StormCloud) -> bool: return storm.covers(p))


# --- Whatever hurts those who are in it ---

func perils() -> Array[Peril]:
	return _perils.duplicate()


func perils_at(p: Vector3) -> Array[Peril]:
	return _perils.filter(func(peril: Peril) -> bool: return peril.covers(p))


## Whether somebody could stay there.
func is_safe(p: Vector3) -> bool:
	return not _perils.any(func(peril: Peril) -> bool: return peril.menaces(p))


## Hurts someone who is in a fire or a storm, once for each that isn't in `already`.
func suffer(unit: Unit, already: Array[Peril] = []) -> void:
	if unit.sent_by:
		return
	for crows: CrowMob in of(CrowMob).duplicate():
		crows.leave_if_they_must()
	for peril in perils_at(unit.global_position):
		if peril in already or not unit.alive or unit.fireproof and peril is not StormCloud:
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
	for peril in _perils:
		peril.find_nodes(found)
	hot = found


## How far out of the way someone would go rather than be hurt, in metres.
func dread(unit: Unit) -> float:
	var worst := 0
	for peril in _perils:
		worst = maxi(worst, peril.damage)
	return Elements.FLAME_DREAD * (5.0 if worst >= unit.hp or unit.nerve.is_shaken() else 1.0)


## How much worse a place is for whatever would hurt somebody there.
func dread_at(p: Vector3) -> float:
	var sum := 0.0
	for peril in _perils:
		sum += peril.dread_at(p)
	return sum


# --- Fog ---

func spread_fog(at: Vector3, data: Dictionary, suspect := true) -> void:
	add(FogBank.new(battle, at, data, suspect))
	battle.watch.beware_of_fog()


## Where a gust blown towards a point would go.
func gust_path(from: Vector3, towards: Vector3) -> PackedVector3Array:
	var along := Vector3(towards.x - from.x, 0.0, towards.z - from.z).normalized()
	return PackedVector3Array([from, from + along * Abilities.ALL["gust"]["range"]])


## Whether there is fog or smoke in a gust's way.
func is_fog_across(path: PackedVector3Array) -> bool:
	return of(FogBank).any(func(fog: FogBank) -> bool: return fog.is_across(path))


func in_fog(p: Vector3) -> bool:
	return of(FogBank).any(func(fog: FogBank) -> bool: return fog.covers(p))


## Whether somebody would choke on smoke there. Those who never need energy have
## none to lose by it.
func chokes(unit: Unit, p: Vector3) -> bool:
	return unit.sent_by == null and unit.needs_energy() and of(FogBank).any(func(fog: FogBank) -> bool: return fog is SmokeBank and fog.covers(p))


## The banks of fog that an explosion there would blow away.
func scattered_by(blast: Vector3) -> Array:
	return of(FogBank).filter(func(fog: FogBank) -> bool: return fog.is_scattered_by(blast))


## Whether there is too much fog between two points to see through.
func hides(from: Vector3, to: Vector3) -> bool:
	var thickness := 0.0
	for fog: FogBank in of(FogBank):
		thickness += fog.between(from, to)
	return thickness > Elements.FOG_SIGHT


## The swamps that somebody made, as {"at", "radius"}, and not those of the land. A
## flood that hasn't gone yet will have left its own.
func made_swamps() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for swamp: Swamp in of(Swamp):
		if not swamp.natural:
			made.append({"at": swamp.at, "radius": swamp.radius})
	for flood: Flood in of(Flood):
		made.append_array(flood.marshes())
	return made


# --- Swamp ---

func make_swamp(at: Vector3, radius: float, natural := false, along := Vector3.ZERO) -> void:
	var swamp := Swamp.new(battle, at, radius, natural, along)
	add(swamp)
	swamp.well_up()


## Called when a swamp or the ground changes. Bridges and their wrecks change
## what can be waded.
func find_slow_ground() -> void:
	var found := _shallows()
	for flood: Flood in of(Flood):
		flood.find_shallows(found)
	for swamp: Swamp in of(Swamp):
		var r := ceili((swamp.radius + swamp.along.length()) / NavField.CELL)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var p := swamp.at + Vector3(dx, 0, dz) * NavField.CELL
				if not swamp.covers(p) or not battle.map.is_soft(p):
					continue
				p.y = battle.map.surface_height(p)
				var id := battle.nav.node_at(p, 1.0)
				if id >= 0:
					found[id] = Elements.MIRE_COST
	battle.nav.slow = found
	for light: BogLight in of(BogLight).duplicate():
		light.keep_to_bog()


## The nodes in a stream, a ford or the wreck of a bridge, and what they cost.
func _shallows() -> Dictionary:
	var found := {}
	var river := battle.map.river
	if river == null or river.frozen:
		return found
	if _riverbed.is_empty():
		# The river never moves, so where it runs is only worked out once.
		var cells := int(battle.map.half_size / NavField.CELL)
		for z in range(-cells, cells + 1):
			for x in range(-cells, cells + 1):
				var p := Vector3(x, 0, z) * NavField.CELL
				if river.out(Vector2(p.x, p.z)) < 0.0:
					_riverbed.append(p)
	for p in _riverbed:
		for id in battle.nav.nodes_over(p):
			if river.is_waded(battle.nav.position_of(id)):
				found[id] = Elements.WADE_COST
	return found


# --- Flood ---

## What a flood of that size would do round a place. The player asks this again with
## every move of the mouse, so the last answer is kept while the ground is the same.
func waters_from(at: Vector3, radius: float) -> Inundation:
	if _waters == null or _waters.at != at or _waters.radius != radius or _waters_version != battle.nav.version:
		_waters = Inundation.new(battle.map, at, radius)
		_waters_version = battle.nav.version
	return _waters


## Whether a flood is too deep to stand in there, whatever the water was before.
func is_drowned(p: Vector3) -> bool:
	return of(Flood).any(func(flood: Flood) -> bool: return flood.waters.drowns(p))


## What the player is told about ground that takes so many times the movement.
func slowness(what: String, times: float) -> String:
	if battle.selected and battle.selected.is_at_home_in_water():
		return "%s: doesn't slow %s" % [what, battle.selected.title]
	return "%s: %d times the movement to cross" % [what, roundi(times)]


func paint_swamps() -> void:
	# The shader has no room for more.
	var shown := of(Swamp).slice(-MOST_SWAMPS)
	var ends := PackedVector4Array()
	var radii := PackedFloat32Array()
	for swamp: Swamp in shown:
		var from := swamp.at - swamp.along
		var to := swamp.at + swamp.along
		ends.append(Vector4(from.x, from.z, to.x, to.z))
		radii.append(swamp.spread)
	var ground := Masonry.material("ground")
	ground.set_shader_parameter("swamp_count", shown.size())
	ends.resize(MOST_SWAMPS)
	radii.resize(MOST_SWAMPS)
	ground.set_shader_parameter("swamps", ends)
	ground.set_shader_parameter("swamp_radii", radii)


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
	return of(WatchingBirds).any(func(sight: WatchingBirds) -> bool: return sight.caster.team == by and sight.covers(p))


## Whether an Augur close to `unit` can guide its spell to someone that the
## Augur's own birds are watching.
func guided(unit: Unit, target: Unit) -> bool:
	return of(WatchingBirds).any(func(sight: WatchingBirds) -> bool:
		return sight.caster.alive and sight.caster.team == unit.team and sight.covers(target.global_position) \
				and sight.caster.global_position.distance_to(unit.global_position) <= Rules.GUIDE_REACH)


# --- Crows ---

func mob(caster: Unit, target: Unit, data: Dictionary) -> void:
	add(CrowMob.new(battle, caster.eye(), target, data))


## Has any crows around someone tear at them, at the start of their turn.
func peck(unit: Unit) -> void:
	for crows: CrowMob in of(CrowMob).duplicate():
		if crows.target == unit and unit.alive:
			crows.peck()


func _process(_delta: float) -> void:
	for crows: CrowMob in of(CrowMob).duplicate():
		if not crows.target.alive:
			remove(crows)


## Why crows won't go near a spot, or empty if they will.
func keeps_crows_off(p: Vector3) -> String:
	for spell in _all:
		if spell.keeps_off_crows() and spell.covers(p):
			return "Crows won't fly into %s" % spell.keeps_off_crows()
	return ""


func crows_left(unit: Unit) -> String:
	for crows: CrowMob in of(CrowMob):
		if crows.target == unit:
			return "Mobbed by crows: %s" % crows.left()
	return ""
