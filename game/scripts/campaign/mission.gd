class_name Mission
extends RefCounted
## What a battle needs to know about the campaign it is part of. Realm.mission()
## makes one, and the battle takes it from there. An aim other than beating
## everyone would be told to the battle here.

## How many times as many people it takes to storm a stronghold as to attack a town or
## farm. Whoever comes against one knows it, and brings them.
const TO_STORM := 2

var hundred: Hundred
## The group that is there. Nobody's in a battle outside a campaign.
var band: Band
## The wizards who are fit to fight.
var party: Array[Wizard] = []
## How many enemies there are, with their leaders.
var count := 0
var enemy := Faction.NOBODY
## Whether the college holds the place and is under attack.
var defending := false
## Whether the squad is after one of the Foe's chosen, and not the hundred.
var hunting := false
## The creature whose lair it is, or nothing.
var creature := ""
## Those of the Foe's five who are there.
var chosen: Array[Chosen] = []
## The share of the rest of the Foe's people who are wizards.
var initiates := 0.0
## Whether the Foe has nowhere left to run to.
var cornered := false
## Whether the group is too big for the light it carries. See Realm.light_at.
var strained := false


## How many times as many attackers come because of the walls.
func for_the_walls() -> int:
	return TO_STORM if defending and hundred.kind == Hundred.Kind.CASTLE else 1


## What the head of the county is called, if they are there to defend their castle, or
## nothing.
func lord() -> String:
	if enemy != Faction.NOBODY or defending or hundred.kind != Hundred.Kind.CASTLE:
		return ""
	return Beings.followers(enemy, hundred.homeland()).get("lord", "")


## Who the squad would fight, and how many: "7 bandits", "8 of the Reeve's men". Creatures
## are counted as they are, and `count` is how many people would be as hard to beat.
func foes() -> String:
	if creature:
		var kind: Dictionary = Beings.CREATURES[creature]
		return Words.count(Beings.pack_size(creature, count), kind["title"].to_lower(), kind.get("many", ""))
	return "%d %s" % [count, Beings.force(enemy, hundred.homeland())]


## How many the enemies are worth in the open, besides the Foe's five. A battle that is
## settled without being fought goes by this, so that the walls count for something there.
func without_walls() -> float:
	return float(count - chosen.size()) / for_the_walls()
