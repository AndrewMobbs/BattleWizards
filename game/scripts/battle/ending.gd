class_name Ending
extends RefCounted
## The way out of a battle. Whatever comes after it, the enemy may still be moving when
## the player asks to leave, so everything stops first, and only then does the scene
## change.

const HOME := "res://scenes/realm.tscn"
const FIELD := "res://scenes/main.tscn"
## How many times faster what has begun is played to its end.
const HURRY := 20.0

var battle: Battle
var _is_leaving := false


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Starts again, or if the battle is over, comes back to the same place later.
func fight_again() -> void:
	var setup := battle.setup
	if battle.over and setup.mission:
		leave()
		return
	if battle.over:
		if setup.hundred == null:
			setup.go_on(0)
		battle.leave_marks()
		setup.hundred.pass_days(Rules.DAYS_AWAY)
	_leave_for(FIELD, setup)


## Goes on to the next place. A battle that isn't over leaves no trace.
func travel() -> void:
	var setup := battle.setup
	if setup.mission:
		battle.hud.say("There is a battle to fight here first")
		return
	if battle.over and setup.hundred:
		battle.leave_marks()
	for each in setup.tour:
		each.pass_days(Rules.DAYS_AWAY)
	setup.go_on(1)
	_leave_for(FIELD, setup)


## Goes back to the map that the battle belongs to, once it is over.
func leave() -> void:
	if battle.over and battle.setup.mission:
		_go_home()


## What the button for leaving says. A battle without a campaign has no map to go to.
func way_out() -> String:
	return "Back to the map (%s)" % Keys.written(Keys.BATTLE["leave"]) if battle.setup.mission else ""


## What else can be done now that a battle without a campaign is over.
func choices() -> String:
	return "\n\nPress R to come back in four weeks, or M to go elsewhere" if DebugMode.on and battle.setup.mission == null else ""


## Lets nothing new begin, and waits for what has.
func wind_down() -> void:
	battle.over = true
	var pace := Engine.time_scale
	Engine.time_scale = maxf(pace, HURRY)
	while battle.busy:
		await battle.get_tree().process_frame
	Engine.time_scale = pace


## Takes the news of the battle back to the strategic game.
func _go_home() -> void:
	if _is_leaving:
		return
	battle.leave_marks()
	Realm.current.finish_battle(battle.setup.mission, outcome())
	_leave_for(HOME, null)


func _leave_for(scene: String, next: Setup) -> void:
	if _is_leaving:
		return
	_is_leaving = true
	Battle.next = next
	battle.hud.set_loading(true)
	await wind_down()
	battle.get_tree().change_scene_to_file(scene)


## What the campaign is told of the battle.
func outcome() -> Outcome:
	var result := Outcome.new()
	result.victory = battle.won
	var fates := battle.fallen.fates
	for unit: Unit in fates:
		result.fates[unit.wizard] = fates[unit]
		result.health[unit.wizard] = Fallen.soundness(unit)
		result.deeds[unit.wizard] = minf(unit.deeds, Growth.MOST_FOR_DEEDS)
		unit.wizard.kills += unit.kills
	for unit in battle.units:
		if unit.team == Unit.Team.FOE and not unit.alive:
			result.beaten += Beings.worth(unit.class_id) if unit.chosen == null else Growth.WORTH_OF_CHOSEN * (0.4 if unit.fled else 1.0)
			if unit.class_id == "chief" and not unit.fled and battle.setup.mission.lord():
				result.lord_killed = true
		if unit.chosen:
			result.servants[unit.chosen] = Outcome.Parting.of(not unit.alive and not unit.fled, float(unit.hp) / unit.max_hp)
			if unit.hurt_by:
				unit.chosen.grudge = unit.hurt_by
	var deaths := battle.commons.deaths
	result.wronged = {Faction.PLAYER: deaths.get(Unit.Team.WIZARDS, 0), battle.setup.mission.enemy: deaths.get(Unit.Team.FOE, 0)}
	result.alarm = battle.commons.alarm()
	return result
