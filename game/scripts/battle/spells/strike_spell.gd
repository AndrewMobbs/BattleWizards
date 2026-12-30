class_name StrikeSpell
extends PersonSpell
## A blow, or anything loosed at one person that may miss.


func happen(cast: Cast) -> void:
	if cast.target.alive:
		await strike(cast)
	await cast.battle.attack_shown()


## Whether enemies choose it along with where to stand, as they do an ordinary
## blow, and not before they move.
func goes_with_moving() -> bool:
	return true


## What it would take from somebody who is hit, in health.
func harm(data: Dictionary, target: Unit) -> float:
	return target.harm_from(data)


## The most that it could take from anyone.
func most_harm(data: Dictionary) -> float:
	return data["damage"]


func unfit(cast: Cast) -> String:
	if cast.target.bound_to == null or cast.data["damage"] <= 0 or cast.target.harm_from(cast.data) > 0:
		return ""
	return "Fire does %s no harm" % cast.target.title if cast.data["kind"] == "fire" else "%s goes straight through a spirit" % cast.data["name"]


## What an enemy would get out of it besides.
func gain(_data: Dictionary, _unit: Unit) -> float:
	return 0.0


## Something that happens as it is let go, whether or not it hits.
func let_go(_cast: Cast) -> void:
	pass


## One attempt at the target, with the aim multiplied by `aim_factor`.
func strike(cast: Cast, aim_factor := 1.0) -> void:
	var battle := cast.battle
	var unit := cast.unit
	var target := cast.target
	let_go(cast)
	var distance := unit.global_position.distance_to(target.global_position)
	var showing := battle.aim.clear_shot(unit, cast.data, target)
	var steady := aim_factor * battle.aim.steadiness(unit)
	var likely := Abilities.hit_chance(cast.data, distance, showing, target.parry) * steady
	# Struck through a wall, nobody can tell where it came from.
	var unseen := battle.aim.is_guided(unit, cast.data, target) and battle.aim.exposure_of(unit.eye(), target) <= 0.0
	if target.team == Unit.Team.FOE:
		battle.watch.alarm(target, target.global_position if unseen else unit.global_position)
	var luck := battle.rng.randf()
	# Whatever is loosed at an illusion goes through it.
	var is_real := target.double_of == null
	var hit: bool = luck < likely and (is_real or cast.data.get("melee", false))
	# It would have hit someone who parries no better than most.
	var parried: bool = is_real and not hit and luck < Abilities.hit_chance(cast.data, distance, showing) * steady
	var struck: Unit = null
	if not cast.data.get("melee", false):
		var to := battle.aim.mark(unit.eye(), target)
		if not hit:
			to += Vector3(battle.rng.randf_range(-1, 1), battle.rng.randf_range(0.4, 1.0), battle.rng.randf_range(-1, 1))
			if not unseen:
				struck = _astray(cast, to)
				to = chest(struck) if struck else wide(cast, to)
		if unseen and Bolts.KINDS[cast.data["bolt"]].get("find_a_way", false):
			if not hit:
				to = battle.aim.first_met(chest(target), to)
			var way := Flight.new(battle).find(unit.palm(to), to)
			await battle.fx.bolts.loose(cast.data["bolt"], way[0], way[-1], unit.global_position, hit, 0.0, way)
		elif unseen:
			battle.fx.bolts.dark_cloud(unit.eye(), Bolts.SPIRIT)
			await battle.get_tree().create_timer(0.4).timeout
			battle.fx.bolts.dark_cloud(to, Bolts.SPIRIT)
		else:
			await loose(cast, to, hit)
	if hit and not is_real:
		_shatter(cast)
	elif hit:
		await landed(cast)
	elif struck:
		_hit_instead(cast, struck)
	elif parried:
		await _turn_aside(cast)
	else:
		battle.hud.say(_attempt(cast) + "missed")
		battle.fx.floating_text(target.eye(), "Miss", Color("dddddd"))


## A blow lands on somebody's double, and that is the end of it.
func _shatter(cast: Cast) -> void:
	cast.battle.hud.say(_attempt(cast) + "nobody was there")
	cast.battle.fx.floating_text(cast.target.eye(), "Shattered", Color("bfe3ff"))
	Doppelganger.dispel(cast.battle, cast.target)


## A shot that missed its mark hurts whoever it met.
func _hit_instead(cast: Cast, struck: Unit) -> void:
	var damage := roundi(cast.data["damage"])
	cast.battle.hud.say(_attempt(cast) + "missed, and hit %s for %d" % [struck.title if struck.class_id != "child" else "a child", damage])
	cast.battle.harm.show_wound(struck, chest(struck))
	cast.battle.harm.strike(cast.unit, struck, damage)


## Shows that the target's own skill saved them.
func _turn_aside(cast: Cast) -> void:
	var battle := cast.battle
	var target := cast.target
	var armed := target.figure.can_parry()
	battle.hud.say(_attempt(cast) + ("parried" if armed else "dodged"))
	battle.fx.floating_text(target.eye(), "Parried" if armed else "Dodged", Color("ffe08a"))
	if not armed:
		target.figure.dodge()
		return
	target.face(cast.unit.global_position)
	target.figure.parry()
	await battle.get_tree().create_timer(Parrying.RAISING).timeout
	var steel := target.figure.guards_with_steel()
	if cast.unit.figure.strikes_with_steel() or not steel:
		battle.fx.bolts.clash(target.figure.guard_at(), steel)


## Whether a miss can still hurt whoever it meets. Spirits and crows know whom
## they were sent for.
func can_stray(cast: Cast) -> bool:
	return cast.data["damage"] > 0 and not cast.data.get("melee", false) and not cast.data.get("guided", false)


## Where a shot that has missed, and is going towards `to`, is seen to end.
func wide(cast: Cast, to: Vector3) -> Vector3:
	return cast.battle.aim.first_met(cast.unit.eye(), to)


## The first villager in the way of a shot that has missed, and is going towards
## `to`, or nobody.
func _astray(cast: Cast, to: Vector3) -> Unit:
	if not can_stray(cast):
		return null
	var from := cast.unit.eye()
	var end := cast.battle.aim.first_met(from, to + from.direction_to(to) * Rules.STRAY_BEYOND)
	var first: Unit = null
	for unit in cast.battle.living(Unit.Team.COMMONS):
		if _clearance(from, end, unit) < Rules.STRAY and (first == null or from.distance_to(unit.global_position) < from.distance_to(first.global_position)):
			first = unit
	return first


## How near a line passes to somebody.
static func _clearance(from: Vector3, to: Vector3, unit: Unit) -> float:
	var feet := unit.global_position
	var nearest := Geometry3D.get_closest_points_between_segments(from, to, feet + Vector3.UP * 0.2, feet + Vector3.UP * 1.65 * unit.stature)
	return nearest[0].distance_to(nearest[1])


## A miss goes wider the further it goes.
func bystanders(cast: Cast) -> Array[Unit]:
	if cast.target == null or not can_stray(cast):
		return []
	var from := cast.unit.eye()
	var to := cast.battle.aim.mark(from, cast.target)
	var far := from.distance_to(to)
	var end := to + from.direction_to(to) * (Rules.STRAY_BEYOND + 1.0)
	return villagers_among(cast.battle.living(Unit.Team.COMMONS).filter(func(unit: Unit) -> bool:
		return _clearance(from, end, unit) < Rules.STRAY + Rules.WILD_MISS * from.distance_to(unit.global_position) / far and cast.battle.aim.exposure_of(from, unit) > 0.0))


## Shows whatever flies through the air.
func loose(cast: Cast, to: Vector3, hit: bool) -> void:
	var fx := cast.battle.fx
	var palm := cast.unit.palm(to)
	var bolt: String = cast.data["bolt"]
	if cast.unit.has_gun():
		bolt = Bolts.KINDS[bolt].get("with_a_gun", bolt)
	await fx.bolts.loose(bolt, palm, to, cast.unit.global_position, hit, fx.lift(cast.unit.eye(), to, palm))


## What a hit does.
func landed(cast: Cast) -> void:
	var damage := cast.target.harm_from(cast.data)
	cast.battle.hud.say(_attempt(cast) + "hit for %d" % damage)
	cast.battle.harm.strike(cast.unit, cast.target, damage)
	cast.battle.harm.show_wound(cast.target, chest(cast.target))
	if "throws" in cast.data and cast.target.alive and not cast.target.heavy:
		await cast.battle.harm.push(cast.target, cast.unit.global_position, cast.data["throws"], cast.data.get("dash", 0.0))


func describe(cast: Cast) -> String:
	var through := cast.target.harm_from(cast.data)
	return "%s: %d%% to hit, %d damage%s" % [cast.target.title, chance(cast), through, " through armour" if through < cast.data["damage"] else ""] + guide(cast)


static func chest(target: Unit) -> Vector3:
	return target.global_position + Vector3.UP * 1.1


func _attempt(cast: Cast) -> String:
	return "%s attacks %s%s: " % [cast.unit.title, cast.target.title, " with %s" % cast.data["name"].to_lower() if cast.data["kind"] in ["attack", "fire", "lash"] and "bolt" in cast.data and not cast.data.get("thrown", false) else ""]
