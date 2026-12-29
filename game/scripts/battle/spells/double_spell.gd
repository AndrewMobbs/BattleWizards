class_name DoubleSpell
extends Spell
## Makes a likeness of the caster, right beside them. See Doppelganger. It is cast
## wherever the player clicks, as there is nothing to aim.


func gap(_cast: Cast) -> float:
	return 0.0


func problem(cast: Cast) -> String:
	if Doppelganger.of(cast.battle, cast.unit):
		return "There is one already"
	return "No room beside %s" % cast.unit.title if _place(cast, true) == Vector3.INF else ""


func happen(cast: Cast) -> void:
	var battle := cast.battle
	var at := _place(cast)
	if at == Vector3.INF:
		battle.hud.say("There is somebody in the way")
		return
	battle.lingering.add(Doppelganger.new(battle, cast.unit, at, cast.data))
	battle.hud.say("%s is in two places at once" % cast.unit.title)
	await battle.get_tree().create_timer(0.6).timeout


func show(cast: Cast, refused: bool) -> void:
	if not refused:
		cast.battle.overlays.show_area(_place(cast, true), Vector3(Unit.RADIUS, Unit.HEIGHT, Unit.RADIUS), Overlays.CALM_COLOUR)


func describe(cast: Cast) -> String:
	return "Click to make a double of %s here, for %s\nIt walks and sees, and draws attacks. A blow that lands ends it" % [cast.unit.title, Words.count(cast.data["turns"], "turn")]


## The nearest free place that the caster could step to, or INF. With `known`, it
## goes by those whom the player can see, so as not to give away the rest.
func _place(cast: Cast, known := false) -> Vector3:
	var nav := cast.battle.nav
	var here := cast.unit.global_position
	# Far enough to step out of a swamp, which makes each metre count for more.
	var reach := nav.flood(here, cast.data["range"] * Elements.MIRE_COST, cast.battle.positions_except(cast.unit, known))
	var too_near := nav.blocked_by([here] as Array[Vector3])
	var best := Vector3.INF
	for node: int in reach.cost:
		var p := nav.position_of(node)
		var far := p.distance_to(here)
		if far <= cast.data["range"] and far < best.distance_to(here) and not too_near.has(node) and not reach.blocked.has(node):
			best = p
	return best if best == Vector3.INF else nav.ground_below(best)
