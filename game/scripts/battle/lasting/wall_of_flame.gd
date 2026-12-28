class_name WallOfFlame
extends Peril

## Paths that avoid it keep this far from its middle.
const BERTH := Rules.FLAME_WIDTH + Lingering.BERTH

var points: PackedVector3Array


func _init(in_battle: Battle, along: PackedVector3Array, data: Dictionary) -> void:
	super(in_battle)
	points = along
	damage = data["damage"]
	turns = data["turns"]
	view = battle.fx.flames(points)
	battle.fx.char_line(points)


func covers(p: Vector3) -> bool:
	return would_burn(points, p)


## Whether a fire made of these points would burn someone standing at `p`.
static func would_burn(fire: PackedVector3Array, p: Vector3) -> bool:
	for point in fire:
		if absf(point.y - p.y) < 1.0 and across(point, p) < Rules.FLAME_WIDTH:
			return true
	return false


func middle() -> Vector3:
	return points[points.size() / 2]


func describe(p: Vector3) -> String:
	return "Wall of flame: burns for %d, %s" % [damage, left()] if covers(p) else ""


## Goes out wherever the other covers it.
func meet(other: LastingSpell) -> void:
	if not other.smothers_fire():
		return
	var burning := PackedVector3Array()
	for point in points:
		if not other.covers(point):
			burning.append(point)
	if burning.size() == points.size():
		return
	if burning.is_empty():
		battle.lingering.remove(self)
		return
	view.queue_free()
	points = burning
	view = battle.fx.flames(points)
	battle.lingering.add_child(view)
	change_ground()


func find_nodes(found: Dictionary) -> void:
	var r := ceili(BERTH / NavField.CELL)
	for point in points:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var id := battle.nav.node_at(point + Vector3(dx, 0, dz) * NavField.CELL, 1.0)
				if id >= 0 and across(battle.nav.position_of(id), point) < BERTH:
					found[id] = true


func deed() -> String:
	return "is burned"


func show_on_floor() -> void:
	view.visible = battle.cutaway.in_view(middle())
