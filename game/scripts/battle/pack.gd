class_name Pack
extends RefCounted
## How creatures hunt together. They know by scent, or by whatever the dead have
## instead, where people are. They creep up out of sight until enough of them
## are near, and then all go for the same wizard at once.

## What makes a victim, for each creature that could reach them: each friend who is
## near them counts against it, and being hurt counts for it.
const GUARDED := 0.5
const HURT := 2.0

var battle: Battle
## Whoever they mean to pull down, or null.
var prey: Unit
## Whether they are all still creeping up, and for how many turns they have.
var stalking := false
var _crept := 0
## Whether they have run out of patience, and come on whoever can see them.
var rushing := false


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Everyone in it who has noticed that there is something to hunt.
func hunters() -> Array[Unit]:
	return battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe.is_creature and foe.alert and not foe.nerve.broken)


## The wizards they could go for: those they can see, and those near enough to
## smell. Fog hides people from both.
func quarry() -> Array[Unit]:
	var pack := hunters()
	return battle.living(Unit.Team.WIZARDS).filter(func(wizard: Unit) -> bool:
		return wizard in battle.watch.exposed or (not wizard.unheeded and not battle.lingering.in_fog(wizard.global_position)
				and pack.any(func(foe: Unit) -> bool: return foe.global_position.distance_to(wizard.global_position) < Bands.SCENT)))


## Decides at the start of each of their turns whom to go for, and whether to
## wait for the others first.
func confer() -> void:
	prey = null
	stalking = false
	rushing = false
	var pack := hunters()
	var wizards := quarry()
	if not battle.setup.tactics or pack.is_empty() or wizards.is_empty():
		return
	var best := -INF
	for wizard in wizards:
		var score := _promise(wizard, pack, wizards)
		if score > best:
			best = score
			prey = wizard
	if are_near(pack, wizards) or _is_among_them(pack, wizards):
		_crept = 0
	elif _crept >= Bands.PACK_PATIENCE:
		rushing = true
	else:
		stalking = true
		_crept += 1


## How good a victim somebody is: close to many of the pack, far from their
## friends, and hurt already.
func _promise(wizard: Unit, pack: Array[Unit], wizards: Array[Unit]) -> float:
	var score := 0.0
	for foe in pack:
		if can_reach(foe, wizard):
			score += 1.0
	for other in wizards:
		if other != wizard and other.global_position.distance_to(wizard.global_position) < Bands.PACK_ALONE:
			score -= GUARDED
	return score + HURT * (1.0 - float(wizard.hp) / wizard.max_hp)


## Whether somebody could be struck this turn, or in the next by those who are
## slow. It goes by the straight line, and allows a little for the way round.
static func can_reach(foe: Unit, wizard: Unit) -> bool:
	return foe.global_position.distance_to(wizard.global_position) < spring(foe)


## How near a creature has to be to strike somebody this turn.
static func spring(foe: Unit) -> float:
	var blow := foe.ability(foe.usual_attack())
	return (foe.max_mp * (2 if is_slow(foe) else foe.turns) - blow["mp"]) * Bands.PACK_DETOUR + blow["range"]


## Those who can't outrun a wizard have to cross open ground to get to one.
static func is_slow(foe: Unit) -> bool:
	return foe.max_mp * foe.turns < Rules.MOVE_POINTS


## Whether enough of a pack are close enough to go for these wizards together.
func are_near(pack: Array[Unit], wizards: Array[Unit]) -> bool:
	var near := pack.filter(func(foe: Unit) -> bool: return wizards.any(func(wizard: Unit) -> bool: return can_reach(foe, wizard)))
	return near.size() >= pack.size() * Bands.PACK_ENOUGH


## Whether anyone is so close that there is nothing to gain by waiting.
func _is_among_them(pack: Array[Unit], wizards: Array[Unit]) -> bool:
	return pack.any(func(foe: Unit) -> bool: return wizards.any(func(wizard: Unit) -> bool: return wizard.global_position.distance_to(foe.global_position) < Bands.CHIEF_CORNERED))
