class_name DrainSpell
extends StrikeSpell
## Takes someone's life, and gives some of it to the caster.


func colour(_data: Dictionary) -> Color:
	return Color(0.65, 0.3, 0.9)


func gain(data: Dictionary, unit: Unit) -> float:
	return minf(data.get("life", 0), unit.max_hp - unit.hp) * 0.7


func landed(cast: Cast) -> void:
	super(cast)
	var unit := cast.unit
	unit.energy = minf(unit.max_energy, unit.energy + cast.data["gain"])
	var life: int = mini(cast.data.get("life", 0), unit.max_hp - unit.hp)
	if life > 0:
		cast.battle.fx.floating_text(unit.eye(), "+%d" % life, Color("9ff0c0"))
		unit.change_hp(life)


func describe(cast: Cast) -> String:
	var unit := cast.unit
	return super(cast) + "\nGives you %d health and %d energy" % [mini(cast.data.get("life", 0), unit.max_hp - unit.hp), roundi(minf(cast.data["gain"], unit.max_energy - unit.energy))]
