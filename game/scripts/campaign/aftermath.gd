class_name Aftermath
extends RefCounted
## What a battle leaves behind: for everyone who was in it, for the hundred it was
## fought over, and for what people think of those who fought there. There is one for
## each battle, and it is done with once it has been settled.

## Days in bed for losing all but the last of one's health, and in a coma.
const WOUND_DAYS := 45.0
const COMA_DAYS := 84.0
## The health of someone who came round because the field was theirs.
const COME_ROUND := 0.1
## Support won by driving a creature out of its lair, and by saving a hundred. What
## taking one brings depends on who had it, and is in Faction.SIDES.
const RID_OF_A_MONSTER := 5.0
const THANKS := 10.0
## Goodwill that the college loses in a county for each villager its squad kills
## there, and in every other county, where they only hear of it. When an enemy
## did it, the people hate that side and look to the college.
const BLOOD_PRICE := 15.0
const ILL_REPUTE := 3.0
const HATED := 25.0
const TURNED_TO := 6.0
## Alarm from which people speak of horror, and not only of something strange.
const HORROR := 10.0
## Order that goes from a county when its Reeve or Jarl is killed, and the support by
## which people there become surer of what they already thought of the college.
const LEADERLESS := 10.0
## Corruption that goes from a county when the Foe's servants are driven out.
const ROOTED_OUT := 15.0
## Chance of finding something ordinary after a battle.
const CHANCE_OF_SPOILS := 0.5

var realm: Realm
var about: Mission
var outcome: Outcome
var band: Band
## The hundred, its name, and its county.
var at := 0
var place := ""
var county := 0


func _init(of: Realm, mission: Mission, result: Outcome) -> void:
	realm = of
	about = mission
	outcome = result
	band = mission.band
	at = band.at
	place = Atlas.name_of(at)
	county = Atlas.county_of(at)


func settle() -> void:
	var at_work := about.chosen.any(func(who: Chosen) -> bool: return who.errand == Chosen.Errand.WORK and not who.is_travelling())
	ChosenPlans.judge(realm, at, about.chosen, outcome.victory, outcome.servants)
	var risen := _teach()
	band.steps = 0
	_come_round()
	_meet_their_fates()
	if outcome.lord_killed:
		_after_their_lord()
	if about.defending:
		_after_defending()
	elif about.hunting:
		_after_the_hunt(at_work)
	elif not outcome.victory:
		realm.tell("The squad is driven out of %s" % place)
	else:
		_plunder()
		if about.enemy == Faction.OUTLAWS:
			_after_bandits()
		elif about.creature:
			_after_a_monster()
		else:
			_after_a_conquest()
	_answer_for_the_dead()
	_answer_for_spirits()
	if not outcome.victory:
		realm.groups.fall_back(band)
	realm.groups.put_to_bed(band)
	realm.groups.drop_empty()
	for wizard in risen:
		if wizard in realm.wizards:
			Reports.praise(realm, wizard)
	realm.check_ending()


# --- The squad ---

## Everyone who comes home has learned something. A small squad learns more.
## Returns those who have reached another level.
func _teach() -> Array[Wizard]:
	var risen: Array[Wizard] = []
	if outcome.fates.is_empty():
		return risen
	var share := outcome.beaten * Groups.PARTY / outcome.fates.size() + (Growth.WORTH_OF_WINNING if outcome.victory else 0)
	for wizard: Wizard in outcome.fates:
		if Fate.is_lost(outcome.fates[wizard]):
			continue
		wizard.battles += 1
		if wizard.learn(roundi(share + outcome.deeds.get(wizard, 0.0))) > 0:
			realm.tell("%s is now level %d" % [wizard.title, wizard.level])
			risen.append(wizard)
	return risen


## If nobody is left standing on a field that they have won, the hardiest has time
## to come round.
func _come_round() -> void:
	var fates := outcome.fates.values()
	if outcome.victory and Fate.COMA in fates and fates.all(func(fate: int) -> bool: return fate in [Fate.COMA, Fate.DEAD]):
		var hardiest: Wizard = outcome.fates.find_key(Fate.COMA)
		outcome.fates[hardiest] = Fate.WOUNDED
		outcome.health[hardiest] = COME_ROUND


func _meet_their_fates() -> void:
	for wizard: Wizard in outcome.fates:
		if outcome.fates[wizard] in [Fate.WOUNDED, Fate.COMA]:
			wizard.hurt_in = realm.week
		match outcome.fates[wizard]:
			Fate.WOUNDED:
				wizard.recovery = WOUND_DAYS * (1.0 - outcome.health[wizard])
				wizard.note = ""
			Fate.COMA:
				wizard.recovery = COMA_DAYS
				wizard.note = Wizard.COMA
			Fate.DEAD:
				_lose(wizard, "dead", outcome.victory)
			Fate.TAKEN:
				_lose(wizard, "in the hands of the enemy", outcome.victory)
	if not band.can_travel():
		# There is nobody left to carry them away.
		for wizard in band.carried():
			_lose(wizard, "in the hands of the enemy", false)


## What the lost were carrying comes home with the others if they won.
func _lose(wizard: Wizard, how: String, comes_home: bool) -> void:
	band.wizards.erase(wizard)
	realm.wizards.erase(wizard)
	for slot: String in wizard.worn:
		var id: String = wizard.worn[slot]
		if comes_home:
			realm.college.store.append(id)
		elif Items.of(id).get("artefact", false):
			# It will turn up again one day.
			realm.college.found.erase(id)
			realm.tell("%s is lost" % Items.of(id)["name"])
	wizard.worn.clear()
	realm.tell("%s is %s" % [wizard.title, how])


## What the squad finds once it has won. Lairs hide artefacts, and so do the
## Foe's castles.
func _plunder() -> void:
	var treasure := ""
	var hundred := realm.hundreds[at]
	# One that is far from home has left its hoard there, and nobody hides another.
	var is_hoard := about.creature != "" and hundred.intruder < 0 and not hundred.emptied
	if is_hoard:
		treasure = Items.HOARDS[about.creature]
		hundred.emptied = true
	if is_hoard or not about.creature and about.enemy == Faction.FOE and Atlas.is_castle(at):
		if treasure == "" or treasure in realm.college.found:
			treasure = realm.college.unfound()
	if treasure:
		realm.college.gain(treasure)
		realm.tell(("Among the bones is an artefact: %s" if is_hoard else "In the treasury is an artefact: %s") % Items.of(treasure)["name"])
	elif realm.rng.randf() < CHANCE_OF_SPOILS:
		var goods := Items.goods() + Items.crafts()
		var spoil := goods[realm.rng.randi() % goods.size()]
		realm.college.store.append(spoil)
		realm.tell("The squad finds a %s" % Items.of(spoil)["name"].to_lower())


# --- The hundred ---

func _after_defending() -> void:
	realm.call_off(at)
	if outcome.victory:
		realm.please(county, THANKS)
		Order.stir(realm.hundreds[at], Order.STOOD_FIRM)
		realm.record("saved", at, {"by": about.enemy}, "%s is saved" % place)
		return
	realm.tell("%s is lost" % place)
	Order.overrun(realm, at)
	var heir := Attacks.falls_to(realm, at, about.enemy)
	Annals.record_fall(realm, at, about.enemy, Faction.PLAYER, heir == about.enemy)
	realm.take(at, heir)


## The head of the county is dead. Those who like the college look to it instead, and
## those who don't turn to the witchfinders. This comes before anything else that the
## battle does to what people think, which would muddle who likes it. Next door, it
## never leaves a place lawless, for the same reason as in Order.overrun.
func _after_their_lord() -> void:
	var friendly := Allegiance.likes_the_college(Allegiance.of_county(realm, county))
	for i: int in Atlas.hundreds_of(county):
		var hundred := realm.hundreds[i]
		if realm.holder(i) == Faction.NOBODY:
			Order.stir(hundred, -LEADERLESS, Order.LAWLESS)
		if Allegiance.likes_the_college(hundred.support):
			Allegiance.sway(hundred.support, Faction.PLAYER, LEADERLESS * Dominion.share(realm))
		else:
			Allegiance.sway(hundred.support, Faction.WITCHFINDERS, LEADERLESS)
	var who := "the %s of %s" % [about.lord(), Atlas.COUNTIES[county]["name"]]
	var views := "People there look to the college instead" if friendly else "People there hate the college all the more for it"
	realm.record("lord_killed", at, {"who": who}, "%s is dead, and there is less order all over the county. %s" % [who.left(1).to_upper() + who.substr(1), views])


func _after_the_hunt(at_work: bool) -> void:
	if outcome.victory:
		realm.please(county, THANKS)
		if at_work:
			realm.counties[county].darken(-ROOTED_OUT)
		realm.tell("%s is rid of the Foe's servants" % place)
	else:
		realm.tell(("The squad is driven off, and the Foe's work in %s goes on" if at_work else "The squad is driven off, and the Foe's servants go on from %s") % place)


func _after_bandits() -> void:
	# Nobody thanks the college for ending what it began.
	if realm.counties[county].blamed == 0:
		realm.please(county, Faction.SIDES[about.enemy]["conquest"])
	Order.relieve(realm, at)
	realm.record("cleared", at, {}, "%s is rid of its bandits" % place)
	realm.ask("cleared", county, at)


## Nobody mourns a monster. Those that it had overrun are more grateful than those who
## only lived near its lair, and have a say in who keeps the law afterwards.
func _after_a_monster() -> void:
	var at_home := Monsters.beat(realm, at)
	realm.please(county, RID_OF_A_MONSTER if at_home else THANKS)
	Order.relieve(realm, at)
	if at_home or realm.hundreds[at].held_before == Faction.PLAYER:
		realm.record("monster", at, {}, "%s is taken" % place if at_home else "%s is rid of its monsters, and the college's again" % place)
		realm.take(at, Faction.PLAYER)
	else:
		realm.record("monster", at, {}, "%s is rid of its monsters" % place)
		realm.ask("rid", county, at)


func _after_a_conquest() -> void:
	realm.please(county, Faction.SIDES[about.enemy]["conquest"])
	if about.enemy == Faction.NOBODY:
		Allegiance.sway_county(realm, county, Faction.WITCHFINDERS, Allegiance.ALARM)
	Order.overrun(realm, at)
	realm.tell("%s is taken" % place)
	Annals.record_fall(realm, at, Faction.PLAYER, about.enemy)
	realm.take(at, Faction.PLAYER)


## Those who have seen a spirit raised want somebody to keep such things away, whichever
## side it fought for.
func _answer_for_spirits() -> void:
	if outcome.alarm <= 0.0:
		return
	Allegiance.sway(realm.hundreds[at].support, Faction.WITCHFINDERS, outcome.alarm)
	realm.tell("People in %s saw %s. %s to the witchfinders" % [place, "the dead walk" if outcome.alarm >= HORROR else "a spirit raised", "Many turn" if outcome.alarm >= HORROR else "Some turn"])


## The people turn against whoever killed their neighbours, whether or not it was
## meant.
func _answer_for_the_dead() -> void:
	var where: String = Atlas.COUNTIES[county]["name"]
	for side: Faction.Side in outcome.wronged:
		var dead: int = outcome.wronged[side]
		if dead == 0:
			continue
		var who := Words.count(dead, "villager")
		realm.record("killed", at, {"by": side, "count": dead})
		match side:
			Faction.PLAYER:
				for other in realm.counties.size():
					realm.please(other, -(BLOOD_PRICE if other == county else ILL_REPUTE) * dead)
				realm.tell("Your squad killed %s. %s turns against the college" % [who, where])
			Faction.FOE, Faction.WITCHFINDERS:
				realm.counties[county].resent(side, HATED * dead)
				realm.please(county, TURNED_TO * dead)
				realm.tell("%s killed %s. %s turns against them" % [Faction.name_of(side), who, where])
