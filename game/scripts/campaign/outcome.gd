class_name Outcome
extends RefCounted
## How a battle ended, for the campaign to act on. See Realm.finish_battle().

## What became of one of the Foe's chosen.
class Parting:
	var dead := false
	var health := 0.5

	static func of(is_dead: bool, health_left: float) -> Parting:
		var parting := Parting.new()
		parting.dead = is_dead
		parting.health = health_left
		return parting


var victory := false
## The Fate of each wizard, and the share of their health they had left.
var fates := {}
var health := {}
## What the enemies they beat were worth.
var beaten := 0.0
## What each wizard adds to that by their own deeds.
var deeds := {}
## The Parting of each of the Foe's chosen who was there.
var servants := {}
## Whether the Reeve or Jarl was there and was killed. See Mission.lord.
var lord_killed := false
## How many villagers each side killed, by faction. A creature's count as nobody's.
var wronged := {}
## The support that the witchfinders gain in the hundred, because of a spirit that
## people there saw. See Beings.SPIRITS.
var alarm := 0.0


static func of(won: bool, with_fates := {}, with_health := {}, worth := 0.0, with_deeds := {}, with_servants := {}) -> Outcome:
	var outcome := Outcome.new()
	outcome.victory = won
	outcome.fates = with_fates
	outcome.health = with_health
	outcome.beaten = worth
	outcome.deeds = with_deeds
	outcome.servants = with_servants
	return outcome
