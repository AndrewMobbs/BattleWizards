class_name Unit
extends StaticBody3D
## A wizard or bandit. Holds its own state and drives its figure.

const RADIUS := 0.35
const HEIGHT := 1.75
const RUN_SPEED := 4.4
## How many times the Foe's chosen act in a turn.
const CHOSEN_TURNS := 2

## For those who are alive, or whose bodies nobody can use.
const NOT_DEAD := -1

## It has fallen, or left the battle.
signal gone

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
## How much harder than usual it is to hit hand to hand, and what its armour takes
## off a blow.
var parry := 0.0
var armour := 0
var nerve := Nerve.new()
## Experience earned in this battle by its own deeds, and enemies killed.
var deeds := 0.0
var kills := 0
var cooldowns := {}
## Enemies who have reacted to it since its turn began. Each does so only once, so
## that several short moves are no more dangerous than one long run.
var answered := {}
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
## Whether it's one of the creatures of the wild lands. See Beings.CREATURES.
var is_creature := false
## Half its width, and its height as a share of a person's.
var girth := RADIUS
var stature := 1.0
## Whether it is a beast, that a Druid can panic even if nothing else would.
var animal := false
var heavy := false
## Whether it was thrown into a swamp, and must struggle to its feet.
var stuck := false
## Whether crows are mobbing it. It aims badly and can't react.
var mobbed := false:
	set(value):
		mobbed = value
		refresh_label()
## Whether it is going after a will-o'-the-wisp, and only strikes at those in its way.
var lured := false:
	set(value):
		lured = value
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
## The wizard who sent it out, if it is only a shape that a blow would end: their double
## or their fylgja. See Semblance.
var sent_by: Unit
## Whether the enemy pay no attention to it. That is over once it has attacked anyone.
var unheeded := false
## The wizard who raised it, if it is a spirit. See RaisedSpirit.
var bound_to: Unit
## Whether fire does it no harm.
var fireproof := false
## The turn of the battle in which it died, or NOT_DEAD.
var died_in := NOT_DEAD
## Whether the player can see it.
var spotted := true:
	set(value):
		spotted = value
		if value:
			remembered = false
## Whether the player saw it earlier this turn, and it hasn't stirred since. It
## is out of sight, but still shown, as a grey shape. See Watch.
var remembered := false:
	set(value):
		if value != remembered:
			remembered = value
			_nameplate.fade(value)
			figure.fade(value)
## Whether the Augur's birds can see it.
var scried := false
## Whether only the birds can see it. It is then a pale shape that shows through
## walls and roofs, until a wizard sees it with their own eyes.
var ghostly := false:
	set(value):
		if value != ghostly:
			ghostly = value
			_nameplate.no_depth_test = value
			figure.show_through(value)
## Where a bandit means to look for trouble, or INF.
var suspicion := Vector3.INF
## How they fight, one of Bands.TEMPERS, or nothing for the rest.
var temper := ""
## Where they were posted before the battle, or INF.
var post := Vector3.INF
## Where a lookout keeps their eyes until something happens, or INF.
var watching := Vector3.INF
## Whether they were posted on the battlements, which they keep to.
var on_wall := false
var moving := false
## Whether the name is shown with the health. Off for most, to avoid clutter.
var named := false:
	set(value):
		named = value
		refresh_label()

## A Figure, or a Beast for creatures that aren't shaped like people. See `embody`.
var figure: AnimatedModel
## Which model it is.
var look := ""
var _nameplate: Nameplate
var _shape: CollisionShape3D
## Its abilities as it does them, by name.
var _own := {}
## What it has done that can only be done once.
var _done := {}


## Becomes one of Beings.of. `who` is the wizard it is, or nobody in particular.
## That is enough to ask what it can do. It has no shape until `embody` is called.
func setup(id: String, unit_team: Team, model := "", who: Wizard = null) -> void:
	var data: Dictionary = Beings.of(id)
	class_id = id
	team = unit_team
	title = data["title"]
	max_hp = data["hp"]
	hp = max_hp
	lowest_hp = hp
	abilities = data["abilities"]
	is_creature = id in Beings.CREATURES
	girth = data.get("girth", RADIUS)
	stature = data.get("stature", 1.0)
	nerve.fearless = data.get("fearless", false) or team == Team.COMMONS
	animal = data.get("animal", false)
	heavy = data.get("heavy", false)
	fireproof = data.get("fireproof", false)
	max_mp = data.get("mp", Rules.MOVE_POINTS)
	parry = (data.get("skill", Growth.AVERAGE) - Growth.AVERAGE) * Growth.AIM_PER_SKILL
	armour = data.get("armour", 0)
	look = model if model else data.get("model", data.get("look", "bandit"))
	wizard = who
	chosen = wizard as Chosen
	if wizard:
		title = wizard.title
		abilities = wizard.abilities()
		_take_after(wizard)
	mp = max_mp
	is_chief = data.get("chief", false) or chosen != null
	turns = CHOSEN_TURNS if chosen else data.get("turns", 1)
	named = is_chief or is_creature


## Gives it a model, a name to hang over it, and a shape to be hit and pointed at.
## `variety` tells people of one kind apart.
func embody(variety := 0) -> void:
	figure = Likeness.of(self, variety)
	if figure is Commoner:
		stature = (figure as Commoner).tall
	var capsule := CapsuleShape3D.new()
	capsule.radius = girth
	capsule.height = maxf(HEIGHT * stature, girth * 2.0)
	collision_layer = 2
	collision_mask = 0
	_shape = CollisionShape3D.new()
	_shape.shape = capsule
	_shape.position.y = capsule.height / 2
	add_child(_shape)
	_nameplate = Nameplate.new(self)
	add_child(_nameplate)


## Starts the battle as its wizard is: as strong, as quick and as well armed.
func _take_after(who: Wizard) -> void:
	max_hp = who.max_hp()
	hp = max_hp
	lowest_hp = hp
	max_mp = who.movement()
	max_energy = who.max_energy()
	energy = max_energy
	energy_per_turn = who.breath()
	nerve.fill(who.max_nerve())
	parry = who.parry()
	armour = who.armour()
	nerve.calm = clampf(who.boon("calm"), 0.0, 0.9)
	for id: String in abilities:
		_own[id] = who.ability(id)


## One of Abilities.ALL as this unit does it.
func ability(id: String) -> Dictionary:
	if id not in _own:
		_own[id] = Beings.ability_of(id, class_id)
		var skill: int = Beings.of(class_id).get("skill", Growth.AVERAGE)
		if _own[id].get("melee", false):
			_own[id]["aim"] = (skill - Growth.AVERAGE) * Growth.AIM_PER_SKILL
	return _own[id]


## The attack that decides how it fights, and what it reacts with. The Foe's
## chosen only strike those who come to them.
func usual_attack() -> String:
	return Beings.of(class_id)["ranged"] if chosen else abilities[0]


## Whether its wizard has something with a yes or no effect, like light feet.
func has_boon(what: String) -> bool:
	return wizard != null and wizard.boon(what) > 0.0


## What a stranger would take them for, "male" or "female", or nothing if they
## couldn't say.
func seems() -> String:
	return Figure.LOOKS.get(look, {}).get("seems", "")


## The name of whoever the enemy think that this is.
func taken_for() -> String:
	return sent_by.title if sent_by and wizard else title


## Who gets the credit for what it does.
func master() -> Unit:
	return bound_to if bound_to else sent_by if sent_by else self


## Whether the player knows that it is there: they see it, or did this turn.
func is_known() -> bool:
	return spotted or remembered


## Whether some wizard made it, and it is nobody that anyone will miss.
func is_conjured() -> bool:
	return sent_by != null or bound_to != null


## The health that somebody who is hit by this loses.
func harm_from(data: Dictionary) -> int:
	if fireproof and data["kind"] == "fire":
		return 0
	var damage := Abilities.through_armour(data, data["damage"], armour)
	return Abilities.against_spirit(data, damage) if bound_to else damage


## Whether the player should be told that something would hurt them.
func is_at_risk() -> bool:
	return spotted and team != Team.COMMONS and sent_by == null


func eye() -> Vector3:
	return global_position + Vector3.UP * eye_height()


func eye_height() -> float:
	return Senses.EYE * stature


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


## Whether swamp and water are no slower for it than firm ground.
func is_at_home_in_water() -> bool:
	return look in Elements.AT_HOME_IN_WATER


## Seconds that a stride takes. Through a swamp it is slow and heavy. `drag` is
## from NavField.drag_at.
func time_to(point: Vector3, slower := 1.0, drag := 1.0) -> float:
	return global_position.distance_to(point) * slower * (Wading.CYCLE / Wading.GROUND if drag >= Elements.MIRE_COST else drag / RUN_SPEED)


func step_to(point: Vector3, slower := 1.0, drag := 1.0) -> void:
	face(point)
	if moving:
		figure.travel(drag)
	var tween := create_tween()
	tween.tween_property(self, "global_position", point, time_to(point, slower, drag))
	await tween.finished


## Whether it lies on the ground but could still be saved.
func is_down() -> bool:
	return dying > 0 or asleep


## The fallen can still be pointed at, but lie flat.
func _show_fallen() -> void:
	if fled or _shape == null:
		return
	collision_layer = 2 if is_down() else 0
	_nameplate.visible = is_down()
	_nameplate.lower()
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
	gone.emit()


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


## The energy that it will have when its next turn starts, there or in smoke.
func energy_next(choking := false) -> float:
	return maxf(0.0, energy - Elements.SMOKE_CHOKES) if choking else minf(energy + energy_per_turn, max_energy)


## Whether anything it can do takes energy. Beasts and most soldiers never need any.
func needs_energy() -> bool:
	return abilities.any(func(id: String) -> bool: return ability(id)["energy"] > 0.0)


func start_turn(choking := false) -> void:
	answered.clear()
	reserved = ""
	flying = maxi(0, flying - 1)
	mp = max_mp * (Elements.STUCK if stuck else 1.0)
	stuck = false
	energy = energy_next(choking)
	for id: String in cooldowns.keys():
		cooldowns[id] = maxi(0, cooldowns[id] - 1)


## Empty if the unit can use the ability now, otherwise the reason it can't.
func why_not(id: String) -> String:
	var data := ability(id)
	if dragging:
		return "hands full"
	if id in _done:
		return "only once a battle"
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
	unheeded = false
	if id == reserved:
		reserved = ""
	mp -= data["mp"]
	energy -= data["energy"]
	if data["cooldown"] > 0:
		cooldowns[id] = data["cooldown"]
	if data.get("once", false):
		_done[id] = true


func change_hp(amount: int) -> void:
	hp = clampi(hp + amount, 0, max_hp)
	lowest_hp = mini(lowest_hp, hp)
	refresh_label()
	if hp == 0 and alive:
		alive = false
		collision_layer = 0
		_nameplate.visible = false
		figure.act("fall")
		lie()
		gone.emit()
	elif amount < 0 and alive:
		figure.act("hit")


## Shows how it is now. Whoever changes its title or its nerve calls this.
func refresh_label() -> void:
	if _nameplate:
		_nameplate.refresh()


## For those who are only there to be looked at.
func hide_name() -> void:
	_nameplate.visible = false
