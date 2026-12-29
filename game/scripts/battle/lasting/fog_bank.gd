class_name FogBank
extends LastingSpell

var at := Vector3.ZERO
var radius := 0.0
## Whether the enemy would wonder what is in it.
var suspect := true
## Where gusts have blown through, as pairs of ends.
var gaps := PackedVector3Array()


func _init(in_battle: Battle, middle: Vector3, data: Dictionary, wondered_at: bool) -> void:
	super(in_battle)
	at = middle
	radius = data["radius"]
	turns = data["turns"]
	suspect = wondered_at
	view = _draw()


func _draw() -> Node3D:
	return battle.fx.skies.fog(at, radius)


func covers(p: Vector3) -> bool:
	return absf(p.y - at.y) < Elements.FOG_HEIGHT and Paths.across(p, at) < radius and not in_gap(p)


func describe(p: Vector3) -> String:
	return "Fog: %s" % left() if covers(p) else ""


func smothers_fire() -> bool:
	return true


## Whether a gust going that way would go through it.
func is_across(path: PackedVector3Array) -> bool:
	return Paths.across(Geometry3D.get_closest_point_to_segment(at, path[0], path[1]), at) < radius


func blow(path: PackedVector3Array) -> void:
	if is_across(path):
		gaps.append_array(path)
		battle.fx.skies.part_fog(view, gaps, Elements.GUST_WIDTH)


## Whether an explosion there would blow all of it away: anywhere inside it, even
## where a gust has been through.
func is_scattered_by(blast: Vector3) -> bool:
	return absf(blast.y - at.y) < Elements.FOG_HEIGHT and Paths.across(blast, at) < radius


func vanish() -> void:
	battle.fx.skies.disperse(view)


func show_on_floor() -> void:
	view.visible = battle.cutaway.in_view(at)


func in_gap(p: Vector3) -> bool:
	var flat := Vector2(p.x, p.z)
	for i in range(0, gaps.size(), 2):
		var nearest := Geometry2D.get_closest_point_to_segment(flat, Vector2(gaps[i].x, gaps[i].z), Vector2(gaps[i + 1].x, gaps[i + 1].z))
		if nearest.distance_to(flat) < Elements.GUST_WIDTH:
			return true
	return false


## Metres of fog on a straight line between two points. The bank is a dome.
func between(from: Vector3, to: Vector3) -> float:
	var squash := Vector3(1.0 / radius, 1.0 / Elements.FOG_HEIGHT, 1.0 / radius)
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


func keeps_off_crows() -> String:
	return "fog"
