class_name CrowsSpell
extends PersonSpell
## Sets a flock of crows on somebody.


func unfit(cast: Cast) -> String:
	if cast.target.bound_to:
		return "Crows won't go near a spirit"
	return "Already mobbed by crows" if cast.target.mobbed else cast.battle.lingering.keeps_crows_off(cast.target.global_position)


## Nobody can tell who sent them.
func happen(cast: Cast) -> void:
	var battle := cast.battle
	if cast.target.double_of:
		battle.hud.say("Crows fly straight through %s" % cast.target.title)
		await battle.attack_shown()
		return
	battle.lingering.mob(cast.unit, cast.target, cast.data)
	battle.watch.alarm(cast.target, cast.target.global_position)
	battle.hud.say("Crows mob %s" % cast.target.title)
	await battle.get_tree().create_timer(Flock.ARRIVAL + 0.6).timeout
	await battle.attack_shown()


func describe(cast: Cast) -> String:
	return "Mob %s for %s: about a third of its aim, and no reactions" % [cast.target.title, Words.count(cast.data["turns"], "turn")] + guide(cast)


func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	for wizard in wizards:
		var there := wizard.global_position
		found.append(cast.at(there, wizard).valued(56.0 + wizard.kills * 4.0 - there.distance_to(cast.unit.global_position) * 0.3))
	return found
