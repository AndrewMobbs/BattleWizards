class_name Senses
extends RefCounted
## How far people see and hear.

## How high the eyes of someone of ordinary height are, in metres.
const EYE := 1.55

## How far anyone on the alert can see, in metres, and an unaware bandit.
const SIGHT := 26.0
const UNAWARE_SIGHT := 16.0
## An unaware bandit only sees this far to either side of straight ahead.
const UNAWARE_ARC := deg_to_rad(65)
## Nobody gets closer than this unnoticed, unless there is something between.
const ALWAYS_NOTICED := 2.5
## How far away others hear a shout, a fight and an explosion.
const SHOUT := 10.0
const FIGHT_NOISE := 8.0
const BLAST_NOISE := 30.0
## This close, people notice somebody being hurt whichever way they face.
const WITNESS := 8.0
