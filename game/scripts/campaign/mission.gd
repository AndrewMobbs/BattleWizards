class_name Mission
extends RefCounted
## What a battle needs to know about the campaign it is part of. Realm.mission()
## makes one, and the battle takes it from there. An aim other than beating
## everyone would be told to the battle here.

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
