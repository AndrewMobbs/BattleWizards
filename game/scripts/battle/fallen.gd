class_name Fallen
extends RefCounted
## Wizards who are down: dying, asleep under the svefnþorn, or being dragged to
## safety. Also how wizards leave a battle, and what became of each of them.

## Metres from the middle of whoever drags someone to the middle of the dragged.
const TRAIL := 1.1

var battle: Battle
## The Fate of each wizard, once the battle is over.
var fates := {}
## Who has asked to leave the battle, and must confirm it.
var _leaving: Unit


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Called when a wizard has no health left.
func go_down(unit: Unit) -> void:
	let_go(unit)
	Semblance.dispel(battle, unit)
	unit.dying = Rules.DYING_TURNS
	battle.hud.say("%s is dying" % unit.title)


## Counts down at the end of each of the player's turns.
func pass_turn() -> void:
	_leaving = null
	for unit in down():
		if unit.dying > 0:
			unit.dying -= 1
			if unit.dying == 0:
				unit.died_in = battle.turn
				battle.hud.say("%s has died" % unit.title)
				battle.fx.floating_text(unit.global_position + Vector3.UP, "Dead", Color("ff8d70"))


## Everyone who could still be saved.
func down() -> Array[Unit]:
	return battle.units.filter(func(unit: Unit) -> bool: return unit.is_down() and not unit.fled)


## What a wizard can do about the fallen or the edge of the map, best first.
## Each has a name, a cost in movement, the reason it can't be done if there is
## one, and what does it.
func tasks(unit: Unit) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if unit.dragging:
		list.append(_task(unit, "Let go", 0.0, let_go.bind(unit)))
	else:
		for other in down():
			if not in_reach(unit, other):
				continue
			if other.dying > 0:
				list.append(_task(unit, "Sleep-thorn: %s" % other.title, Rules.THORN_COST, put_to_sleep.bind(unit, other)))
			elif not battle.units.any(func(who: Unit) -> bool: return who.dragging == other):
				list.append(_task(unit, "Drag %s" % other.title, Rules.GRAB_COST, take_hold.bind(unit, other)))
	if unit.dragging or battle.map.at_edge(unit.global_position):
		var name := "Leave with %s" % unit.dragging.title if unit.dragging else "Leave the battle"
		var way_out := _task(unit, "Really leave?" if _leaving == unit else name, 0.0, leave.bind(unit, unit.dragging))
		# Whoever drags someone sees from the start where they have to take them.
		if not _is_at_edge(unit):
			way_out["reason"] = "only at the edge of the map"
		list.append(way_out)
	return list


## Whether someone, or whoever they are dragging, is close enough to the edge to leave.
func _is_at_edge(unit: Unit) -> bool:
	return battle.map.at_edge(unit.global_position) or unit.dragging != null and battle.map.at_edge(unit.dragging.global_position)


## What a wizard with someone in tow is told of a place that they could walk to.
func prospect(unit: Unit, there: Vector3) -> String:
	return "They can leave the battle there, with %s" % unit.dragging.title if unit.dragging and battle.map.at_edge(there) else ""


## Clicking a fallen wizard does whatever the selected one can for them.
func tend_to(unit: Unit) -> void:
	var list := battle.tasks_for(battle.selected)
	for i in list.size():
		if unit in list[i]["act"].get_bound_arguments():
			battle.do_task(i)
			return
	battle.hud.say("Bring a wizard next to %s first" % unit.title)


func _task(unit: Unit, name: String, cost: float, act: Callable) -> Dictionary:
	return {"name": name, "cost": cost, "reason": "not enough movement points" if unit.mp < cost else "", "act": act}


func in_reach(unit: Unit, other: Unit) -> bool:
	return unit.global_position.distance_to(other.global_position) <= Rules.THORN_REACH \
			and battle.aim.exposure(unit.eye(), other.global_position) > 0.0


## The sleep-thorn, with which Odin put Brynhildr to sleep.
func put_to_sleep(unit: Unit, other: Unit) -> void:
	unit.mp -= Rules.THORN_COST
	unit.face(other.global_position)
	await unit.perform("mend")
	other.dying = 0
	other.asleep = true
	unit.deeds += Growth.DEED_SAVE
	battle.fx.burst(other.global_position + Vector3.UP * 0.4, Color(0.45, 0.6, 1.0), 30, 1.5, 0.15, 1.2)
	battle.hud.say("%s sleeps, and will live if they can be brought home" % other.title)


func take_hold(unit: Unit, other: Unit) -> void:
	unit.mp -= Rules.GRAB_COST
	unit.face(other.global_position)
	unit.dragging = other
	_leaving = null
	battle.hud.say("%s has hold of %s" % [unit.title, other.title])


## Whoever was about to leave is asked again, as they would now go alone.
func let_go(unit: Unit) -> void:
	unit.dragging = null
	_leaving = null


## Pulls whoever a wizard is dragging along behind them.
func haul(unit: Unit, point: Vector3) -> void:
	var body := unit.dragging
	var behind := body.global_position - point
	behind.y = 0.0
	if behind.length() < TRAIL:
		return
	var to := battle.nav.ground_below(point + behind.normalized() * TRAIL)
	var tween := body.create_tween()
	tween.tween_property(body, "global_position", to, unit.time_to(point, Rules.DRAGGING, battle.nav.drag_at(point, unit.is_at_home_in_water())))
	tween.tween_callback(body.lie)


## Walks off the map with whoever they are dragging, if anyone. It takes two presses.
func leave(unit: Unit, carried: Unit = null) -> void:
	if _leaving != unit:
		_leaving = unit
		var is_last := battle.real(Unit.Team.WIZARDS).size() == 1
		var left := down().filter(func(other: Unit) -> bool: return other != carried and (is_last or in_reach(unit, other)))
		var warning := "%s can't come back to this battle. Press again to leave" % (unit.title if carried == null else "%s and %s" % [unit.title, carried.title])
		if not left.is_empty():
			warning = "That leaves %s behind. Press again to leave" % _names(left)
		battle.hud.say(warning)
		return
	_leaving = null
	if carried:
		carried.leave()
	let_go(unit)
	Semblance.dispel(battle, unit)
	unit.leave()
	battle.hud.say("%s has left the battle%s" % [unit.title, " with %s" % carried.title if carried else ""])


## Settles what became of every wizard. Winning saves everyone who was not dead.
func settle(won: bool) -> void:
	for unit in battle.units:
		if unit.team != Unit.Team.WIZARDS or unit.is_conjured():
			continue
		if unit.is_down():
			var home := won or unit.fled
			fates[unit] = Fate.COMA if home else Fate.TAKEN if unit.asleep else Fate.DEAD
		elif unit.alive or unit.fled:
			fates[unit] = Fate.UNHURT if soundness(unit) == 1.0 else Fate.WOUNDED
		else:
			fates[unit] = Fate.DEAD


## How well someone comes out of the battle, from 0 to 1. It goes by the worst
## they were hurt, so there's nothing to gain from mending once it's won.
static func soundness(unit: Unit) -> float:
	return minf(1.0, float(unit.lowest_hp) / (unit.max_hp - Rules.SCRATCHES))


## The weeks of rest that someone needs for their wounds so far.
static func weeks_of_rest(unit: Unit) -> int:
	return unit.wizard.weeks_to_heal(Aftermath.WOUND_DAYS * (1.0 - soundness(unit)))


func report() -> String:
	var lines := PackedStringArray()
	for fate: int in Fate.NAMES:
		var who := fates.keys().filter(func(unit: Unit) -> bool: return fates[unit] == fate)
		if not who.is_empty():
			lines.append("%s: %s" % [Fate.NAMES[fate], _names(who)])
	return "\n".join(lines)


func _names(who: Array) -> String:
	return ", ".join(who.map(func(unit: Unit) -> String:
		return unit.title + (" (%s)" % Words.count(weeks_of_rest(unit), "week") if unit.wizard and fates.get(unit) == Fate.WOUNDED else "")))
