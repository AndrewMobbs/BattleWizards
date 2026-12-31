class_name BogLight
extends LastingSpell
## A will-o'-the-wisp over a bog. Enemies who see it go after it and forget the squad,
## until one of them reaches it and finds nothing there. Neither wind nor weather does
## anything to it, and fog doesn't hide it: it belongs to the bog, and lasts no longer
## than the bog does. FoeTurn has them follow it.

## What it does to somebody. Those who are told old tales about such lights may know better.
enum Pull { NONE, PERHAPS, SURE }

## How near somebody must come to find that there is nothing there.
const REACH := 1.2
## How much there is of it to see, beside a grown person.
const STATURE := 0.6
## The chance that one of those who were told the tales remembers them in time.
const KNOWS_BETTER := 0.5

var at := Vector3.ZERO
## Those who remembered the tales, and those who have set out after it. They go on
## even if a wall comes between.
var _wise: Dictionary[Unit, bool] = {}
var _following: Dictionary[Unit, bool] = {}


func _init(in_battle: Battle, place: Vector3, data: Dictionary) -> void:
	super(in_battle)
	at = place
	turns = data["turns"]
	view = Wisp.new()
	view.position = at
	for foe in battle.living(Unit.Team.FOE):
		if _pull_on(battle, foe) == Pull.PERHAPS and battle.rng.randf() < KNOWS_BETTER:
			_wise[foe] = true


## The nearest one that draws somebody, or null.
static func drawing(in_battle: Battle, unit: Unit) -> BogLight:
	var nearest: BogLight = null
	for light: BogLight in in_battle.lingering.of(BogLight):
		if light.draws(unit) and (nearest == null or unit.global_position.distance_to(light.at) < unit.global_position.distance_to(nearest.at)):
			nearest = light
	return nearest


## What one there would do to an enemy where they are now.
static func pull_from(in_battle: Battle, place: Vector3, unit: Unit) -> Pull:
	if unit.nerve.broken or unit.leaving or not in_battle.watch.sees_light(unit, place, STATURE):
		return Pull.NONE
	return _pull_on(in_battle, unit)


## The same for those who see it. Wizards know what it is, and so do the old monsters.
static func _pull_on(in_battle: Battle, unit: Unit) -> Pull:
	if unit.is_creature or unit.chosen or unit.bound_to or Beings.is_initiate(unit.class_id):
		return Pull.NONE
	return Pull.PERHAPS if _heard_the_tales(in_battle, unit) else Pull.SURE


## Whether they grew up where the old tales are still told. Those who came there to
## rule or to fight didn't.
static func _heard_the_tales(in_battle: Battle, unit: Unit) -> bool:
	if unit.place == null or Atlas.county_around(unit.place.title) != Atlas.OLD_TALES:
		return false
	var mission := in_battle.setup.mission
	if mission == null:
		return true
	if mission.enemy == Faction.FOE:
		return not mission.defending and not mission.hunting and not unit.is_chief
	return mission.enemy != Faction.WITCHFINDERS


func draws(unit: Unit) -> bool:
	if unit in _wise or unit.nerve.broken or unit.leaving:
		return false
	return unit in _following or pull_from(battle, at, unit) != Pull.NONE


func arrive() -> void:
	(view as Wisp).kindle()
	_mark_the_drawn()
	for foe in battle.living(Unit.Team.FOE):
		if foe.lured:
			beckon(foe)
			break


## Holds out a hand to somebody, who sets out after it.
func beckon(unit: Unit) -> void:
	_following[unit] = true
	var way := Vector3(unit.global_position.x, view.global_position.y, unit.global_position.z)
	if way.distance_to(view.global_position) > 0.1:
		view.look_at(way)
	(view as Wisp).beckon()


## Goes out if there is no bog under it any more.
func keep_to_bog() -> void:
	if not battle.nav.is_mired(at):
		battle.lingering.remove(self)


func describe(p: Vector3) -> String:
	if p.distance_to(at) > REACH:
		return ""
	return "Will-o'-the-wisp: %s, or until an enemy reaches it" % left()


func show_on_floor() -> void:
	view.visible = battle.cutaway.in_view(at)


func vanish() -> void:
	_mark_the_drawn()
	var fading := view.create_tween()
	fading.tween_interval((view as Wisp).go_out())
	fading.tween_callback(view.queue_free)


## Has the names of those who are going after a light say so.
func _mark_the_drawn() -> void:
	for foe in battle.living(Unit.Team.FOE):
		foe.lured = drawing(battle, foe) != null
