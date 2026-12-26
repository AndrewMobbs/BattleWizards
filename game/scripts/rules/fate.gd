class_name Fate
extends RefCounted
## How a wizard comes out of a battle, whether it was fought or settled.

enum { UNHURT, WOUNDED, COMA, TAKEN, DEAD }

const NAMES := {UNHURT: "Unhurt", WOUNDED: "Wounded", COMA: "In a coma", TAKEN: "Taken by the enemy", DEAD: "Dead"}


## Whether the college has seen the last of them.
static func is_lost(fate: int) -> bool:
	return fate in [TAKEN, DEAD]
