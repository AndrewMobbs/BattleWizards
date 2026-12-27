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
	return Rules.through_armour(data, data["damage"], target.armour)


## The most that it could take from anyone.
func most_harm(data: Dictionary) -> float:
	return data["damage"]


## What an enemy would get out of it besides.
func gain(_data: Dictionary, _unit: Unit) -> float:
	return 0.0


## The colour of whatever flies through the air.
func colour(data: Dictionary) -> Color:
	return data.get("shot", Color(1.0, 0.5, 0.2))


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
	var likely := Rules.hit_chance(cast.data, distance, battle.aim.clear_shot(unit, cast.data, target), target.parry) * aim_factor * battle.aim.steadiness(unit)
	# Struck through a wall, nobody can tell where it came from.
	var unseen := battle.aim.is_guided(unit, cast.data, target) and battle.aim.exposure_of(unit.eye(), target) <= 0.0
	if target.team == Unit.Team.FOE:
		battle.watch.alarm(target, target.global_position if unseen else unit.global_position)
	var hit := battle.rng.randf() < likely
	if not cast.data.get("melee", false):
		var to := battle.aim.mark(unit.eye(), target)
		if not hit:
			to += Vector3(battle.rng.randf_range(-1, 1), battle.rng.randf_range(0.4, 1.0), battle.rng.randf_range(-1, 1))
			if not unseen:
				to = battle.aim.first_met(unit.eye(), to)
		if unseen:
			battle.fx.burst(unit.eye(), colour(cast.data), 16, 2.0, 0.15, 0.6)
			await battle.get_tree().create_timer(0.4).timeout
			battle.fx.burst(to, colour(cast.data), 16, 2.0, 0.15, 0.6)
		else:
			await loose(cast, to, hit)
	if hit:
		await landed(cast)
	else:
		battle.hud.say(_attempt(cast) + "missed")
		battle.fx.floating_text(target.eye(), "Miss", Color("dddddd"))


## Shows whatever flies through the air.
func loose(cast: Cast, to: Vector3, hit: bool) -> void:
	var fx := cast.battle.fx
	if "bolt" in cast.data:
		var palm := cast.unit.palm(to)
		await fx.bolts.loose("bullet" if cast.unit.has_gun() and cast.data["bolt"] == "arrow" else cast.data["bolt"], palm, to, cast.unit.global_position, hit, fx.lift(cast.unit.eye(), to, palm))
	else:
		await fx.projectile(cast.unit.eye(), to, colour(cast.data), 0.16, 26.0, 1.5)


## What a hit does.
func landed(cast: Cast) -> void:
	var damage := Rules.through_armour(cast.data, cast.data["damage"], cast.target.armour)
	cast.battle.hud.say(_attempt(cast) + "hit for %d" % damage)
	cast.battle.harm.strike(cast.unit, cast.target, damage)
	cast.battle.fx.burst(chest(cast.target), Color(0.7, 0.12, 0.08), 12, 2.5, 0.12, 0.5)


func describe(cast: Cast) -> String:
	var through := Rules.through_armour(cast.data, cast.data["damage"], cast.target.armour)
	return "%s: %d%% to hit, %d damage%s" % [cast.target.title, chance(cast), through, " through armour" if through < cast.data["damage"] else ""] + guide(cast)


static func chest(target: Unit) -> Vector3:
	return target.global_position + Vector3.UP * 1.1


func _attempt(cast: Cast) -> String:
	return "%s attacks %s%s: " % [cast.unit.title, cast.target.title, " with %s" % cast.data["name"].to_lower() if "bolt" in cast.data and not cast.data.get("thrown", false) else ""]
