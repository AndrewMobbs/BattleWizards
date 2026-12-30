class_name Cutaway
extends RefCounted
## Decides which floors, walls and roofs are cut away, so that everyone who
## matters can be seen.

## As many people as the shader can keep clear.
const MOST_CLEARED := 32

var battle: Battle
## The highest floor that is shown.
var level := 2
## Whether that follows the action, and hasn't been chosen by the player.
var auto := true
## The person whose floor is shown during an attack, in place of the selected one.
var subject: Unit
## The building that the view cuts into, or null for all of them.
var viewed: Building
## Buildings cut down because they stand between the camera and what it looks at.
var blocking: Array[Building] = []

var _next_look := 0.0
var _cleared := PackedVector3Array()


func _init(for_battle: Battle) -> void:
	battle = for_battle
	level = battle.map.highest_level


## The drawing of where someone can walk, on the floors that are shown.
func reach_view(reach: NavField.Reach) -> ReachView:
	return ReachView.new(battle.map, battle.nav, reach, level, viewed, blocking.duplicate())


func step(change: int) -> void:
	var next := level + change
	auto = next > battle.map.highest_level
	level = clampi(next, 0, battle.map.highest_level)
	update()
	battle.walks.redraw()


## With no manual choice, hides the floors above the selected unit, in its building.
func update() -> void:
	open_towers()
	_open_houses()
	if auto:
		level = battle.map.highest_level
		viewed = null
		var person := _person()
		if person:
			viewed = battle.map.building_at(person.global_position)
			if viewed and not _is_open(viewed):
				level = battle.map.level_at(person.global_position)
	else:
		viewed = null
	battle.map.set_view_level(level, viewed, blocking)
	show_units()


## Whom the view is about, or null.
func _person() -> Unit:
	var person := subject if is_instance_valid(subject) else battle.selected
	return person if is_instance_valid(person) and person.alive else null


func _is_open(building: Building) -> bool:
	return building in battle.map.opened or building.opened


## Opens every house where an enemy can be seen, towards the camera, so that
## nobody has to look for them floor by floor. Returns whether that has changed.
func _open_houses() -> bool:
	var views := {}
	if auto:
		var inside := {}
		for unit in battle.units:
			if unit.is_known() and (unit.alive or unit.is_down()):
				var building := battle.map.building_at(unit.global_position)
				if building and building.has_rooms():
					inside.get_or_add(building, []).append(unit)
		for building: Building in inside:
			var foes: Array = inside[building].filter(func(unit: Unit) -> bool: return unit.team == Unit.Team.FOE and unit.alive and not unit.scried)
			if foes.is_empty():
				continue
			var people: Array[Vector3] = []
			var highest := 0
			for unit: Unit in inside[building]:
				people.append(unit.global_position)
				highest = maxi(highest, building.level_at(unit.global_position))
			var storeys: Array[int] = []
			storeys.assign(foes.map(func(unit: Unit) -> int: return building.level_at(unit.global_position)))
			views[building] = {"level": highest, "cut": building.in_the_way(battle.rig.camera.global_position, people, storeys)}
	return battle.map.open_view(views)


## Opens a tower, or anything else that opens, while the selected wizard is in it
## or beside it, or there is anyone to be seen on its stair. Returns whether that
## has changed.
func open_towers() -> bool:
	var changed := false
	for building in battle.map.buildings:
		if not building.opens():
			continue
		var people: Array[Vector3] = []
		var wanted := false
		var person := _person()
		if person:
			people.append(person.global_position)
			wanted = building.is_by(person.global_position)
		for unit in battle.units:
			if unit.is_known() and (unit.alive or unit.is_down()) and unit != person and building.level_at(unit.global_position) != Piece.OUTSIDE:
				people.append(unit.global_position)
				wanted = wanted or building.has_within(unit.global_position)
		changed = changed or wanted != building.opened
		if wanted:
			building.open(battle.rig.camera.global_position, people)
		elif building.opened:
			building.close()
	return changed


func show_units() -> void:
	for unit in battle.units + battle.crowd:
		unit.visible = unit.is_known() and (unit.scried or unit.aloft or in_view(unit.global_position))
	battle.lingering.show_by_level()


## Whether the floor someone or something is on is being shown.
func in_view(p: Vector3) -> bool:
	return battle.map.in_view(p, level, viewed, blocking)


## Called every frame. Checks a few times a second whether a building is in the
## camera's way.
func look_past(delta: float) -> void:
	_clear_over_people()
	_next_look -= delta
	if battle.busy and battle.nav == null or _next_look > 0.0:
		return
	_next_look = 0.15
	var eye := battle.rig.camera.global_position
	var middle := battle.rig.focus + Vector3.UP
	var points: Array[Vector3] = [middle]
	for feet in battle.rig.framed:
		points.append(feet + Vector3.UP)
	battle.map.props.clear_leaves(eye, points)
	var opening := _open_houses()
	var between: Array[Building] = []
	if auto:
		# A wall that the wizard could walk along isn't cut down only to look at
		# the ground behind it, or its top would vanish from under the movement area.
		var kept: Array[Building] = []
		if not _is_on_someone(battle.rig.focus):
			kept = battle.walks.climbed
		for point in points:
			for building in battle.map.buildings_between(eye, point):
				if building not in between and not (point == middle and building in kept):
					between.append(building)
		for point in points:
			between.erase(battle.map.building_at(point + Vector3.DOWN * 0.7))
		between.assign(between.filter(func(building: Building) -> bool: return not _is_open(building)))
	if opening or between != blocking:
		blocking = between
		battle.map.set_view_level(level, viewed, blocking)
		show_units()
		battle.walks.redraw()


## Keeps the hatching and outlines of what is cut away off the people inside.
func _clear_over_people() -> void:
	var feet := PackedVector3Array()
	for unit in battle.units:
		if unit.visible and feet.size() < MOST_CLEARED:
			feet.append(unit.global_position)
	if feet == _cleared:
		return
	_cleared = feet
	for kind: String in ["scenery_cut", "cut_outline"]:
		var look := Masonry.material(kind)
		look.set_shader_parameter("seen", feet)
		look.set_shader_parameter("seen_count", feet.size())
	for building in battle.map.buildings:
		building.clear_over(feet)


## Whether the camera is looking at the person whom the view is about.
func _is_on_someone(focus: Vector3) -> bool:
	var person := _person()
	return person != null and person.global_position.distance_to(focus) < 1.5
