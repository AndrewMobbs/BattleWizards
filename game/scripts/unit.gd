class_name Unit
extends StaticBody3D
## A wizard or bandit. Holds its own state and drives its figure.

const RADIUS := 0.35
const HEIGHT := 1.75
const EYE := 1.55
const RUN_SPEED := 4.4

enum Team { WIZARDS, FOE }

var team: Team
## Who it is in the strategic game, if it is one of the college's wizards.
var wizard: Wizard
var class_id: String
var title: String
var hp: int
var max_hp: int
## The least health it has had in this battle. Mending doesn't raise it.
var lowest_hp: int
var mp := Rules.MOVE_POINTS
## What it has at the start of a turn, and how many times it acts in one.
var max_mp := Rules.MOVE_POINTS
var turns := 1
var energy := Rules.MAX_ENERGY
var cooldowns := {}
var abilities: Array
var alive := true
## Whether it knows there is a fight. Bandits start unaware.
var alert := true
## Whether it leads the bandits.
var is_chief := false
## Whether it's one of the creatures of the wild lands. See Rules.CREATURES.
var is_creature := false
## Half its width, and its height as a share of a person's.
var girth := RADIUS
var stature := 1.0
var fearless := false
var heavy := false
var nerve := Rules.WIZARD_NERVE
var max_nerve := Rules.WIZARD_NERVE
## Whether it has lost its nerve and will run.
var broken := false
## Whether it was thrown into a swamp, and must struggle to its feet.
var stuck := false
## Whether crows are mobbing it. It aims badly and can't react.
var mobbed := false:
	set(value):
		mobbed = value
		refresh_label()
## Turns left to save it, once it has no health left, or 0.
var dying := 0:
	set(value):
		dying = value
		_show_fallen()
## Whether the sleep-thorn keeps it alive in a coma.
var asleep := false:
	set(value):
		asleep = value
		_show_fallen()
## Who it is dragging along.
var dragging: Unit
## Whether it ran off the map.
var fled := false
## Whether the player can see it.
var spotted := true
## Whether the Augur's birds can see it. It then shows through walls and roofs.
var scried := false:
	set(value):
		if value != scried:
			scried = value
			_label.no_depth_test = value
			figure.show_through(value)
## Where a bandit means to look for trouble, or INF.
var suspicion := Vector3.INF
var moving := false
## Whether the name is shown with the health. Off for most, to avoid clutter.
var named := false:
	set(value):
		named = value
		refresh_label()

## A Figure, or a Beast for creatures that aren't shaped like people.
var figure: Node3D
var _look := ""
var _label := Label3D.new()
var _shape := CollisionShape3D.new()


## look picks one of the squad's models. variety tells bandits apart.
func setup(id: String, unit_team: Team, unit_title := "", look := "", variety := 0) -> void:
	var data: Dictionary = Rules.being(id)
	class_id = id
	team = unit_team
	title = unit_title if unit_title else data["title"]
	max_hp = data["hp"]
	hp = max_hp
	lowest_hp = hp
	abilities = data["abilities"]
	is_chief = data.get("chief", false)
	is_creature = id in Rules.CREATURES
	girth = data.get("girth", RADIUS)
	stature = data.get("stature", 1.0)
	fearless = data.get("fearless", false)
	heavy = data.get("heavy", false)
	turns = data.get("turns", 1)
	max_mp = data.get("mp", Rules.MOVE_POINTS)
	mp = max_mp
	named = is_chief or is_creature
	collision_layer = 2
	collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = girth
	capsule.height = maxf(HEIGHT * stature, girth * 2.0)
	_shape.shape = capsule
	_shape.position.y = capsule.height / 2
	add_child(_shape)
	_look = look if look else data.get("model", data.get("look", "bandit"))
	if _look in Beast.KINDS:
		figure = Beast.new()
		add_child(figure)
		figure.setup(_look, fposmod(variety * 0.37, 1.0))
	else:
		figure = Figure.new()
		add_child(figure)
		figure.setup(_look, data["colour"], data["weapon"], -1 if is_chief else variety)
	if is_chief:
		figure.wear_as_chief()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 2.3 if team == Team.WIZARDS else 2.0 * maxf(1.0, stature) + 0.15 * float(is_creature)
	_label.font_size = 40
	_label.outline_size = 14
	_label.fixed_size = true
	_label.pixel_size = 0.0004
	add_child(_label)
	refresh_label()


## What a stranger would take them for, "male" or "female", or nothing if they
## couldn't say.
func seems() -> String:
	return Figure.LOOKS.get(_look, {}).get("seems", "")


func eye() -> Vector3:
	return global_position + Vector3.UP * eye_height()


func eye_height() -> float:
	return EYE * stature


func face(point: Vector3) -> void:
	var flat := Vector3(point.x, global_position.y, point.z)
	if flat.distance_to(global_position) > 0.05:
		figure.look_at(flat, Vector3.UP)


## The way it is looking, along the ground.
func facing() -> Vector3:
	var ahead := -figure.global_basis.z
	return Vector3(ahead.x, 0, ahead.z).normalized()


func set_moving(on: bool) -> void:
	moving = on
	figure.rest("run" if on else "idle")


func step_to(point: Vector3, slower := 1.0) -> void:
	face(point)
	var tween := create_tween()
	tween.tween_property(self, "global_position", point, global_position.distance_to(point) / RUN_SPEED * slower)
	await tween.finished


func is_shaken() -> bool:
	return not fearless and nerve < max_nerve * Rules.SHAKEN


## Whether it lies on the ground but could still be saved.
func is_down() -> bool:
	return dying > 0 or asleep


## The fallen can still be pointed at, but lie flat.
func _show_fallen() -> void:
	if fled:
		return
	collision_layer = 2 if is_down() else 0
	_label.visible = is_down()
	_label.position.y = 1.0
	if is_down():
		var flat := CylinderShape3D.new()
		flat.radius = 0.8
		flat.height = 0.5
		_shape.shape = flat
		_shape.position.y = 0.25
	refresh_label()


## Runs off the map, out of the battle.
func leave() -> void:
	alive = false
	fled = true
	spotted = false
	visible = false
	collision_layer = 0


## The attack it makes on someone within arm's reach, or "".
func melee() -> String:
	for id: String in abilities:
		if Rules.ABILITIES[id].get("melee", false):
			return id
	return ""


## Plays an attack or spell, returning at the moment it takes effect.
func perform(id: String) -> void:
	var ability: Dictionary = Rules.ABILITIES[id]
	var action := "strike" if ability.get("melee", false) else ("fire" if figure.has_gun else "shoot") if id == "bow" else "cast"
	if figure is Beast:
		# Whatever it does at a distance comes out of its mouth.
		action = "strike" if action == "strike" else "call"
		if not figure.can(action):
			action = "strike"
		figure.act(action)
		await get_tree().create_timer(Beast.IMPACT[action]).timeout
		return
	figure.act(action)
	await get_tree().create_timer(Figure.IMPACT[action]).timeout


func start_turn() -> void:
	mp = max_mp * (Rules.STUCK if stuck else 1.0)
	stuck = false
	energy = minf(energy + Rules.ENERGY_PER_TURN, Rules.MAX_ENERGY)
	for id: String in cooldowns.keys():
		cooldowns[id] = maxi(0, cooldowns[id] - 1)


## Empty if the unit can use the ability now, otherwise the reason it can't.
func why_not(id: String) -> String:
	var ability: Dictionary = Rules.ABILITIES[id]
	if dragging:
		return "hands full"
	if cooldowns.get(id, 0) > 0:
		return "ready in %d turns" % cooldowns[id] if cooldowns[id] > 1 else "ready next turn"
	if mp < ability["mp"]:
		return "not enough movement points"
	if energy < ability["energy"]:
		return "not enough energy"
	return ""


func pay(id: String) -> void:
	var ability: Dictionary = Rules.ABILITIES[id]
	mp -= ability["mp"]
	energy -= ability["energy"]
	if ability["cooldown"] > 0:
		cooldowns[id] = ability["cooldown"]


func change_hp(amount: int) -> void:
	hp = clampi(hp + amount, 0, max_hp)
	lowest_hp = mini(lowest_hp, hp)
	refresh_label()
	if hp == 0 and alive:
		alive = false
		collision_layer = 0
		_label.visible = false
		figure.act("fall")
	elif amount < 0 and alive:
		figure.act("hit")


func refresh_label() -> void:
	if is_down():
		_label.text = "%s\n%s" % [title, "asleep" if asleep else "dying, %d %s left" % [dying, "turn" if dying == 1 else "turns"]]
		_label.modulate = Color("b7c4ff") if asleep else Color("ff6a50")
		return
	_label.text = "%s %d/%d" % [title, hp, max_hp] if named else "%d/%d" % [hp, max_hp]
	if not alert:
		_label.text += "\nunaware"
	elif broken:
		_label.text += "\n%s" % ("fleeing" if team == Team.FOE else "panicking")
	elif is_shaken():
		_label.text += "\nshaken"
	if mobbed:
		_label.text += "\nmobbed"
	_label.modulate = Color("bfe3ff") if team == Team.WIZARDS else Color("ffb3a1")
