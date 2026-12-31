class_name Watch
extends RefCounted
## Who has seen whom. Wizards share what they see, and so do bandits. Bandits
## start unaware, and only join the fight once they notice something.

## Metres that someone out of sight can shift without being lost.
const STIRRED := 0.3

var battle: Battle
## Bandits in sight of any wizard, and the turn when each was last seen.
var spotted := {}
## Where a bandit was when the squad lost sight of it.
var last_seen := {}
## Wizards in sight of an alert bandit.
var exposed := {}
## Where the bandits last saw each wizard.
var known := {}

var _markers := {}


func _init(for_battle: Battle) -> void:
	battle = for_battle


func sees(watcher: Unit, target: Unit) -> bool:
	if not battle.setup.hiding:
		return true
	return sees_point(watcher, target.global_position, target.stature, target.girth)


## Whether the squad knows where a bandit is, with their own eyes or a bird's.
func _found(foe: Unit, wizards: Array[Unit]) -> bool:
	return battle.lingering.scried(foe.global_position) or wizards.any(func(wizard: Unit) -> bool: return sees(wizard, foe))


func sees_point(watcher: Unit, feet: Vector3, tall := 1.0, wide := Unit.RADIUS) -> bool:
	# Sentries on a wall look out for just this, and miss nothing that comes along the way.
	var keen := watcher.alert or watcher.on_wall and watcher.watching != Vector3.INF
	return _could_see(watcher, feet, Senses.SIGHT if keen else Senses.UNAWARE_SIGHT) and battle.aim.shows(watcher.eye(), feet, false, tall, wide)


## Whether somebody sees a light there that is this tall. Fog doesn't hide one.
func sees_light(watcher: Unit, feet: Vector3, tall: float) -> bool:
	return _could_see(watcher, feet, Senses.SIGHT if watcher.alert else Senses.UNAWARE_SIGHT) and battle.aim.shows(watcher.eye(), feet, true, tall)


## Whether a place is near enough, and in front of someone who isn't on guard.
func _could_see(watcher: Unit, feet: Vector3, reach: float) -> bool:
	var gap := feet - watcher.global_position
	if gap.length() > reach:
		return false
	if not watcher.alert and gap.length() > Senses.ALWAYS_NOTICED:
		gap.y = 0.0
		if watcher.facing().angle_to(gap) > Senses.UNAWARE_ARC:
			return false
	return true


## Works out everything afresh, without waking anyone who is unaware.
func look() -> void:
	exposed.clear()
	var wizards := battle.living(Unit.Team.WIZARDS)
	for foe in battle.living(Unit.Team.FOE):
		_set_spotted(foe, _found(foe, wizards))
		if foe.alert:
			for wizard in wizards:
				if wizard not in exposed and not wizard.unheeded and (sees(foe, wizard) or battle.lingering.scried(wizard.global_position, Unit.Team.FOE)):
					_expose(wizard)
	battle.commons.look()
	_forget_the_dead()
	for foe: Unit in last_seen.keys():
		if foe.remembered:
			continue
		var place: Vector3 = last_seen[foe]
		if battle.lingering.scried(place) or wizards.any(func(wizard: Unit) -> bool: return sees_point(wizard, place)):
			last_seen.erase(foe)
	_mark()


## Called as someone moves. Returns the bandits that have just come into view.
func notice(mover: Unit) -> Array[Unit]:
	var fresh: Array[Unit] = []
	var wizards := battle.living(Unit.Team.WIZARDS)
	if mover.team == Unit.Team.WIZARDS:
		for foe in battle.living(Unit.Team.FOE):
			if foe not in spotted and sees(mover, foe):
				# Nobody has to stop for someone the player still has on the screen.
				if not foe.remembered:
					fresh.append(foe)
				_set_spotted(foe, true)
			elif battle.player_turn and foe in spotted and not _found(foe, wizards):
				_set_spotted(foe, false)
			if not mover.unheeded and sees(foe, mover):
				alarm(foe, mover.global_position, true)
				_expose(mover)
		if not mover.unheeded and battle.lingering.scried(mover.global_position, Unit.Team.FOE):
			_expose(mover)
		battle.commons.look(mover)
	else:
		var was_spotted := mover in spotted
		_set_spotted(mover, _found(mover, wizards))
		if mover in spotted and not was_spotted:
			fresh.append(mover)
		for wizard in wizards:
			if wizard not in exposed and not wizard.unheeded and sees(mover, wizard):
				alarm(mover, wizard.global_position, true)
				_expose(wizard)
		_forget_empty_places(mover)
	_mark()
	return fresh


## Rouses a bandit and tells it where to look. One that sees a wizard shouts.
func alarm(foe: Unit, place: Vector3, shout := false) -> void:
	foe.suspicion = place
	if foe.alert:
		return
	foe.alert = true
	foe.refresh_label()
	if battle.player_turn:
		# Taken by surprise: no reactions until its own turn comes round.
		foe.mp = 0.0
	if foe in spotted:
		battle.fx.floating_text(foe.eye(), "!", Color("ffd34d"))
	if foe.is_creature:
		# One howl wakes the whole lair, so they can't be killed one by one asleep.
		noise(foe.global_position, Bands.PACK_CRY, place)
	elif shout:
		noise(foe.global_position, Nerve.CHIEF_REACH if foe.is_chief else Senses.SHOUT, place)


## Someone who has been hurt cries out, and everyone who sees it knows that there
## is a fight.
func cry_out(foe: Unit) -> void:
	witness(foe)
	if not foe.is_creature:
		noise(foe.global_position, Senses.SHOUT, _trouble(foe))


## Whoever has one of their own struck down or hurt in front of them doesn't go
## on standing there. They needn't have been looking just that way.
func witness(victim: Unit) -> void:
	if not battle.setup.hiding:
		return
	for foe in battle.living(Unit.Team.FOE):
		if foe.alert or foe == victim:
			continue
		var gap := victim.global_position - foe.global_position
		if gap.length() > Senses.UNAWARE_SIGHT or gap.length() > Senses.WITNESS and foe.facing().angle_to(Vector3(gap.x, 0, gap.z)) > PI / 2.0:
			continue
		if battle.aim.exposure_of(foe.eye(), victim) > 0.0:
			alarm(foe, _trouble(victim))


## Where they think that harm came from: whoever it was, if anyone saw them.
func _trouble(victim: Unit) -> Vector3:
	return victim.suspicion if victim.suspicion != Vector3.INF else victim.global_position


## Fog doesn't come from nowhere. Whoever sees a sudden bank of it calls out,
## and looks to it unless they know of someone elsewhere.
func beware_of_fog() -> void:
	if not battle.setup.hiding:
		return
	for fog: FogBank in battle.lingering.of(FogBank):
		if fog.suspect:
			for foe in battle.living(Unit.Team.FOE):
				if _sees_bank(foe, fog):
					alarm(foe, fog.at, true)


func _sees_bank(watcher: Unit, fog: FogBank) -> bool:
	var across := (fog.at - watcher.global_position).cross(Vector3.UP).normalized() * fog.radius * 0.8
	for place: Vector3 in [fog.at, fog.at + across, fog.at - across]:
		if _could_see(watcher, place, Senses.SIGHT) and battle.aim.exposure(watcher.eye(), place, true, Elements.FOG_HEIGHT / 2.0) > 0.0:
			return true
	return false


## Everyone close enough to hear goes to look at `place`.
func noise(at: Vector3, reach: float, place: Vector3) -> void:
	battle.commons.hear(at, reach)
	for foe in battle.living(Unit.Team.FOE):
		if not foe.alert and foe.global_position.distance_to(at) < reach:
			alarm(foe, place)


## Wizards that the bandits can aim at now.
func targets() -> Array[Unit]:
	return battle.heeded().filter(func(wizard: Unit) -> bool: return not battle.setup.hiding or wizard in exposed)


## Places worth searching.
func leads(foe: Unit) -> Array[Vector3]:
	var places: Array[Vector3] = []
	for wizard: Unit in known:
		if wizard.alive:
			places.append(known[wizard])
	if not battle.setup.hiding:
		for wizard in battle.heeded():
			places.append(wizard.global_position)
	if places.is_empty() and foe.suspicion != Vector3.INF:
		places.append(foe.suspicion)
	if places.is_empty() and battle.warband.objective != Vector3.INF and not foe.is_creature:
		places.append(battle.warband.objective)
	return places


## The best attack a watcher could make on someone moving past, or "".
func reaction(watcher: Unit, mover: Unit) -> String:
	var best := ""
	var best_value := 0.0
	if watcher.lured and watcher.global_position.distance_to(mover.global_position) > FoeAi.ARMS_REACH:
		return best
	if mover.unheeded or not watcher.alert or watcher.nerve.broken or watcher.nerve.is_shaken() or watcher.mobbed or not sees(watcher, mover):
		return best
	for id: String in watcher.abilities:
		if not Abilities.is_kind(watcher.ability(id), "quick") or watcher.why_not(id):
			continue
		var chance := battle.aim.chance(watcher, id, mover) * (1.0 if watcher.has_boon("steady_hand") else Rules.REACTION_AIM)
		var damage := mover.harm_from(Abilities.faded(watcher.ability(id), watcher.global_position.distance_to(mover.global_position)))
		if chance >= Rules.REACTION_MIN_CHANCE and chance * damage > best_value:
			best = id
			best_value = chance * damage
	return best


## Whether an enemy stands close enough to strike a unit at this spot.
func holds(watcher: Unit, mover: Unit, at: Vector3) -> bool:
	return watcher.alert and not mover.unheeded and not watcher.nerve.broken and not watcher.mobbed and watcher.dragging == null and watcher.melee() != "" \
			and watcher.global_position.distance_to(at) <= watcher.ability(watcher.melee())["range"] \
			and mover.harm_from(watcher.ability(watcher.melee())) > 0 and battle.aim.exposure_of(watcher.eye(), mover) > 0.0


func _set_spotted(foe: Unit, now: bool) -> void:
	if now:
		spotted[foe] = battle.turn
		last_seen.erase(foe)
	elif foe in spotted:
		# Seen this turn, they stay on the screen until it ends, or until they go
		# somewhere else. That is so in the player's turn only, as nobody else
		# stands still in the enemy's.
		foe.remembered = battle.player_turn and spotted[foe] == battle.turn
		spotted.erase(foe)
		last_seen[foe] = foe.global_position
	elif foe.remembered and foe.global_position.distance_to(last_seen[foe]) > STIRRED:
		foe.remembered = false
	foe.spotted = now


## Whoever attacks gives themselves away, even from where nobody could see them.
func give_away(foe: Unit) -> void:
	_set_spotted(foe, true)
	_mark()


## Whether a question mark stands where somebody was.
func is_marked(foe: Unit) -> bool:
	return foe in _markers


## The enemy is about to move, so nobody out of sight is known to be where they
## were any more.
func forget_glimpses() -> void:
	for unit in battle.units:
		unit.remembered = false
	_mark()


func _expose(wizard: Unit) -> void:
	exposed[wizard] = true
	known[wizard] = wizard.global_position


func _forget_the_dead() -> void:
	for memory: Dictionary in [spotted, last_seen, exposed, known]:
		for unit: Unit in memory.keys():
			if not unit.alive:
				memory.erase(unit)


func _forget_empty_places(foe: Unit) -> void:
	for wizard: Unit in known.keys():
		if wizard not in exposed and sees_point(foe, known[wizard]):
			known.erase(wizard)
	if foe.suspicion != Vector3.INF and foe.global_position.distance_to(foe.suspicion) < 2.0:
		foe.suspicion = Vector3.INF


## A question mark stands where each lost bandit was last seen, unless they are
## still shown there themselves.
func _mark() -> void:
	var wizards := battle.living(Unit.Team.WIZARDS)
	for foe in battle.units:
		if foe.team == Unit.Team.FOE:
			foe.scried = foe.alive and battle.lingering.scried(foe.global_position)
			foe.ghostly = foe.scried and not wizards.any(func(wizard: Unit) -> bool: return sees(wizard, foe))
	for foe: Unit in _markers.keys():
		if foe not in last_seen or not foe.alive or foe.remembered:
			_markers[foe].queue_free()
			_markers.erase(foe)
	for foe: Unit in last_seen:
		if foe.remembered:
			continue
		if foe not in _markers:
			var marker := Label3D.new()
			marker.text = "?"
			marker.modulate = Color("ffb3a1")
			marker.font_size = 90
			marker.outline_size = 20
			marker.pixel_size = 0.008
			marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			battle.add_child(marker)
			_markers[foe] = marker
		_markers[foe].global_position = last_seen[foe] + Vector3.UP * 1.3
