class_name County
extends RefCounted
## Who rules a county, and what its people think of it. What never changes about
## one is in Atlas.COUNTIES.

var ruler := Faction.NOBODY
## How willingly its people would be ruled by the college, out of 100.
var consent := 50.0
## The mark the Foe has left on it, out of 100.
var corruption := 0.0
## Soldiers the college has paid for, from 0 to 3, and gifts it has made.
var guard := 0
var gifts := 0


## Wins or loses their goodwill.
func please(amount: float) -> void:
	consent = clampf(consent + amount, 0.0, 100.0)


## Deepens the mark of the Foe, or lets it fade.
func darken(amount: float) -> void:
	corruption = clampf(corruption + amount, 0.0, 100.0)
