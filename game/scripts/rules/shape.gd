class_name Shape
extends RefCounted
## What the rows of a table may hold. A misspelt entry would only make the game
## slightly wrong, so a test compares every table with its shape.
##
## A shape has the name of each entry, with a `?` after those that a row can do
## without, and its type. TYPE_FLOAT is for any number. An entry that is a table
## of its own has a shape and not a type.


## What is wrong with a table, a line for each fault.
static func faults(called: String, table: Dictionary, shape: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	for id: Variant in table:
		found.append_array(row_faults("%s, %s" % [called, id], table[id], shape))
	return found


static func row_faults(called: String, row: Dictionary, shape: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	for what: String in row:
		var wanted: Variant = shape.get(what, shape.get(what + "?"))
		if wanted == null:
			found.append("%s: nothing knows of \"%s\"" % [called, what])
		elif wanted is Dictionary:
			if row[what] is Dictionary:
				found.append_array(row_faults("%s, %s" % [called, what], row[what], wanted))
			else:
				found.append("%s: \"%s\" should be a table" % [called, what])
		elif not _suits(row[what], wanted):
			found.append("%s: \"%s\" should be %s" % [called, what, "a number" if wanted == TYPE_FLOAT else type_string(wanted)])
	for what: String in shape:
		if not what.ends_with("?") and what not in row:
			found.append("%s: \"%s\" is missing" % [called, what])
	return found


static func _suits(value: Variant, wanted: Variant.Type) -> bool:
	return typeof(value) == wanted or wanted == TYPE_FLOAT and value is int
