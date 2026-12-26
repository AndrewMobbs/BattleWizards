class_name Words
extends RefCounted
## Small helpers for writing sentences.


## A number of things: "1 week", "3 weeks", "2 enemies".
static func count(number: int, one: String, many := "") -> String:
	return "%d %s" % [number, one if number == 1 else many if many else one + "s"]
