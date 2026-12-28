class_name StormCloud
extends Peril
## A small storm that stands over one place. Its lightning finds people on any
## floor, and it puts out fire.

var at := Vector3.ZERO
var radius := 0.0


func _init(in_battle: Battle, over: Vector3, data: Dictionary, side: Unit.Team) -> void:
	super(in_battle)
	at = over
	radius = data["radius"]
	damage = data["damage"]
	turns = data["turns"]
	by = side
	view = battle.fx.skies.storm(at, radius)


func covers(p: Vector3) -> bool:
	return Paths.across(p, at) < radius


func describe(p: Vector3) -> String:
	return "Storm: strikes for %d, %s" % [damage, left()] if covers(p) else ""


func smothers_fire() -> bool:
	return true


func middle() -> Vector3:
	return at


func find_nodes(found: Dictionary) -> void:
	var wide := radius + Lingering.BERTH
	var r := ceili(wide / NavField.CELL)
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			for id in battle.nav.nodes_over(at + Vector3(dx, 0, dz) * NavField.CELL):
				if Paths.across(battle.nav.position_of(id), at) < wide:
					found[id] = true


func deed() -> String:
	return "is struck by the storm"


func show_harm(unit: Unit) -> void:
	battle.fx.skies.lightning(unit.global_position + Vector3.UP * unit.stature)


func dread() -> float:
	return FoeAi.IN_STORM


func keeps_off_crows() -> String:
	return "a storm"
