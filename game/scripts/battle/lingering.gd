class_name Lingering
extends Node3D
## Spells that stay on the battlefield: walls of flame, banks of fog and the
## Augur's and Druid's birds for a few turns, and swamps until something dries them.

## Paths that avoid a fire keep this far from its middle. It is wider than the
## fire, because path points are up to a third of a metre from the real route.
const FLAME_BERTH := Rules.FLAME_WIDTH + 0.35
## How far people and beasts sink into a swamp.
const MIRE_DEPTH := 0.38
const BEAST_DEPTH := 0.24

var battle: Battle
var flames: Array[Flame] = []
var fogs: Array[Fog] = []
var sights: Array[Sight] = []
var swamps: Array[Swamp] = []
var mobs: Array[Mob] = []
## Places to stand or walk that are on fire, as nodes of the walkable area.
var hot := {}


class Flame:
	var points := PackedVector3Array()
	var damage := 0
	var turns := 0
	var view: Node3D


	func middle() -> Vector3:
		return points[points.size() / 2]


class Fog:
	var at := Vector3.ZERO
	var radius := 0.0
	var turns := 0
	var view: Node3D
	## Whether the enemy would wonder what is in it.
	var suspect := true
	## Where gusts have blown through, as pairs of ends.
	var gaps := PackedVector3Array()


	func covers(p: Vector3) -> bool:
		return absf(p.y - at.y) < Rules.FOG_HEIGHT and Vector2(p.x - at.x, p.z - at.z).length() < radius and not in_gap(p)


	func in_gap(p: Vector3) -> bool:
		var flat := Vector2(p.x, p.z)
		for i in range(0, gaps.size(), 2):
			var nearest := Geometry2D.get_closest_point_to_segment(flat, Vector2(gaps[i].x, gaps[i].z), Vector2(gaps[i + 1].x, gaps[i + 1].z))
			if nearest.distance_to(flat) < Rules.GUST_WIDTH:
				return true
		return false


	## Metres of fog on a straight line between two points. The bank is a dome.
	func between(from: Vector3, to: Vector3) -> float:
		var squash := Vector3(1.0 / radius, 1.0 / Rules.FOG_HEIGHT, 1.0 / radius)
		var start := (from - at) * squash
		var along := (to - from) * squash
		var a := along.length_squared()
		if a < 0.000001:
			return 0.0
		var b := start.dot(along)
		var inside := b * b - a * (start.length_squared() - 1.0)
		if inside <= 0.0:
			return 0.0
		var root := sqrt(inside)
		var enter := clampf((-b - root) / a, 0.0, 1.0)
		var leave := clampf((-b + root) / a, 0.0, 1.0)
		var length := (leave - enter) * from.distance_to(to)
		if gaps.is_empty() or length <= 0.0:
			return length
		# Add up the parts that no gust has cleared.
		var steps := ceili(length / 0.4)
		var thick := 0
		for i in steps:
			if not in_gap(from.lerp(to, lerpf(enter, leave, (i + 0.5) / steps))):
				thick += 1
		return length * thick / steps


class Swamp:
	var at := Vector3.ZERO
	var radius := 0.0
	## How far it has spread so far, for the picture.
	var spread := 0.0
	var view: Node3D
	## Whether the land made it, and no spell.
	var natural := false


	func covers(p: Vector3) -> bool:
		return Vector2(p.x - at.x, p.z - at.z).length() < radius


class Sight:
	var caster: Unit
	var at := Vector3.ZERO
	var radius := 0.0
	var turns := 0
	var view: Node3D


	## It looks down from above, so height makes no difference.
	func covers(p: Vector3) -> bool:
		return Vector2(p.x - at.x, p.z - at.z).length() < radius


## Crows around one person.
class Mob:
	var target: Unit
	var damage := 0
	var fright := 0.0
	var turns := 0
	var view: Flock


func _init(for_battle: Battle) -> void:
	battle = for_battle


func _ready() -> void:
	# The ground's material outlives a battle, and may remember the last one.
	_paint_swamps()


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
		if not fogs.any(func(fog: Fog) -> bool: return fog.covers(p)):
			points.append(p)
	return points


func light_flames(points: PackedVector3Array, data: Dictionary) -> Flame:
	var flame := Flame.new()
	flame.points = points
	flame.damage = data["damage"]
	flame.turns = data["turns"]
	flame.view = battle.fx.flames(points)
	battle.fx.char_line(points)
	add_child(flame.view)
	flames.append(flame)
	find_hot_ground()
	return flame


func flames_at(p: Vector3) -> Array[Flame]:
	return flames.filter(func(flame: Flame) -> bool: return near(flame.points, p))


## Whether a fire made of these points would burn someone standing at `p`.
static func near(points: PackedVector3Array, p: Vector3) -> bool:
	for point in points:
		if absf(point.y - p.y) < 1.0 and Vector2(point.x - p.x, point.z - p.z).length() < Rules.FLAME_WIDTH:
			return true
	return false


## Burns someone who is in a fire, once for each fire that isn't in `already`.
func burn(unit: Unit, already: Array[Flame] = []) -> void:
	drive_off_crows()
	for flame in flames_at(unit.global_position):
		if flame in already or not unit.alive:
			continue
		already.append(flame)
		if unit.spotted:
			battle.hud.say("%s is burned for %d" % [unit.title, flame.damage])
		battle.hurt(unit, flame.damage)
		if unit.alive and unit.team == Unit.Team.FOE:
			battle.watch.alarm(unit, flame.middle())


## Called when fires or the ground under them change.
func find_hot_ground() -> void:
	var found := {}
	var r := ceili(FLAME_BERTH / NavField.CELL)
	for flame in flames:
		for point in flame.points:
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var id := battle.nav.node_at(point + Vector3(dx, 0, dz) * NavField.CELL, 1.0)
					if id >= 0:
						var gap := battle.nav.position_of(id) - point
						if Vector2(gap.x, gap.z).length() < FLAME_BERTH:
							found[id] = true
	hot = found


## How far out of the way someone would go rather than be burned, in metres.
func dread(unit: Unit) -> float:
	var worst := 0
	for flame in flames:
		worst = maxi(worst, flame.damage)
	return Rules.FLAME_DREAD * (5.0 if worst >= unit.hp or unit.is_shaken() else 1.0)


# --- Fog ---

func spread_fog(at: Vector3, data: Dictionary, suspect := true) -> void:
	var fog := Fog.new()
	fog.at = at
	fog.radius = data["radius"]
	fog.turns = data["turns"]
	fog.suspect = suspect
	fog.view = battle.fx.fog(at, fog.radius)
	add_child(fog.view)
	fogs.append(fog)
	_put_out(fog.covers)
	drive_off_crows()
	battle.watch.beware_of_fog()


## Puts out fire wherever `covers` says so.
func _put_out(covers: Callable) -> void:
	for flame: Flame in flames.duplicate():
		var left := PackedVector3Array()
		for point in flame.points:
			if not covers.call(point):
				left.append(point)
		if left.size() == flame.points.size():
			continue
		flame.view.queue_free()
		if left.is_empty():
			flames.erase(flame)
			continue
		flame.points = left
		flame.view = battle.fx.flames(left)
		add_child(flame.view)
	find_hot_ground()


## Where a gust blown towards a point would go.
func gust_path(from: Vector3, towards: Vector3) -> PackedVector3Array:
	var along := Vector3(towards.x - from.x, 0.0, towards.z - from.z).normalized()
	return PackedVector3Array([from, from + along * Rules.ABILITIES["gust"]["range"]])


## The banks of fog in a gust's way.
func fogs_across(path: PackedVector3Array) -> Array[Fog]:
	return fogs.filter(func(fog: Fog) -> bool:
		var nearest := Geometry3D.get_closest_point_to_segment(fog.at, path[0], path[1])
		return Vector2(nearest.x - fog.at.x, nearest.z - fog.at.z).length() < fog.radius)


## Blows a gap through any fog on the way.
func clear_fog(path: PackedVector3Array) -> void:
	for fog in fogs_across(path):
		fog.gaps.append_array(path)
		battle.fx.part_fog(fog.view, fog.gaps, Rules.GUST_WIDTH)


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

func make_swamp(at: Vector3, data: Dictionary, natural := false) -> void:
	var swamp := Swamp.new()
	swamp.at = at
	swamp.radius = data["radius"]
	swamp.natural = natural
	swamps.append(swamp)
	_put_out(swamp.covers)
	find_mire()
	swamp.view = battle.fx.reeds(_firm_footing(swamp))
	add_child(swamp.view)
	_spread(swamp, swamp.radius)


## Places for reeds to grow: anywhere in the swamp, thicker towards the edge.
func _firm_footing(swamp: Swamp) -> PackedVector3Array:
	var places := PackedVector3Array()
	for i in 80:
		var p := swamp.at + Vector3(swamp.radius * sqrt(randf_range(0.03, 0.8)), 0, 0).rotated(Vector3.UP, randf() * TAU)
		if battle.map.is_soft(p):
			p.y = battle.map.surface_height(p)
			places.append(p)
	return places


func _spread(swamp: Swamp, to: float) -> void:
	var tween := swamp.view.create_tween().set_parallel()
	tween.tween_method(func(size: float) -> void:
		swamp.spread = size
		_paint_swamps(), swamp.spread, to, 0.8)
	tween.tween_property(swamp.view, "scale:y", 1.0 if to > 0.0 else 0.01, 0.8).from(0.01 if to > 0.0 else 1.0)


## Dries out every swamp within `reach` of any of these points. Each goes up in
## steam, which hides people for a turn just as fog does.
func boil_swamps(points: PackedVector3Array, reach: float) -> bool:
	var boiled := false
	for swamp: Swamp in swamps.duplicate():
		if not Array(points).any(func(p: Vector3) -> bool: return Vector2(p.x - swamp.at.x, p.z - swamp.at.z).length() < swamp.radius + reach):
			continue
		boiled = true
		swamps.erase(swamp)
		swamp.view.queue_free()
		spread_fog(swamp.at, {"radius": swamp.radius + 0.5, "turns": 1})
	if boiled:
		_paint_swamps()
		find_mire()
	return boiled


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


func _paint_swamps() -> void:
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
		var depth := -(MIRE_DEPTH if unit.figure is Figure else BEAST_DEPTH) if unit.alive and battle.nav.is_mired(unit.global_position) else 0.0
		if unit.figure.position.y != depth:
			unit.figure.position.y = move_toward(unit.figure.position.y, depth, delta * 0.7)


# --- Scrying ---

func scry(caster: Unit, at: Vector3, data: Dictionary) -> void:
	var sight := Sight.new()
	sight.caster = caster
	sight.at = at
	sight.radius = data["radius"]
	sight.turns = data["turns"]
	sight.view = battle.fx.birds(at, sight.radius)
	add_child(sight.view)
	sights.append(sight)


## Whether that side's birds are watching a spot.
func scried(p: Vector3, by := Unit.Team.WIZARDS) -> bool:
	return sights.any(func(sight: Sight) -> bool: return sight.caster.team == by and sight.covers(p))


## Whether an Augur close to `unit` can guide its spell to someone that the
## Augur's own birds are watching.
func guided(unit: Unit, target: Unit) -> bool:
	return sights.any(func(sight: Sight) -> bool:
		return sight.caster.alive and sight.caster.team == unit.team and sight.covers(target.global_position) \
				and sight.caster.global_position.distance_to(unit.global_position) <= Rules.GUIDE_REACH)


# --- Crows ---

func mob(caster: Unit, target: Unit, data: Dictionary) -> void:
	var crows := Mob.new()
	crows.target = target
	crows.damage = data["damage"]
	crows.fright = data["fright"]
	crows.turns = data["turns"]
	crows.view = Flock.new(caster.eye(), target)
	add_child(crows.view)
	mobs.append(crows)
	target.mobbed = true


## Pecks at someone at the start of their turn.
func peck(unit: Unit) -> void:
	for crows: Mob in mobs.duplicate():
		if crows.target != unit or not unit.alive:
			continue
		if unit.spotted:
			battle.hud.say("The crows tear at %s" % unit.title)
			battle.fx.burst(unit.eye(), Crow.PLUMAGE, 10, 1.5, 0.1, 0.9)
		battle.hurt(unit, crows.damage)
		if unit.alive:
			battle.morale.frighten(unit, crows.fright)


## Why crows won't go near a spot, or empty if they will.
func keeps_crows_off(p: Vector3) -> String:
	if fogs.any(func(fog: Fog) -> bool: return fog.covers(p)):
		return "Crows won't fly into fog"
	return "" if flames_at(p).is_empty() else "Crows won't fly into fire"


## Sends away crows whose target is in fog or fire, or gone.
func drive_off_crows() -> void:
	for crows: Mob in mobs.duplicate():
		if not crows.target.alive or keeps_crows_off(crows.target.global_position):
			_call_off(crows)


func _call_off(crows: Mob) -> void:
	mobs.erase(crows)
	crows.target.mobbed = false
	crows.view.scatter()


func _process(_delta: float) -> void:
	for crows: Mob in mobs.duplicate():
		if crows.target.alive:
			crows.view.visible = crows.target.spotted and battle.in_view(crows.target.global_position)
		else:
			_call_off(crows)


func crows_left(unit: Unit) -> String:
	for crows in mobs:
		if crows.target == unit:
			return "Mobbed by crows: %s" % _left(crows.turns)
	return ""


# --- All of them ---

## Counts down at the start of each of the player's turns.
func pass_turn() -> void:
	for all: Array in [flames, fogs, sights]:
		for spell: RefCounted in all.duplicate():
			spell.turns -= 1
			if spell.turns <= 0:
				spell.view.queue_free()
				all.erase(spell)
	for crows: Mob in mobs.duplicate():
		crows.turns -= 1
		if crows.turns <= 0:
			_call_off(crows)
	find_hot_ground()


## Hides fire and fog on floors that are hidden.
func show_by_level() -> void:
	for flame in flames:
		flame.view.visible = battle.in_view(flame.middle())
	for fog in fogs:
		fog.view.visible = battle.in_view(fog.at)


## What there is at a spot, for the player.
func describe(p: Vector3) -> String:
	var lines := PackedStringArray()
	for flame in flames_at(p):
		lines.append("Wall of flame: burns for %d, %s" % [flame.damage, _left(flame.turns)])
	for fog in fogs:
		if fog.covers(p):
			lines.append("Fog: %s" % _left(fog.turns))
	if battle.nav.is_mired(p):
		lines.append("Swamp: %d times the movement to cross" % roundi(Rules.MIRE_COST))
	for sight in sights:
		if sight.covers(p):
			lines.append("Watched by %s: %s" % ["birds" if sight.caster.team == Unit.Team.WIZARDS else "the enemy's birds", _left(sight.turns)])
	return "\n".join(lines)


func _left(turns: int) -> String:
	return "gone after this turn" if turns <= 1 else "%d turns left" % turns
