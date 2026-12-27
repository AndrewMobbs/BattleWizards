class_name Words
extends RefCounted
## Small helpers for writing sentences.


## A number of things: "1 week", "3 weeks", "2 enemies".
static func count(number: int, one: String, many := "") -> String:
	return "%d %s" % [number, one if number == 1 else many if many else one + "s"]


const UNITS := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
const TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
## Those that don't just add "th".
const ODD_ORDINALS := {"one": "first", "two": "second", "three": "third", "five": "fifth", "eight": "eighth", "nine": "ninth", "twelve": "twelfth"}


## A number in words: "thirty-one". From a hundred on, it stays in figures.
static func in_words(value: int) -> String:
	if value < 0 or value > 99:
		return str(value)
	if value < 20:
		return UNITS[value]
	return TENS[value / 10] + ("-" + UNITS[value % 10] if value % 10 else "")


## A place in order, in words: "thirty-first", "104th".
static func ordinal(value: int) -> String:
	if value > 99:
		return str(value) + ("th" if value / 10 % 10 == 1 else {1: "st", 2: "nd", 3: "rd"}.get(value % 10, "th"))
	var parts := in_words(value).rsplit("-", true, 1)
	var last := parts[-1]
	parts[-1] = ODD_ORDINALS[last] if last in ODD_ORDINALS else last.trim_suffix("y") + "ieth" if last.ends_with("y") else last + "th"
	return "-".join(parts)


## Names one after another: "Saltmarch, Drummoor and Skarnholt".
static func list(names: Array) -> String:
	if names.size() < 2:
		return "".join(names)
	return "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]
