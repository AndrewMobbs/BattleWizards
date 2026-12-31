class_name Growth
extends RefCounted
## What makes one wizard different from another, and how they get better: attributes,
## experience and what gives it, and whatever items and talents can change.

## What makes one wizard different from another, from 1 to 10. Someone who is
## average in everything has the plain numbers in Rules.
const ATTRIBUTES := {
	"might": "Harder blows",
	"skill": "Hits and parries better",
	"speed": "More movement",
	"vigour": "More health",
	"craft": "Stronger, surer spells",
	"will": "More energy and nerve",
}
const AVERAGE := 5
const HIGHEST_ATTRIBUTE := 10
## What each point above or below the average is worth. Shares, unless they are
## of something that is counted.
const BLOW_PER_MIGHT := 0.07
const AIM_PER_SKILL := 0.04
const MOVE_PER_SPEED := 0.6
const HEALTH_PER_VIGOUR := 8
const SPELL_PER_CRAFT := 0.05
const AIM_PER_CRAFT := 0.015
const ENERGY_PER_WILL := 0.5
const NERVE_PER_WILL := 1.0

## Experience it takes to rise from each level to the next. The first is a
## battle or so, and each after that takes longer.
const EXPERIENCE := [60, 180, 300, 420, 560, 700, 850, 1000, 1200]
const HIGHEST_LEVEL := 10
## The levels that bring a wizard a new spell, besides their ranged attack. Each adds
## one that they can learn, and room to have it ready for a battle.
const SPELL_LEVELS := [2, 4, 6, 8]
## Those that bring a talent. The second level brings both, and after that they take
## turns, so there is always something to look forward to.
const TALENT_LEVELS := [2, 3, 5, 7, 9]
## How much a level, and each spell they have memorised, adds to what a wizard is
## worth in a battle that is settled without being fought, and what is left of that
## for someone who has yet to learn their first attack.
const WORTH_OF_LEVEL := 0.05
const WORTH_OF_SPELL := 0.06
const WORTH_WITHOUT_ATTACK := 0.6
## Weeks at the college that it takes to learn a spell, or a newcomer's first attack.
const STUDY_WEEKS := 3
## Experience for beating one of the Foe's chosen, and for winning. What other
## enemies are worth is beside each of them.
const WORTH_OF_CHOSEN := 24.0
const WORTH_OF_WINNING := 10
## Experience for a wizard's own deeds, and the most there can be in a battle.
const DEED_KILL := 3.0
const DEED_SAVE := 6.0
const DEED_ROUT := 3.0
const DEED_PER_HEALTH_MENDED := 0.06
const MOST_FOR_DEEDS := 20.0

## What items and talents can change besides attributes, and how to say it.
const BOONS := {
	"health": "%+d health", "move": "%+.1f movement", "energy": "%+.1f energy", "breath": "%+.1f energy a turn", "nerve": "%+d nerve",
	"armour": "%+d armour", "aim": "%+d%% aim with spells", "blow_aim": "%+d%% to hit hand to hand", "parry": "%+d%% to parry",
	"calm": "Feels %d%% less fright", "healing": "Recovers %d%% faster", "light_feet": "No parting blows", "steady_hand": "Full aim in reactions",
	"past_cover": "Cover helps enemies %d%% less",
	"reaping": "%+d energy for each kill", "riches": "%+d riches a week",
}
const SHARES := ["aim", "blow_aim", "parry", "calm", "healing", "past_cover"]


## What a set of boons does, a line for each.
static func describe_boons(boons: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	for what: String in boons:
		if what == "spells":
			for id: String in boons[what]:
				for part: String in boons[what][id]:
					var more: float = boons[what][id][part]
					var name: String = {"damage": "healing" if Abilities.is_kind(Abilities.ALL[id], "heals") else "damage", "cooldown": "turns to wait", "gain": "energy gained", "radius": "m wider", "distance": "m further", "upkeep": "energy a turn"}.get(part, part)
					lines.append("%s: %s%s %s" % [Abilities.ALL[id]["name"], "+" if more > 0.0 else "", String.num(more, 1).trim_suffix(".0"), name])
		elif what in ATTRIBUTES:
			lines.append("%+d %s" % [boons[what], what])
		else:
			var amount: float = boons[what] * (100.0 if what in SHARES else 1.0)
			lines.append(BOONS[what] % amount if "%" in BOONS[what] else BOONS[what])
	return lines
