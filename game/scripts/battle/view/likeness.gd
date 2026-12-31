class_name Likeness
extends RefCounted
## Makes the model that somebody has in a battle, whichever sort of model it is.


## `variety` tells people of one kind apart.
static func of(unit: Unit, variety: int) -> AnimatedModel:
	if unit.team == Unit.Team.COMMONS:
		return _villager(unit, variety)
	if unit.class_id in Beings.FYLGJUR:
		return _spirit_beast(unit)
	if unit.look in Beast.KINDS:
		return _beast(unit, variety)
	return _person(unit, variety)


static func _villager(unit: Unit, variety: int) -> Commoner:
	var commoner := Commoner.new()
	unit.add_child(commoner)
	commoner.dress(Beings.of(unit.class_id)["kind"], variety)
	return commoner


static func _beast(unit: Unit, variety: int) -> Beast:
	var beast := Beast.new()
	unit.add_child(beast)
	beast.setup(unit.look, fposmod(variety * 0.37, 1.0))
	return beast


static func _spirit_beast(unit: Unit) -> SpiritBeast:
	var beast := SpiritBeast.new()
	unit.add_child(beast)
	beast.setup(unit.look)
	return beast


static func _person(unit: Unit, variety: int) -> Figure:
	var data := Beings.of(unit.class_id)
	var person := Figure.new()
	var wizard := unit.wizard
	unit.add_child(person)
	# The Foe's chosen lead whoever they are with, but aren't dressed as bandit chiefs.
	var chief: bool = data.get("chief", false)
	person.setup(unit.look, data["colour"], data["weapon"], -1 if chief else variety, wizard.held() if wizard else null)
	if wizard and "offhand" in wizard.worn and "wear" in Items.of(wizard.worn["offhand"]):
		person.wear(Items.of(wizard.worn["offhand"])["wear"])
	if data.get("fireproof", false):
		person.glow()
	if chief and unit.look == "bandit":
		person.wear_as_chief()
	return person
