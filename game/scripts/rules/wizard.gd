class_name Wizard
extends RefCounted
## One of the college's wizards, who lives on from battle to battle: who they
## are, what they have learned, and what they carry.

const NAMES := {
	"magus": ["Isolde", "Ruy", "Hob", "Leonor", "Anselm", "Miles"],
	"druid": ["Bran", "Wilkin", "Oonagh", "Cormac", "Maeve", "Hugh"],
	"sea_witch": ["Muirne", "Ronat", "Eyvind", "Gunnar", "Senara", "Old Nell"],
	"augur": ["Faolan", "Delia", "Sibyl", "Rafe", "Tamsin", "Phoebe"],
	"warlock": ["Doctor Vane", "Sidony", "Hester", "Crispin", "Mother Shade", "Perpetua"],
}

## Who each of them is when they come to the college. `look` is one of
## Figure.LOOKS, and a namesake shares it. Each druid has a `fylgja` of their own, one of
## Beings.FYLGJUR. Attributes are in the
## order of Growth.ATTRIBUTES, and everyone's add up to the same.
const PEOPLE := {
	"Isolde": {"look": "lady", "made": [3, 3, 5, 4, 9, 8], "gear": {"neck": "ember_pomander", "boots": "riding_boots"}, "story": "Used to being obeyed. Left a great house by night, and it burned the same evening."},
	"Ruy": {"look": "mercenary", "made": [6, 8, 5, 5, 4, 4], "gear": {"weapon": "longsword", "body": "buff_coat"}, "story": "A captain of mercenaries, until the company found out why the enemy's powder always caught."},
	"Hob": {"look": "burner", "made": [6, 4, 5, 7, 6, 4], "gear": {"weapon": "charcoal_rake"}, "story": "Sat up at night with a charcoal burner's heaps, to see that they never broke into flame. They never did, if he asked them."},
	"Leonor": {"look": "lady", "made": [4, 7, 6, 4, 6, 5], "gear": {"weapon": "rapier"}, "story": "Fought eleven duels over an insult nobody else remembers. Lost the last one on purpose."},
	"Anselm": {"look": "mercenary", "made": [7, 5, 3, 8, 5, 4], "gear": {"weapon": "longsword"}, "story": "Tended the bell furnace of an abbey, and heard something answer from the fire."},
	"Miles": {"look": "burner", "made": [4, 4, 8, 6, 4, 6], "gear": {"weapon": "charcoal_rake"}, "story": "Carried live coals from door to door, for anyone whose hearth had gone out. Has not had to fill the basket since the winter before last."},
	"Bran": {"look": "herdsman", "fylgja": "bear", "made": [8, 4, 4, 8, 4, 4], "gear": {"weapon": "shillelagh"}, "story": "Speaks to cattle more than to people. Once carried a bull calf off the hill in a blizzard."},
	"Wilkin": {"look": "forester", "fylgja": "stag", "made": [5, 6, 7, 6, 4, 4], "gear": {"weapon": "billhook"}, "story": "Cut hazel for a verderer until it began to take root again: first in the yard, then in the cart, then in the verderer's bed."},
	"Oonagh": {"look": "hillwoman", "fylgja": "fox", "made": [4, 4, 8, 5, 7, 4], "gear": {"weapon": "rowan_staff"}, "story": "Has never owned shoes, and has never been caught."},
	"Cormac": {"look": "herdsman", "fylgja": "wolf", "made": [6, 6, 6, 6, 4, 4], "gear": {"weapon": "shillelagh", "belt_1": "aqua_vitae"}, "story": "Drove stolen cattle over three counties, and can find every ford in the dark."},
	"Maeve": {"look": "hillwoman", "fylgja": "eagle", "made": [3, 3, 5, 6, 8, 7], "gear": {"weapon": "rowan_staff"}, "story": "Slept a night on a fairy hill for a bet, and woke up seven years later."},
	"Hugh": {"look": "forester", "fylgja": "boar", "made": [7, 8, 4, 5, 4, 4], "gear": {"weapon": "billhook"}, "story": "Was paid to hedge in a common, and keep the village out. By morning the hedge had grown round the landlord's house instead, with the landlord in it."},
	"Muirne": {"look": "fishwife", "made": [4, 3, 3, 5, 9, 8], "gear": {"weapon": "boathook", "belt_1": "healing_draught"}, "story": "Has buried three husbands at sea, and still talks to them when the tide is right."},
	"Ronat": {"look": "selkie", "made": [3, 5, 7, 5, 7, 5], "gear": {"weapon": "eel_spear"}, "story": "Came ashore to dance, and a man hid her sealskin so that she would stay. She found it. Nobody has found him."},
	"Eyvind": {"look": "fisherman", "made": [7, 4, 3, 7, 6, 5], "gear": {"weapon": "boathook", "belt_1": "aqua_vitae"}, "story": "Raised a fog to hide his boat from the tax collector. It followed him home, and he has been called a witch ever since."},
	"Gunnar": {"look": "fisherman", "made": [7, 5, 4, 8, 4, 4], "gear": {"weapon": "boathook"}, "story": "Rowed out for the drowned when nobody else would. Brought some back."},
	"Senara": {"look": "selkie", "made": [3, 4, 8, 4, 7, 6], "gear": {"weapon": "boathook", "boots": "riding_boots"}, "story": "Came ashore in a barrel as a child, wrapped in a sealskin. Has never explained the barrel."},
	"Old Nell": {"look": "fishwife", "made": [3, 6, 2, 5, 8, 8], "gear": {"weapon": "boathook", "ring": "silver_ring"}, "story": "Sold winds to sailors, tied up in a knotted cord. Kept the third knot for herself."},
	"Faolan": {"look": "falconer", "made": [4, 8, 8, 4, 4, 4], "gear": {"weapon": "rapier"}, "story": "Raised by a falconer, and by the falcons. Sees best from above."},
	"Delia": {"look": "huntress", "made": [4, 6, 9, 5, 4, 4], "gear": {"weapon": "stiletto"}, "story": "Played Diana in a masque for the Reeve of Averel. Walked out into the forest before it ended, and the hounds went too."},
	"Sibyl": {"look": "seeress", "made": [2, 3, 4, 4, 10, 9], "gear": {"weapon": "seeing_staff"}, "story": "Blind from birth, and has read every book in the abbey that took her in. The raven turned the pages."},
	"Rafe": {"look": "falconer", "made": [5, 7, 6, 5, 5, 4], "gear": {"weapon": "rapier", "belt_1": "cordial"}, "story": "Spied on two feuding Reeves, each for the other, until the rooks told them both."},
	"Tamsin": {"look": "seeress", "made": [4, 4, 6, 5, 7, 6], "gear": {"weapon": "seeing_staff"}, "story": "Foretold a hanging, and was asked how. Left town the day before it."},
	"Phoebe": {"look": "huntress", "made": [6, 3, 4, 9, 5, 5], "gear": {"weapon": "stiletto"}, "story": "Woke on the plinth of a ruined temple, with moss behind both ears. The village below is still looking for its statue."},
	"Doctor Vane": {"look": "scholar", "made": [3, 4, 3, 3, 10, 9], "gear": {"weapon": "poniard", "offhand": "chained_book"}, "story": "Studied at a school without windows, whose master keeps the last to leave. He was last, and left only his shadow behind."},
	"Sidony": {"look": "novice", "made": [3, 4, 7, 3, 9, 6], "gear": {"weapon": "penknife", "offhand": "unchained_book"}, "story": "Dusted a convent's library, and was told which book not to open. Left by the window with it, and with some of the desk."},
	"Hester": {"look": "masker", "made": [4, 5, 6, 4, 6, 7], "gear": {"weapon": "black_mirror"}, "story": "Travelled with a company of players. None of them ever saw what is under the mask, and one of them asked."},
	"Crispin": {"look": "scholar", "made": [5, 7, 6, 4, 6, 4], "gear": {"weapon": "poniard", "belt_1": "aqua_vitae"}, "story": "Cheated at cards with a stranger at a crossroads, and won. The stranger was very polite about it."},
	"Mother Shade": {"look": "masker", "made": [3, 3, 3, 5, 9, 9], "gear": {"weapon": "black_mirror"}, "story": "Ran a foundling hospital. The children were never afraid of the dark there."},
	"Perpetua": {"look": "novice", "made": [3, 5, 3, 4, 8, 9], "gear": {"weapon": "penknife", "ring": "silver_ring"}, "story": "Kept the book of the dead at a convent, and wrote in a name by mistake. By evening it was not a mistake."},
}

const COMA := "in a coma"

var title := ""
var class_id := ""
var look := ""
## Days until they can fight again.
var recovery := 0.0
## The week that they were last hurt in, or -1. Nobody heals in the week of their
## battle, which is already spent, or else a week of rest would cost nothing.
var hurt_in := -1
## Anything worth knowing: COMA, or taken by the enemy.
var note := ""
## Points in each of Growth.ATTRIBUTES. Empty in games saved before there were any.
var made := {}
var story := ""
## 0 for a newcomer, until they have finished their first lessons. See enrol.
var level := 1
## Experience towards the next level.
var experience := 0
## Attributes to raise and talents to learn that haven't been chosen yet.
var points := 0
var picks := 0
var talents: Array[String] = []
## Whether they know the ranged attack of their class, which a newcomer has yet to learn.
var has_attack := true
## The spells they have learned, and those they have ready for a battle.
var spells: Array[String] = []
var memorised: Array[String] = []
## Spells they can have ready whatever their level. There used to be room for more at
## low levels, and nobody in an older game loses a spell by the change.
var least_room := 0
## The level they were at when they learned each spell. Those they have always
## known, or learned in games saved before this was, aren't in it.
var learned_at := {}
## The spell they are learning, if any, and the weeks spent so far on each one
## that isn't finished.
var studying := ""
var studied := {}
## The item they are making, if any, whose materials have been paid for, and the
## weeks spent so far on each one that isn't finished. Those they aren't making now
## need their materials paid for again.
var crafting := ""
var crafted := {}
## The item in each slot of Items.SLOTS that isn't empty.
var worn := {}
var battles := 0
var kills := 0


static func create(id: String, index: int) -> Wizard:
	var wizard := Wizard.new()
	wizard.class_id = id
	wizard.title = NAMES[id][index % NAMES[id].size()]
	if index >= NAMES[id].size():
		wizard.title += " the Younger"
	wizard.look = PEOPLE[wizard.namesake()]["look"]
	wizard.become_someone(index)
	return wizard


## The one of this name in PEOPLE.
static func called(name: String) -> Wizard:
	for id: String in NAMES:
		if name in NAMES[id]:
			return create(id, NAMES[id].find(name))
	return null


## The first of a class who looks like this, already with every spell, for a
## battle outside the strategic game.
static func looking(id: String, like: String) -> Wizard:
	var first: int = NAMES[id].find_custom(func(name: String) -> bool: return PEOPLE[name]["look"] == like)
	var wizard := create(id, first)
	wizard.level = 5
	wizard.least_room = Growth.SPELL_LEVELS.size()
	wizard.know_everything()
	return wizard


## Who in PEOPLE they are, or are named after.
func namesake() -> String:
	return title.trim_suffix(" the Younger")


## The beast that goes before them, if they are a druid. One who isn't of the college has
## a wolf.
func fylgja() -> String:
	return PEOPLE.get(namesake(), {}).get("fylgja", "wolf")


## Gives them their attributes, their history and what they came with.
func become_someone(index := 0) -> void:
	var name := namesake()
	var who: Dictionary = PEOPLE[name]
	var points_in: Array = who["made"].duplicate()
	story = who["story"]
	if name != title:
		# Named after someone, but not the same.
		story = "Took the name of a wizard who was better known."
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([title, index])
		for i in 4:
			var from := dice.randi() % points_in.size()
			var to := dice.randi() % points_in.size()
			if points_in[from] > 2 and points_in[to] < 9:
				points_in[from] -= 1
				points_in[to] += 1
	var i := 0
	for each: String in Growth.ATTRIBUTES:
		made[each] = points_in[i]
		i += 1
	worn = who["gear"].duplicate()


## Makes a newcomer of them. They are at level 0 and have only their weapon, and the
## player moves a point from what they are best at to wherever it is wanted.
func enrol() -> void:
	level = 0
	has_attack = false
	made[best()] -= 1
	points += 1


## Their highest attribute, and the first of those that are equal.
func best() -> String:
	return Growth.ATTRIBUTES.keys().reduce(func(a: String, b: String) -> String: return b if made[b] > made[a] else a)


## Newcomers reach level 1 once they know their attack and have placed their point.
## Whatever they have learned in battle by then counts from there.
func _finish_first_lessons() -> void:
	if level == 0 and has_attack and points == 0:
		level = 1
		learn(0)


func is_fit() -> bool:
	return recovery <= 0.0


## Whether someone has to carry them. Nobody wakes from a coma except at the
## college.
func is_in_coma() -> bool:
	return note == COMA and not is_fit()


func describe() -> String:
	var kind: String = Beings.CLASSES[class_id]["title"]
	if is_fit():
		return "%s, %s, level %d" % [title, kind, level]
	var weeks := weeks_to_heal(recovery)
	return "%s, %s, level %d: %s, %d %s" % [title, kind, level, note if note else "wounded", weeks, "week" if weeks == 1 else "weeks"]


## The days of recovery that a week of rest takes off.
func healed_in_a_week() -> float:
	return 7.0 * (1.0 + boon("healing"))


## The weeks that they can't fight in, if they need so many days. Some heal faster.
func weeks_to_heal(days: float) -> int:
	return ceili(days / healed_in_a_week())


# --- What it all adds up to ---

## The weapon in their hand, as Figure knows it.
func held() -> String:
	return Items.of(worn["weapon"]).get("model", "") if "weapon" in worn else ""


## Everything that talents and belongings add, summed.
func boons() -> Dictionary:
	var sum := {}
	for id in talents:
		_add(sum, Talents.ALL[id]["boons"])
	for slot: String in worn:
		_add(sum, Items.of(worn[slot]).get("boons", {}))
	return sum


static func _add(sum: Dictionary, more: Dictionary) -> void:
	for what: String in more:
		if more[what] is Dictionary:
			if what not in sum:
				sum[what] = {}
			_add(sum[what], more[what])
		else:
			sum[what] = sum.get(what, 0) + more[what]


func boon(what: String) -> float:
	return boons().get(what, 0.0)


## An attribute with whatever they wear.
func attribute(what: String) -> int:
	return clampi(made.get(what, Growth.AVERAGE) + int(boon(what)), 1, 12)


## How far above the average they are.
func above(what: String) -> int:
	return attribute(what) - Growth.AVERAGE


func max_hp() -> int:
	return maxi(30, Beings.CLASSES[class_id]["hp"] + above("vigour") * Growth.HEALTH_PER_VIGOUR + int(boon("health")))


func movement() -> float:
	return maxf(5.0, Rules.MOVE_POINTS + above("speed") * Growth.MOVE_PER_SPEED + boon("move"))


func max_energy() -> float:
	return maxf(4.0, Rules.MAX_ENERGY + above("will") * Growth.ENERGY_PER_WILL + boon("energy"))


func breath() -> float:
	return maxf(0.5, Rules.ENERGY_PER_TURN + boon("breath"))


func max_nerve() -> float:
	return maxf(4.0, Nerve.WIZARD_NERVE + above("will") * Growth.NERVE_PER_WILL + boon("nerve"))


func armour() -> int:
	return int(boon("armour"))


## How much harder they are to hit hand to hand than an average person.
func parry() -> float:
	return above("skill") * Growth.AIM_PER_SKILL + boon("parry")


## One of Abilities.ALL as this wizard does it.
func ability(id: String) -> Dictionary:
	var data: Dictionary = Beings.ability_of(id, class_id)
	var all := boons()
	if id == "strike":
		var weapon: Dictionary = Items.of(worn["weapon"]) if "weapon" in worn else {}
		data.merge(weapon.get("melee", Items.BARE_HANDS), true)
		data["name"] = weapon.get("name", Items.BARE_HANDS["name"])
	if data.get("melee", false):
		data["damage"] = maxi(1, roundi(data["damage"] * (1.0 + above("might") * Growth.BLOW_PER_MIGHT)))
		data["aim"] = above("skill") * Growth.AIM_PER_SKILL + all.get("blow_aim", 0.0)
	else:
		data["aim"] = above("craft") * Growth.AIM_PER_CRAFT + all.get("aim", 0.0)
		data["sees_past"] = all.get("past_cover", 0.0)
		for what: String in ["damage", "gain", "fright", "heart"]:
			if data.get(what, 0) > 0:
				data[what] *= 1.0 + above("craft") * Growth.SPELL_PER_CRAFT
	var better: Dictionary = all.get("spells", {}).get(id, {})
	for what: String in better:
		data[what] += better[what]
	data["damage"] = roundi(data.get("damage", 0))
	data["energy"] = maxf(0.0, data["energy"])
	data["cooldown"] = maxi(0, data["cooldown"])
	return data


# --- Spells ---

## The ranged attack of their class.
func attack() -> String:
	return Beings.CLASSES[class_id]["ranged"]


## What their class calls a spell or an attack.
func name_of(id: String) -> String:
	return Beings.ability_of(id, class_id)["name"]


## What they can do in a battle.
func abilities() -> Array:
	var about: Dictionary = Beings.CLASSES[class_id]
	return about["abilities"].filter(func(id: String) -> bool: return id == about["melee"] or id == attack() and has_attack or id in memorised)


## How many spells they can have ready besides their standard attack.
func room() -> int:
	return maxi(least_room, Growth.SPELL_LEVELS.filter(func(from: int) -> bool: return level >= from).size())


## Whether they could keep what they learn next: there is always room for the attack.
func has_room_to_learn() -> bool:
	return not has_attack or spells.size() < room()


## The level that they must reach before they can learn another spell, or 0 if they
## can now. Whoever has all the room there is can learn everything that is left, and
## choose what to have ready.
func next_spell_level() -> int:
	return 0 if has_room_to_learn() or room() >= Growth.SPELL_LEVELS.size() else Growth.SPELL_LEVELS[room()]


## What they could learn. The attack of their class comes before anything else.
func unknown_spells() -> Array:
	if not has_attack:
		return [attack()]
	return Beings.spells_of(class_id).filter(func(id: String) -> bool: return id not in spells and is_ready_for(id))


## What they will be able to learn once they have risen further.
func later_spells() -> Array:
	return Beings.spells_of(class_id).filter(func(id: String) -> bool: return has_attack and not is_ready_for(id))


## Whether they have risen far enough to learn a spell at all.
func is_ready_for(id: String) -> bool:
	return level >= Abilities.ALL[id].get("level", 0)


func learn_spell(id: String) -> void:
	studied.erase(id)
	if studying == id:
		studying = ""
	if id == attack():
		has_attack = true
		_finish_first_lessons()
		return
	spells.append(id)
	learned_at[id] = level
	_fill_memory()


## As if they had known every spell for years.
func know_everything() -> void:
	for id: String in unknown_spells():
		learn_spell(id)
	learned_at.clear()


## The level at which a talent can first improve a spell they know: the one after
## they learned it.
func level_to_improve(id: String) -> int:
	return learned_at.get(id, 0) + 1


## Makes a spell ready, if there is room, or stops keeping it ready.
func memorise(id: String) -> void:
	if id in memorised:
		memorised.erase(id)
	elif id in spells and memorised.size() < room():
		memorised.append(id)


func _fill_memory() -> void:
	for id in spells:
		if id not in memorised and memorised.size() < room():
			memorised.append(id)


func weeks_to_learn(id: String) -> int:
	return Growth.STUDY_WEEKS - int(studied.get(id, 0))


# --- Crafting ---

func weeks_to_craft(id: String) -> int:
	return Items.of(id)["weeks"] - int(crafted.get(id, 0))


## Whether they have been set to work at the college, on a spell or an item. They
## may have been called away from it.
func has_work() -> bool:
	return studying != "" or crafting != ""


# --- Getting better ---

func next_level() -> int:
	return Growth.EXPERIENCE[clampi(level, 1, Growth.EXPERIENCE.size()) - 1]


## What they are worth in a battle that is settled without being fought, next to a
## beginner with nothing but the standard attacks.
func worth() -> float:
	return (1.0 if has_attack else Growth.WORTH_WITHOUT_ATTACK) + (level - 1) * Growth.WORTH_OF_LEVEL + memorised.size() * Growth.WORTH_OF_SPELL


## What it will take to reach the next level, in words.
func ahead() -> String:
	if level >= Growth.HIGHEST_LEVEL:
		return "Nothing left for the college to teach"
	if level == 0:
		return "Level 1 comes with %s" % " and ".join(PackedStringArray([] if has_attack else [name_of(attack())]) + PackedStringArray(["an attribute raised"] if points else []))
	return "%d of %d experience for level %d" % [experience, next_level(), level + 1]


## Returns how many levels it took them up.
func learn(amount: int) -> int:
	if level >= Growth.HIGHEST_LEVEL:
		return 0
	experience += amount
	if level == 0:
		return 0
	var risen := 0
	while level < Growth.HIGHEST_LEVEL and experience >= next_level():
		experience -= next_level()
		level += 1
		risen += 1
		points += 1
		if level in Growth.TALENT_LEVELS:
			picks += 1
	if level == Growth.HIGHEST_LEVEL:
		experience = 0
	_fill_memory()
	return risen


func has_choices() -> bool:
	return points > 0 or picks > 0


func can_raise(what: String) -> bool:
	return points > 0 and made[what] < Growth.HIGHEST_ATTRIBUTE


func raise(what: String) -> void:
	if can_raise(what):
		made[what] += 1
		points -= 1
		_finish_first_lessons()


func take_talent(id: String) -> void:
	if picks > 0 and id in Talents.open_to(self):
		talents.append(id)
		picks -= 1
