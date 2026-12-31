class_name RaisedSpirit
extends LastingSpell
## A spirit that a wizard has raised, and fights beside them. It lasts for as long as
## the wizard can feed it, or until one of the two falls. Raising it is a pact, so it
## can't be sent away.

## Seconds that it takes to gather, and to blow away.
const TAKES_SHAPE := 0.9
## Animals run from it from this many metres away.
const DREADED := 12.0

var unit := Unit.new()
## The energy that it costs in each of the wizard's turns.
var upkeep := 0.0
var _at: Vector3
var _colour: Color


func _init(in_battle: Battle, summoner: Unit, which: String, at: Vector3, data: Dictionary) -> void:
	super(in_battle)
	view = unit
	upkeep = data["upkeep"]
	_at = at
	_colour = Beings.SPIRITS[which]["colour"]
	unit.setup(which, summoner.team)
	unit.bound_to = summoner
	unit.place = summoner.place
	unit.max_energy = 0.0
	unit.energy = 0.0
	unit.energy_per_turn = 0.0
	unit.embody()
	unit.gone.connect(end)
	summoner.gone.connect(end)


func arrive() -> void:
	battle.units.append(unit)
	unit.global_position = _at
	unit.face(_at + unit.bound_to.facing())
	unit.spotted = unit.bound_to.spotted
	(unit.figure as Figure).gather(TAKES_SHAPE)
	_scatter()
	be_seen()


## Has animals run from it, and people remember that they saw it.
func be_seen() -> void:
	battle.map.startle(unit.global_position, DREADED)
	battle.commons.behold(unit)


func _scatter() -> void:
	for height: float in [0.4, 1.0, 1.6]:
		battle.fx.bolts.dark_cloud(unit.global_position + Vector3.UP * height, _colour)


## What keeps it here, for the player.
func terms() -> String:
	var who := unit.bound_to
	if who.team == Unit.Team.FOE:
		return "Raised by %s, and gone if they fall" % who.title
	var words := "Raised by %s, and costs them %s energy a turn" % [who.title, String.num(upkeep, 1).trim_suffix(".0")]
	return words if who.energy_next(battle.lingering.chokes(who, who.global_position)) >= upkeep else words + "\nGONE NEXT TURN, as they won't have that much"


func end() -> void:
	if self in battle.lingering.of(RaisedSpirit):
		battle.lingering.remove(self)


## It stays in the scene, out of sight, since others may still be thinking of it.
func vanish() -> void:
	_scatter()
	unit.leave()
	unit.hide_name()
	unit.visible = true
	var tween := battle.create_tween()
	tween.tween_interval((unit.figure as Figure).scatter(TAKES_SHAPE))
	tween.tween_callback(func() -> void:
		unit.visible = false
		unit.process_mode = Node.PROCESS_MODE_DISABLED)
	# A new list, because somebody may be going through the old one.
	battle.units = battle.units.filter(func(other: Unit) -> bool: return other != unit)
	if battle.selected == unit:
		battle.selected = unit.bound_to if unit.bound_to.alive else null


func _take_its_due() -> void:
	var who := unit.bound_to
	if who.energy < upkeep:
		battle.hud.say("%s has no strength left for %s, and it is gone" % [who.title, unit.title])
		end()
	else:
		who.energy -= upkeep


## The one that is this spirit, or that somebody has raised, or null.
static func of(in_battle: Battle, who: Unit) -> RaisedSpirit:
	for spirit: RaisedSpirit in in_battle.lingering.of(RaisedSpirit):
		if who in [spirit.unit, spirit.unit.bound_to]:
			return spirit
	return null


## Begins somebody's turn. Smoke chokes them, and whoever has raised a spirit pays
## for it.
static func start_turn(in_battle: Battle, who: Unit) -> void:
	var choking := in_battle.lingering.chokes(who, who.global_position)
	if choking and who.spotted:
		in_battle.hud.say("%s chokes on the smoke" % who.title)
	who.start_turn(choking)
	var spirit := of(in_battle, who)
	if spirit and who == spirit.unit.bound_to:
		spirit._take_its_due()


## As much of a path as somebody can walk without blowing apart.
static func safe_part(in_battle: Battle, who: Unit, path: PackedVector3Array) -> PackedVector3Array:
	if who.bound_to and _needs_sky(who):
		for i in path.size():
			if not _is_open(in_battle, path[i]):
				return path.slice(0, i if i > 1 else 0)
	return path


static func _needs_sky(who: Unit) -> bool:
	return Beings.SPIRITS[who.class_id].get("needs_sky", false)


static func _is_open(in_battle: Battle, at: Vector3) -> bool:
	return in_battle.nav.is_under_the_sky(in_battle.nav.nearest_node(at))


## Called wherever somebody has got to on foot. The wind can't be shut in.
static func look_up(in_battle: Battle, who: Unit) -> void:
	var spirit := of(in_battle, who) if who.bound_to else null
	if spirit == null:
		return
	spirit.be_seen()
	if _needs_sky(who) and not _is_open(in_battle, who.global_position):
		in_battle.hud.say("%s blows apart under a roof" % who.title)
		spirit.end()
