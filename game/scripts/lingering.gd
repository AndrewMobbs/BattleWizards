class_name Lingering
extends Node3D
## Spells that stay on the battlefield for several turns: walls of flame, banks
## of fog and the Augur's birds.

## Metres between the points that make up a wall of flame.
const FLAME_STEP := 0.25
## Paths that avoid a fire keep this far from its middle. It is wider than the
## fire, because path points are up to a third of a metre from the real route.
const FLAME_BERTH := Rules.FLAME_WIDTH + 0.35

var battle: Battle
var flames: Array[Flame] = []
var fogs: Array[Fog] = []
var sights: Array[Sight] = []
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


class Sight:
	var caster: Unit
	var at := Vector3.ZERO
	var radius := 0.0
	var turns := 0
	var view: Node3D


	## It looks down from above, so height makes no difference.
	func covers(p: Vector3) -> bool:
		return Vector2(p.x - at.x, p.z - at.z).length() < radius


func _init(for_battle: Battle) -> void:
	battle = for_battle


# --- Wall of flame ---

## Where a wall of flame would burn between two points. It follows the ground
## and stops at the first thing in its way.
func flame_line(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z).limit_length(Rules.FLAME_LENGTH)
	var steps := ceili(flat.length() / FLAME_STEP)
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
	hot.clear()
	var r := ceili(FLAME_BERTH / NavField.CELL)
	for flame in flames:
		for point in flame.points:
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var id := battle.nav.node_at(point + Vector3(dx, 0, dz) * NavField.CELL, 1.0)
					if id >= 0:
						var gap := battle.nav.position_of(id) - point
						if Vector2(gap.x, gap.z).length() < FLAME_BERTH:
							hot[id] = true


## How far out of the way someone would go rather than be burned, in metres.
func dread(unit: Unit) -> float:
	var worst := 0
	for flame in flames:
		worst = maxi(worst, flame.damage)
	return Rules.FLAME_DREAD * (5.0 if worst >= unit.hp or unit.is_shaken() else 1.0)


# --- Fog ---

func spread_fog(at: Vector3, data: Dictionary) -> void:
	var fog := Fog.new()
	fog.at = at
	fog.radius = data["radius"]
	fog.turns = data["turns"]
	fog.view = battle.fx.fog(at, fog.radius)
	add_child(fog.view)
	fogs.append(fog)
	# It puts out any fire it covers.
	for flame: Flame in flames.duplicate():
		var left := PackedVector3Array()
		for point in flame.points:
			if not fog.covers(point):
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


func scried(p: Vector3) -> bool:
	return sights.any(func(sight: Sight) -> bool: return sight.covers(p))


## Whether an Augur close to `unit` can guide its spell to someone that the
## Augur's own birds are watching.
func guided(unit: Unit, target: Unit) -> bool:
	return sights.any(func(sight: Sight) -> bool:
		return sight.caster.alive and sight.caster.team == unit.team and sight.covers(target.global_position) \
				and sight.caster.global_position.distance_to(unit.global_position) <= Rules.GUIDE_REACH)


# --- All of them ---

## Counts down at the start of each of the player's turns.
func pass_turn() -> void:
	for all: Array in [flames, fogs, sights]:
		for spell: RefCounted in all.duplicate():
			spell.turns -= 1
			if spell.turns <= 0:
				spell.view.queue_free()
				all.erase(spell)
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
	for sight in sights:
		if sight.covers(p):
			lines.append("Watched by birds: %s" % _left(sight.turns))
	return "\n".join(lines)


func _left(turns: int) -> String:
	return "gone after this turn" if turns <= 1 else "%d turns left" % turns
