class_name Nerve
extends RefCounted
## How much heart somebody has left for a fight, and what frightens and steadies
## people. Morale decides when that happens, and what they do about it.

## Nerve lost for each point of damage, on seeing a comrade fall, and near an
## enemy's explosion. Seeing an enemy fall gives a little back.
const FRIGHT_PER_DAMAGE := 0.1
const FRIGHT_FALLEN := 3.0
## Nerve everyone left loses when half their side is gone.
const FRIGHT_HALF_LOST := 3.0
const FRIGHT_BLAST := 2.0
## When only this share of the bandits is left, those who are unaware wake up.
const LAST_FEW := 0.3
const HEART_FALLEN := 0.5
const NERVE_PER_TURN := 0.5
const WIZARD_NERVE := 14.0
## Bandits differ in how brave they are.
const FOE_NERVE := Vector2(6.0, 12.0)
## How much more nerve the enemy have when they hold a castle, or the Foe's
## palace. If it still fails them they don't run away, but fall back to somewhere
## out of sight, and get this share of it back in each turn there.
const CASTLE_NERVE := 1.75
const PALACE_NERVE := 2.5
const REGROUPING := 0.25
## With no more than this left they break, and run.
const BREAKING_POINT := 1.0
## Bandits this close to their chief feel only a share of any fright, and are
## calmed a little every turn. His shouts carry further, and so does his fall.
const CHIEF_REACH := 12.0
const CHIEF_COVER := 0.5
const CHIEF_STEADIES := 2.0
const CHIEF_NERVE := 20.0
const CHIEF_SHOUT := 20.0
const FRIGHT_CHIEF_LOST := 5.0
const SHOUT_COST := 4.0
## Below this share of their nerve people are shaken: they aim worse and don't react.
const SHAKEN := 0.5
const SHAKEN_AIM := 0.8

var left := WIZARD_NERVE
var most := WIZARD_NERVE
## The share of any fright that they don't feel.
var calm := 0.0
## Whether nothing frightens them.
var fearless := false
## Whether they have lost it, and will run.
var broken := false


## Starts them off with all of it.
func fill(amount: float) -> void:
	most = amount
	left = amount


func is_shaken() -> bool:
	return left < most * SHAKEN
