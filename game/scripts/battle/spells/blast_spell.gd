class_name BlastSpell
extends GroundSpell
## Explodes where it lands, which hurts everyone near, breaks what stands there and
## blows away any fog that it bursts in.


## The first thing that it meets on the way.
func landing(cast: Cast) -> Vector3:
	return cast.battle.aim.impact_point(cast.unit.eye(), cast.point)


func happen(cast: Cast) -> void:
	var battle := cast.battle
	var data := cast.data
	var astray: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, battle.rng.randf() * TAU) * battle.rng.randf() * data.get("scatter", 0.0)
	var at := battle.aim.impact_point(cast.unit.eye(), cast.point + astray)
	await battle.fx.projectile(cast.unit.eye(), at, Color(1.0, 0.45, 0.1), 0.45, 18.0)
	battle.fx.explosion(at, data["radius"])
	battle.fires.scorch(at, data["radius"])
	battle.map.startle(at, data["radius"] * 4.0)
	battle.watch.noise(at, Senses.BLAST_NOISE, at)
	battle.morale.blast(at, data["radius"], cast.unit.team)
	var caught := victims(battle, at, data)
	for unit in caught:
		battle.harm.strike(cast.unit, unit, caught[unit])
	# Noted first, because steam from a swamp that it dries should stay.
	var fog := battle.lingering.scattered_by(at)
	battle.lingering.heat(PackedVector3Array([at]), data["radius"] * 0.5, false)
	var destroyed := battle.map.blast(at, data["radius"], data["structure_damage"])
	await battle.harm.bring_down(destroyed, at, data["radius"])
	battle.fires.ignite(PackedVector3Array([at]), data["radius"], cast.unit.team)
	# Only now, because what the fog has soaked doesn't catch.
	for bank: FogBank in fog:
		battle.lingering.remove(bank)
	if not fog.is_empty():
		battle.hud.say("The blast scatters the fog")
	await battle.get_tree().create_timer(0.5).timeout


func describe(cast: Cast) -> String:
	var lines := PackedStringArray()
	var caught := victims(cast.battle, landing(cast), cast.data)
	var crushed := cast.battle.harm.beneath(falling(cast))
	for each: Dictionary[Unit, int] in [caught, crushed]:
		for unit in each:
			if unit.spotted and unit.team != Unit.Team.COMMONS:
				lines.append(toll(unit, each[unit], " from what falls" if each == crushed else ""))
	if cast.data.get("scatter", 0.0) > 0.3:
		lines.append("May land up to %.1f m away" % cast.data["scatter"])
	var on_gun := cast.battle.siege.guns.harm_to(landing(cast), cast.data["radius"], cast.data["structure_damage"])
	if on_gun:
		lines.append(on_gun)
	if lines.is_empty():
		lines.append("Hits no enemy")
	if not cast.battle.lingering.scattered_by(landing(cast)).is_empty():
		lines.append("Clears the fog")
	return "\n".join(lines + on_fire(cast.battle, kindling(cast)))


## Whatever it breaks can't burn.
func kindling(cast: Cast) -> PackedInt32Array:
	var broken := falling(cast).map(func(piece: Piece) -> int: return piece.index)
	return PackedInt32Array(Array(cast.battle.fires.would_catch(PackedVector3Array([landing(cast)]), cast.data["radius"])).filter(func(index: int) -> bool: return index not in broken))


func meant_for(cast: Cast) -> Array[Unit]:
	return victims(cast.battle, landing(cast), cast.data).keys()


## Allows for its landing a little to one side.
func bystanders(cast: Cast) -> Array[Unit]:
	var wider := cast.data.duplicate()
	wider["radius"] += cast.data.get("scatter", 0.0)
	return villagers_among(victims(cast.battle, landing(cast), wider).keys() + cast.battle.harm.beneath(falling(cast)).keys())


func falling(cast: Cast) -> Array[Piece]:
	return cast.battle.map.would_fall(landing(cast), cast.data["radius"], cast.data["structure_damage"])


func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	for wizard in wizards:
		var aimed := cast.at(wizard.global_position)
		var caught := victims(cast.battle, landing(aimed), cast.data)
		var harm := 0.0
		for unit in caught:
			harm += gain_from(cast, unit, minf(caught[unit], unit.hp))
		found.append(aimed.valued(harm))
	return found


## Everyone an explosion would hurt, friend or foe, and by how much.
static func victims(battle: Battle, at: Vector3, data: Dictionary) -> Dictionary[Unit, int]:
	var caught: Dictionary[Unit, int] = {}
	for unit in battle.units:
		if unit.alive:
			var distance := at.distance_to(unit.global_position + Vector3.UP * 0.9)
			if distance < data["radius"] + 0.5:
				var damage := Abilities.blast_damage(data["damage"], maxf(0.0, distance - 0.5), data["radius"], battle.aim.exposure_of(at, unit, true))
				if damage > 0:
					caught[unit] = damage
	return caught
