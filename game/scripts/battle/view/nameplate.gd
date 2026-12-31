class_name Nameplate
extends Label3D
## The name and health that hang over somebody in a battle, and whatever is wrong
## with them. Villagers have none.

## How much of the name shows for someone out of sight.
const DIM := 0.55

var _unit: Unit


func _init(unit: Unit) -> void:
	_unit = unit
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	position.y = 2.3 if unit.team == Unit.Team.WIZARDS else 2.0 * maxf(1.0, unit.stature) + 0.15 * float(unit.is_creature)
	font = Fonts.roman
	font_size = 46
	outline_size = 14
	fixed_size = true
	pixel_size = 0.0004
	refresh()


## Hangs low over those who are lying there.
func lower() -> void:
	position.y = 1.0


## Dims it while they are out of sight, or stops.
func fade(on: bool) -> void:
	transparency = 1.0 - DIM if on else 0.0


func refresh() -> void:
	if _unit.team == Unit.Team.COMMONS:
		return
	if _unit.is_down():
		text = "%s\n%s" % [_unit.title, "asleep" if _unit.asleep else "dying, %s left" % Words.count(_unit.dying, "turn")]
		modulate = Color("b7c4ff") if _unit.asleep else Color("ff6a50")
		return
	if _unit.class_id in Beings.FYLGJUR:
		# It has no health to speak of.
		text = _unit.title
		modulate = Color("bfe3ff")
		return
	var lines := PackedStringArray(["%s %d/%d" % [_unit.title, _unit.hp, _unit.max_hp] if _unit.named else "%d/%d" % [_unit.hp, _unit.max_hp]])
	if not _unit.alert:
		lines.append("unaware")
	elif _unit.leaving:
		lines.append("leaving")
	elif _unit.nerve.broken:
		lines.append("fleeing" if _unit.team == Unit.Team.FOE else "panicking")
	elif _unit.nerve.is_shaken():
		lines.append("shaken")
	if _unit.mobbed:
		lines.append("mobbed")
	if _unit.lured:
		lines.append("drawn")
	if _unit.flying > 0:
		lines.append("can fly")
	text = "\n".join(lines)
	modulate = Color("bfe3ff") if _unit.team == Unit.Team.WIZARDS else Color("ffb3a1")
