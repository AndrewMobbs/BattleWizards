class_name Unit
extends StaticBody3D
## A wizard or bandit. Holds its own state and drives its figure.

const RADIUS := 0.35
const HEIGHT := 1.75
const RUN_SPEED := 4.4

## Those who live here take no side. See Commons.
enum Team { WIZARDS, FOE, COMMONS }

var team: Team
## Who it is in the strategic game, if it is one of the college's wizards.
var wizard: Wizard
var class_id: String
var title: String
## Where they are fighting, or null on the plain map.
var place: Hundred
var hp: int
var max_hp: int
## The least health it has had in this battle. Mending doesn't raise it.
var lowest_hp: int
var mp := Rules.MOVE_POINTS:
	set(value):
		mp = Rules.tenths(value)
## What it has at the start of a turn, and how many times it acts in one.
var max_mp := Rules.MOVE_POINTS
var turns := 1
var energy := Rules.MAX_ENERGY:
	set(value):
		energy = Rules.tenths(value)
var max_energy := Rules.MAX_ENERGY
var energy_per_turn := Rules.ENERGY_PER_TURN
## How much harder than usual it is to hit hand to hand, what its armour takes
## off a blow, and the share of any fright it doesn't feel.
var parry := 0.0
var armour := 0
var calm := 0.0
## Experience earned in this battle by its own deeds, and enemies killed.
var deeds := 0.0
var kills := 0
var cooldowns := {}
## The ability that the player is saving movement and energy for this turn, or "".
var reserved := ""
var abilities: Array
var alive := true
## Whether it knows there is a fight. Bandits start unaware.
var alert := true
## Whether it leads the bandits.
var is_chief := false
## Who it is in the strategic game, if it is one of the Foe's chosen.
var chosen: Chosen
## Whether it has had enough, and is making for the edge of the map.
var leaving := false:
	set(value):
		leaving = value
		refresh_label()
## The name of whoever hurt it last, if it is one of the chosen.
var hurt_by := ""
## Whether it has said something on seeing the squad.
var has_spoken := false
## Whether it's one of the creatures of the wild lands. See Rules.CREATURES.
var is_creature := false
## Half its width, and its height as a share of a person's.
var girth := RADIUS
var stature := 1.0
var fearless := false
## Whether it is a beast, that a Druid can panic even if nothing else would.
var animal := false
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
## How many more of its turns it can choose to fly in, once. See Flying.
var flying := 0:
	set(value):
		flying = value
		refresh_label()
## Whether it is in the air now.
var aloft := false
## Whether it ran off the map.
var fled := false
## Whether the player can see it.
var spotted := true
## Whether the Augur's birds can see it.
var scried := false
## Whether only the birds can see it. It is then a pale shape that shows through
## walls and roofs, until a wizard sees it with their own eyes.
var ghostly := false:
	set(value):
		if value != ghostly:
			ghostly = value
			_label.no_depth_test = value
			figure.show_through(value)
## Where a bandit means to look for trouble, or INF.
var suspicion := Vector3.INF
## How they fight, one of Rules.TEMPERS, or nothing for the rest.
var temper := ""
## Where they were posted before the battle, or INF.
var post := Vector3.INF
## Where a lookout keeps their eyes until something happens, or INF.
var watching := Vector3.INF
var moving := false
## Whether the name is shown with the health. Off for most, to avoid clutter.
var named := false:
	set(value):
		named = value
		refresh_label()

## A Figure, or a Beast for creatures that aren't shaped like people.
var figure: AnimatedModel
var _look := ""
var _label := Label3D.new()
var _shape := CollisionShape3D.new()
## Its abilities as it does them, by name.
var _own := {}


## look picks one of the squad's models. variety tells bandits apart. `who` is
## the wizard it is, or nobody in particular.
func setup(id: String, unit_team: Team, unit_title := "", look := "", variety := 0, who: Wizard = null) -> void:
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
	animal = data.get("animal", false)
	heavy = data.get("heavy", false)
	turns = data.get("turns", 1)
	max_mp = data.get("mp", Rules.MOVE_POINTS)
	parry = (data.get("skill", Rules.AVERAGE) - Rules.AVERAGE) * Rules.AIM_PER_SKILL
	armour = data.get("armour", 0)
	wizard = who
	chosen = wizard as Chosen
	if wizard:
		title = wizard.title
		abilities = wizard.abilities()
		_take_after(wizard)
	mp = max_mp
	named = is_chief or is_creature or chosen != null
	collision_layer = 2
	collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = girth
	capsule.height = maxf(HEIGHT * stature, girth * 2.0)
	_shape.shape = capsule
	_shape.position.y = capsule.height / 2
	add_child(_shape)
	_look = look if look else data.get("model", data.get("look", "bandit"))
	if team == Team.COMMONS:
		var commoner := Commoner.new()
		figure = commoner
		add_child(commoner)
		commoner.dress(data["kind"], variety)
		stature = commoner.tall
		(_shape.shape as CapsuleShape3D).height = maxf(HEIGHT * stature, girth * 2.0)
		_shape.position.y = HEIGHT * stature / 2.0
		fearless = true
	elif _look in Beast.KINDS:
		var beast := Beast.new()
		figure = beast
		add_child(beast)
		beast.setup(_look, fposmod(variety * 0.37, 1.0))
	else:
		var person := Figure.new()
		figure = person
		add_child(person)
		person.setup(_look, data["colour"], data["weapon"], -1 if is_chief else variety, wizard.held() if wizard else null)
		if wizard and "offhand" in wizard.worn and "wear" in Items.of(wizard.worn["offhand"]):
			person.wear(Items.of(wizard.worn["offhand"])["wear"])
		if is_chief and _look == "bandit":
			person.wear_as_chief()
	if chosen:
		# They lead whoever they are with, but aren't bandit chiefs.
		is_chief = true
		turns = 2
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 2.3 if team == Team.WIZARDS else 2.0 * maxf(1.0, stature) + 0.15 * float(is_creature)
	_label.font = Chart.roman
	_label.font_size = 46
	_label.outline_size = 14
	_label.fixed_size = true
	_label.pixel_size = 0.0004
	add_child(_label)
	refresh_label()


## Starts the battle as its wizard is: as strong, as quick and as well armed.
func _take_after(who: Wizard) -> void:
	max_hp = who.max_hp()
	hp = max_hp
	lowest_hp = hp
	max_mp = who.movement()
	max_energy = who.max_energy()
	energy = max_energy
	energy_per_turn = who.breath()
	max_nerve = who.max_nerve()
	nerve = max_nerve
	parry = who.parry()
	armour = who.armour()
	calm = clampf(who.boon("calm"), 0.0, 0.9)
	for id: String in abilities:
		_own[id] = who.ability(id)


## One of Rules.ABILITIES as this unit does it.
func ability(id: String) -> Dictionary:
	if id not in _own:
		_own[id] = Rules.ability_of(id, class_id)
		var skill: int = Rules.being(class_id).get("skill", Rules.AVERAGE)
		if _own[id].get("melee", false):
			_own[id]["aim"] = (skill - Rules.AVERAGE) * Rules.AIM_PER_SKILL
	return _own[id]


## The attack that decides how it fights, and what it reacts with. The Foe's
## chosen only strike those who come to them.
func usual_attack() -> String:
	return Rules.being(class_id)["ranged"] if chosen else abilities[0]


## Whether its wizard has something with a yes or no effect, like light feet.
func has_boon(what: String) -> bool:
	return wizard != null and wizard.boon(what) > 0.0


## What a stranger would take them for, "male" or "female", or nothing if they
## couldn't say.
func seems() -> String:
	return Figure.LOOKS.get(_look, {}).get("seems", "")


func eye() -> Vector3:
	return global_position + Vector3.UP * eye_height()


func eye_height() -> float:
	return Rules.EYE * stature


func face(point: Vector3) -> void:
	# Level with the figure, which may have sunk into a swamp, or it would tip over.
	var flat := Vector3(point.x, figure.global_position.y, point.z)
	if flat.distance_to(figure.global_position) > 0.05:
		figure.look_at(flat, Vector3.UP)


## The way it is looking, along the ground.
func facing() -> Vector3:
	var ahead := -figure.global_basis.z
	return Vector3(ahead.x, 0, ahead.z).normalized()


func set_moving(on: bool) -> void:
	moving = on
	figure.rest("idle" if not on else "soar" if aloft and figure.can("soar") else "run")


## Seconds that a stride takes. Through a swamp it is slow and heavy.
func time_to(point: Vector3, slower := 1.0, wading := false) -> float:
	return global_position.distance_to(point) * slower * (Wading.CYCLE / Wading.GROUND if wading else 1.0 / RUN_SPEED)


func step_to(point: Vector3, slower := 1.0, wading := false) -> void:
	face(point)
	if moving:
		figure.travel(wading)
	var tween := create_tween()
	tween.tween_property(self, "global_position", point, time_to(point, slower, wading))
	await tween.finished


func is_shaken() -> bool:
	return nerve < max_nerve * Rules.SHAKEN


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


## Settles a body on whatever is under it, which may be stairs or a hillside.
func lie() -> void:
	if alive or fled:
		return
	var way := Lying.find(get_world_3d().direct_space_state, Transform3D(figure.global_basis.orthonormalized(), global_position), figure.lying)
	figure.rotate_y(way.turn)
	figure.settle_on(way.lean)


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
		if ability(id).get("melee", false):
			return id
	return ""


## The rules are the same for a gun as for a bow.
func has_gun() -> bool:
	return figure is Figure and (figure as Figure).has_gun


## Where a spell leaves it from: whichever hand is held out furthest to a point.
func palm(towards: Vector3) -> Vector3:
	return figure.palm(towards, eye())


## Plays an attack or spell, returning at the moment it takes effect.
func perform(id: String) -> void:
	var data := ability(id)
	var seconds := figure.attack(data.get("action", "strike" if data.get("melee", false) else "cast"))
	await get_tree().create_timer(seconds).timeout


func start_turn() -> void:
	reserved = ""
	flying = maxi(0, flying - 1)
	mp = max_mp * (Rules.STUCK if stuck else 1.0)
	stuck = false
	energy = minf(energy + energy_per_turn, max_energy)
	for id: String in cooldowns.keys():
		cooldowns[id] = maxi(0, cooldowns[id] - 1)


## Empty if the unit can use the ability now, otherwise the reason it can't.
func why_not(id: String) -> String:
	var data := ability(id)
	if dragging:
		return "hands full"
	if data.get("coastal", false) and (place == null or not place.coastal):
		return "only by the sea"
	if cooldowns.get(id, 0) > 0:
		return "ready in %d turns" % cooldowns[id] if cooldowns[id] > 1 else "ready next turn"
	if mp < data["mp"]:
		return "not enough movement points"
	if energy < data["energy"]:
		return "not enough energy"
	return ""


## The movement and energy that walking must leave for the reserved ability.
func reserve() -> Vector2:
	return Vector2(ability(reserved)["mp"], ability(reserved)["energy"]) if reserved else Vector2.ZERO


## Whether it has little movement left, or too little energy for any spell.
func is_spent() -> bool:
	var costs := abilities.map(func(id: String) -> float: return ability(id)["energy"]).filter(func(cost: float) -> bool: return cost > 0.0)
	return mp < max_mp * Rules.SPENT or (not costs.is_empty() and energy < costs.min())


func pay(id: String) -> void:
	var data := ability(id)
	if id == reserved:
		reserved = ""
	mp -= data["mp"]
	energy -= data["energy"]
	if data["cooldown"] > 0:
		cooldowns[id] = data["cooldown"]


func change_hp(amount: int) -> void:
	hp = clampi(hp + amount, 0, max_hp)
	lowest_hp = mini(lowest_hp, hp)
	refresh_label()
	if hp == 0 and alive:
		alive = false
		collision_layer = 0
		_label.visible = false
		figure.act("fall")
		lie()
	elif amount < 0 and alive:
		figure.act("hit")


func refresh_label() -> void:
	if team == Team.COMMONS:
		return
	if is_down():
		_label.text = "%s\n%s" % [title, "asleep" if asleep else "dying, %s left" % Words.count(dying, "turn")]
		_label.modulate = Color("b7c4ff") if asleep else Color("ff6a50")
		return
	_label.text = "%s %d/%d" % [title, hp, max_hp] if named else "%d/%d" % [hp, max_hp]
	if not alert:
		_label.text += "\nunaware"
	elif leaving:
		_label.text += "\nleaving"
	elif broken:
		_label.text += "\n%s" % ("fleeing" if team == Team.FOE else "panicking")
	elif is_shaken():
		_label.text += "\nshaken"
	if mobbed:
		_label.text += "\nmobbed"
	if flying > 0:
		_label.text += "\ncan fly"
	_label.modulate = Color("bfe3ff") if team == Team.WIZARDS else Color("ffb3a1")
