extends SceneTree
## Fights battles by itself, without a window, to see how hard they are:
##   godot --headless --fixed-fps 60 --path game --script res://scripts/tools/trials.gd -- --lair=varg --men=6
## The squad is played by Captain, and everyone starts as they would in the
## campaign. Add any of these after the `--`:
##   --lair=varg     the creature to fight, or `people` for a northern village,
##                   or `farm`, `town`, `castle` or `college` for one that is
##                   held against the squad
##   --village=yes   whether the creature has overrun a village, and isn't in its lair
##   --side=nobody   who holds it: `nobody`, `witchfinders`, `foe` or `outlaws`
##   --leader=yes    whether their leader is there, `yes` or `no`
##   --defend=yes    whether the squad holds the place, and they attack it
##   --sea=yes       whether it is by the sea, `yes` or `no`, if that isn't to be
##                   left to the kind of land. Storms can only be raised there
##   --river=no      `stream` for one that can be waded, or `ford` for a deep river
##                   with a ford or a footbridge. Only for a farm or a town
##   --men=6         how many people would have held the place. See Realm.garrison
##   --party=6       how many wizards there are, and --level=3 what they have reached
##   --talent=hardy  a talent that they all have, if they have risen far enough for it
##   --battles=8     how many to fight, each somewhere else, and --from=0 the first
## Every battle has its own luck, which is the same each time. The last line sums
## up: battles won, the share of the squad's health that was lost, how many
## wizards fell in each, and turns.

const LONGEST := 40
const LANDS := {"varg": "waste", "draugr": "waste", "lindworm": "waste", "troll": "mountain", "nuckelavee": "waste", "kelpie": "moor", "ceffyl_dwr": "coast", "aughisky": "coast", "cu_sidhe": "coast", "twrch_trwyth": "coast", "cu_sith": "moor", "redcap": "moor", "people": "waste"}

const SIDES := {"nobody": Faction.NOBODY, "witchfinders": Faction.WITCHFINDERS, "foe": Faction.FOE, "outlaws": Faction.OUTLAWS}
const KINDS := {"farm": Hundred.Kind.FARM, "town": Hundred.Kind.TOWN, "castle": Hundred.Kind.CASTLE, "college": Hundred.Kind.CASTLE}

var _asked := {"lair": "varg", "village": "no", "side": "nobody", "leader": "yes", "defend": "no", "sea": "", "river": "no", "men": "6", "party": "6", "level": "3", "talent": "", "battles": "8",
		"from": "0"}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() != 2 or parts[0] not in _asked:
			printerr("%s isn't something to ask for" % argument)
			quit(1)
			return
		_asked[parts[0]] = parts[1]
	Engine.time_scale = 20.0
	_run()


func _run() -> void:
	var count := int(_asked["battles"])
	var sum := {"won": 0.0, "lost": 0.0, "fell": 0.0, "turns": 0.0}
	for i in count:
		var result := await _fight(int(_asked["from"]) + i)
		print(result)
		for what: String in sum:
			sum[what] += float(result[what]) / count
	print("%s (%s, leader: %s), %s men, %s wizards of level %s, %d battles: won %d%%, lost %d%% of their health, %.1f fell, %.1f turns" % [_asked["lair"], _asked["side"], _asked["leader"], _asked["men"], _asked["party"], _asked["level"], count, roundi(sum["won"] * 100), roundi(sum["lost"] * 100), sum["fell"], sum["turns"]])
	quit()


## A place of the kind asked for.
func _somewhere(which: int) -> Mission:
	var lair: String = _asked["lair"]
	var mission := Mission.new()
	if lair in KINDS:
		mission.hundred = Hundred.create("Trial", KINDS[lair], 100 + which)
		if lair == "college":
			mission.hundred.style = "college"
	else:
		mission.hundred = Hundred.outland("Trial", LANDS[lair], 100 + which, "" if lair == "people" or _asked["village"] == "yes" else lair)
		mission.creature = "" if lair == "people" else lair
	if _asked["sea"]:
		mission.hundred.coastal = _asked["sea"] == "yes"
	if _asked["river"] != "no":
		# Between the squad and the enemy, so that somebody has to cross it.
		mission.hundred.lie = {"river": {"number": 0, "flow": Vector2.RIGHT, "side": Vector2.DOWN, "wide": 1.8 if _asked["river"] == "stream" else 3.5}}
	return mission


func _fight(which: int) -> Dictionary:
	var mission := _somewhere(which)
	mission.count = int(_asked["men"])
	mission.enemy = SIDES[_asked["side"]]
	mission.initiates = 0.5
	mission.defending = _asked["defend"] == "yes"
	if mission.defending:
		mission.hundred.holder = Faction.PLAYER
	for i in int(_asked["party"]):
		mission.party.append(_wizard(i))
	# With luck of its own, or every castle would be held in the same way.
	Battle.next = Setup.of(mission).rehearse(1000 + which)
	var battle: Battle = load("res://scenes/main.tscn").instantiate()
	root.add_child(battle)
	while battle.busy:
		await process_frame
	battle.rng.seed = 1000 + which
	if _asked["leader"] == "no":
		for foe in battle.living(Unit.Team.FOE):
			if foe.is_chief:
				foe.leave()
	var foes := battle.living(Unit.Team.FOE).size()
	var captain := Captain.new(battle)
	captain.stays = mission.defending
	while not battle.over and battle.turn < LONGEST:
		await captain.play_turn()
		await battle.end_turn()
	var whole := 0.0
	var lost := 0.0
	var fell := 0
	for unit in battle.units:
		if unit.team == Unit.Team.WIZARDS and not unit.is_conjured():
			whole += unit.max_hp
			lost += unit.max_hp - unit.lowest_hp
			fell += int(unit.lowest_hp == 0)
	var result := {"battle": which, "foes": foes, "fled": battle.units.filter(func(u: Unit) -> bool: return u.fled and u.team == Unit.Team.FOE).size(), "won": int(battle.won), "lost": snappedf(lost / whole, 0.01), "fell": fell, "turns": battle.turn}
	battle.queue_free()
	await process_frame
	return result


## One of the squad as the campaign would have made them by then, with their
## strongest attributes raised and the first of their spells learned.
func _wizard(index: int) -> Wizard:
	var who: Array = (Realm.FIRST_WIZARDS + [["druid", 2], ["sea_witch", 3]])[index]
	var wizard := Wizard.create(who[0], who[1])
	while wizard.level < int(_asked["level"]):
		wizard.learn(wizard.next_level() - wizard.experience)
	for what: String in ["craft", "vigour", "will", "speed", "skill", "might"]:
		while wizard.can_raise(what):
			wizard.raise(what)
	for id: String in wizard.unknown_spells().slice(0, wizard.room()):
		wizard.learn_spell(id)
	if _asked["talent"]:
		wizard.take_talent(_asked["talent"])
	return wizard
