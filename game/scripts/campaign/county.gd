class_name County
extends RefCounted
## Who rules a county, and how. What its people think is in Hundred.support, and
## what never changes about it is in Atlas.COUNTIES.

var ruler := Faction.NOBODY
## The mark the Foe has left on it, out of 100.
var corruption := 0.0
## How tightly the Foe or the witchfinders hold it down, out of 100. See Allegiance.
var grip := 0.0
## Weeks until it settles on a side after a rising, and until people forget that the
## college let it come to that.
var settling := 0
var blamed := 0
## How much its people hate each side for killing some of them, out of 100. If the
## college does it, they support it less instead.
var hatred := {}
## Soldiers the college has paid for, from 0 to 3, and gifts it has made.
var guard := 0
var gifts := 0


## They won't forgive a side for their dead, for a long while.
func resent(side: Faction.Side, amount: float) -> void:
	hatred[side] = clampf(hatred.get(side, 0.0) + amount, 0.0, 100.0)
	if hatred[side] == 0.0:
		hatred.erase(side)


## Deepens the mark of the Foe, or lets it fade.
func darken(amount: float) -> void:
	corruption = clampf(corruption + amount, 0.0, 100.0)
