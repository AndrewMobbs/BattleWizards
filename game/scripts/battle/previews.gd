class_name Previews
extends RefCounted
## Says what would happen at the place under the mouse, and draws it.

var battle: Battle
## What was pointed at last, so that nothing is worked out twice.
var _key := ""
var _words := ""


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Works everything out again, even if the mouse hasn't moved.
func forget() -> void:
	_key = ""


func hover(screen: Vector2) -> void:
	if battle.busy or battle.over or not battle.player_turn or battle.selected == null:
		battle.hud.set_tooltip("")
		return
	var found := battle.pointer.pick(screen)
	if found.is_empty():
		battle.hud.set_tooltip("")
		battle.overlays.clear_preview()
		return
	var point: Vector3 = found["point"]
	var target: Unit = found.get("unit")
	var door: Door = null if battle.ability else found.get("door")
	var key := "%s %s %s %s" % [point.snapped(Vector3.ONE * 0.1), target, battle.ability, door]
	if key != _key:
		_key = key
		battle.overlays.clear_preview()
		_words = battle.siege.describe(door) if door else at(point, target)
	battle.hud.set_tooltip(_words, screen)


## Draws the preview for the hovered spot and returns its description.
func at(point: Vector3, target: Unit) -> String:
	battle.overlays.clear_preview()
	if battle.ability:
		return _of_ability(point, target)
	if target and target.is_down():
		return "%s is in a coma. Drag them to the edge of the map, or win" % target.title if target.asleep else "%s is dying. Bring another wizard to use the sleep-thorn" % target.title
	if target and target.team == Unit.Team.COMMONS:
		return "%s\nLives here, and takes no side" % target.title
	if target and target.sent_by:
		return "%s\n%s" % [target.title, Semblance.of(battle, target).about()]
	if target and target.bound_to:
		return "%s  %d/%d\n%s" % [target.title, target.hp, target.max_hp, RaisedSpirit.of(battle, target).terms()]
	if target:
		return "%s  %d/%d%s" % [target.title, target.hp, target.max_hp, ("" if target.alert else "\nUnaware of you") + ("\nOut of sight now" if target.remembered else "")] + ("\n" + battle.lingering.crows_left(target) if target.mobbed else "") + ("\nDrawn by the light" if target.lured else "")
	var path := battle.walks.route(point)
	var lasting := battle.lingering.describe(point)
	if lasting:
		lasting = "\n" + lasting
	if path.is_empty():
		var kept := battle.selected.reserved
		return "Out of reach" + (" with %s reserved" % battle.selected.ability(kept)["name"] if kept else "") + lasting
	battle.overlays.show_path(path)
	if battle.walks.is_flight(point):
		return "Fly: %.1f movement" % Rules.flight_cost(Flying.distance_to(battle.walks.landing, point)) + ("\nTHROUGH DANGER" if battle.flying.is_perilous(path) else "") + lasting + "\n" + cover(point)
	var on_foot := "On foot, and can still fly afterwards\n" if battle.walks.landing else ""
	var cost := Rules.move_cost(battle.nav.effort_of(path, battle.selected.is_at_home_in_water()) * battle.pace(battle.selected), battle.is_sprinting(battle.selected))
	var text := on_foot + "%.1f movement" % Rules.tenths(cost.x)
	if cost.y > 0:
		text += ", %.1f energy" % Rules.tenths(cost.y)
	for spot in path:
		var perils := battle.lingering.perils_at(spot)
		if not perils.is_empty():
			text += "\nTHROUGH THE %s" % ("STORM" if perils[0] is StormCloud else "FIRE")
			break
	var drags := Array(path).map(battle.nav.drag_at.bind(battle.selected.is_at_home_in_water()))
	if Elements.MIRE_COST in drags:
		text += "\nWading through swamp"
	if Elements.WADE_COST in drags:
		text += "\nWading through water"
	if RaisedSpirit.safe_part(battle, battle.selected, path).size() < path.size():
		text += "\nIT BLOWS APART UNDER A ROOF"
	var prospect := battle.fallen.prospect(battle.selected, path[path.size() - 1])
	if prospect:
		text += "\n" + prospect
	return text + lasting + "\n" + cover(path[path.size() - 1])


## Who could see the chosen wizard standing there, and who would strike at them.
func cover(there: Vector3) -> String:
	var watchers := 0
	var worst := 0.0
	var ready := 0
	for foe in battle.living(Unit.Team.FOE):
		if not foe.is_known():
			continue
		var seen := battle.aim.exposure(foe.eye(), there)
		if seen > 0.0:
			watchers += 1
			var id := foe.usual_attack()
			var shot := Abilities.hit_chance(foe.ability(id), foe.global_position.distance_to(there), seen)
			if foe not in battle.selected.answered and foe.alert and not foe.mobbed and not foe.lured and not foe.nerve.is_shaken() \
					and foe.why_not(id) == "" and shot * Rules.REACTION_AIM >= Rules.REACTION_MIN_CHANCE:
				ready += 1
			worst = maxf(worst, seen)
	if watchers == 0:
		return "Out of sight of known enemies"
	if battle.selected.unheeded:
		return "In view of %d, who won't strike at it" % watchers
	return "In view of %d, at most %d%% exposed\n%d could react" % [watchers, roundi(worst * 100), ready]


## What the chosen ability would do there. A line has its first end where the
## player clicked, and until then this shows where that would be.
func _of_ability(point: Vector3, target: Unit) -> String:
	var cast := Cast.new(battle, battle.selected, battle.ability, point, target)
	if battle.line_from != Vector3.INF:
		cast = cast.at(battle.line_from, null, point)
	return cast.spell.preview(cast)


## Shows how far the chosen ability reaches, with a mark on everyone it could be
## used on from here, and on fires if it could put them out or draw on them.
func show_range(unit: Unit) -> void:
	var data: Dictionary = unit.ability(battle.ability)
	if "douses" in data or data["kind"] in ["storm", "fog"] or data["kind"] == "raise" and unit.class_id == "magus":
		battle.overlays.show_fires(battle.lingering.of(Blaze))
	battle.overlays.spell_range.mesh = RangeView.draw(battle.map, unit, data)
	for other in battle.units:
		var cast := Cast.new(battle, unit, battle.ability, other.global_position, other)
		if not other.alive or not other.spotted or not cast.is_at_person() or cast.problem():
			continue
		if not cast.is_attack():
			battle.overlays.mark(other, Overlays.FRIEND_COLOUR)
			continue
		var there := cast.faded().data
		var words := "%d%%" % roundi(battle.aim.chance(unit, battle.ability, other) * 100)
		if there["damage"] > 0:
			words += "  -%d" % other.harm_from(there)
		battle.overlays.mark(other, Overlays.ENEMY_COLOUR, words)
