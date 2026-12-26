class_name Faction
extends RefCounted
## The sides in the strategic game. Every hundred is held by one of them.

## Saved games hold these numbers, so new sides go at the end.
enum Side { NOBODY, PLAYER, FOE, WITCHFINDERS }

const NOBODY := Side.NOBODY
const PLAYER := Side.PLAYER
const FOE := Side.FOE
const WITCHFINDERS := Side.WITCHFINDERS

const NAMES := {NOBODY: "Independent", PLAYER: "The college", FOE: "The Foe", WITCHFINDERS: "The witchfinders"}


## The witchfinders hate both of these alike.
static func is_magical(side: Faction.Side) -> bool:
	return side in [PLAYER, FOE]
