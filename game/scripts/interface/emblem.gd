class_name Emblem
extends RefCounted
## Small painted signs for the character sheets: a badge for each school of
## magic, and a picture for each of the numbers a wizard fights with.

## A colour for each school that shows up on both parchment and leather.
const DYES := {
	"magus": Color("a83a2a"), "druid": Color("5f7a38"), "sea_witch": Color("2f6f82"),
	"augur": Color("44619a"), "warlock": Color("664081"),
}
const STEEL := Color("b9bfc4")
const HIDE := Color("a9743f")


## A flame, an oak leaf, waves, an eye or a crescent moon.
static func school(chart: Chart, at: Vector2, radius: float, class_id: String) -> void:
	var dye: Color = DYES[class_id]
	var on := chart.on
	on.draw_circle(at, radius, Chart.GOLD, true, -1.0, true)
	on.draw_circle(at, radius * 0.86, dye, true, -1.0, true)
	for ring: float in [1.0, 0.86]:
		on.draw_arc(at, radius * ring, 0, TAU, 32, Chart.INK, 1.0, true)
	var pale := Color("f8e6b4")
	var put := _placing(at, radius)
	match class_id:
		"magus":
			chart.shape(put.call([Vector2(0.05, -0.68), Vector2(0.16, -0.3), Vector2(0.36, -0.36), Vector2(0.44, 0.1), Vector2(0.28, 0.46), Vector2(0, 0.58), Vector2(-0.3, 0.44), Vector2(-0.42, 0.08), Vector2(-0.3, -0.2), Vector2(-0.12, -0.08), Vector2(-0.14, -0.4)]), Color("f0b33c"), 0.9)
			chart.shape(put.call([Vector2(0.02, -0.1), Vector2(0.2, 0.2), Vector2(0.1, 0.46), Vector2(-0.12, 0.46), Vector2(-0.18, 0.2)]), pale, 0.0)
		"druid":
			chart.shape(put.call([Vector2(0, -0.62), Vector2(0.2, -0.46), Vector2(0.16, -0.3), Vector2(0.4, -0.2), Vector2(0.24, 0.0), Vector2(0.42, 0.18), Vector2(0.12, 0.34), Vector2(0, 0.38), Vector2(-0.12, 0.34), Vector2(-0.42, 0.18), Vector2(-0.24, 0.0), Vector2(-0.4, -0.2), Vector2(-0.16, -0.3), Vector2(-0.2, -0.46)]), Color("d9d98a"), 0.9)
			chart.stroke(put.call([Vector2(0, -0.4), Vector2(0, 0.66)]), 1.2)
		"sea_witch":
			for row in 3:
				var wave := []
				for i in 13:
					wave.append(Vector2(-0.6 + i * 0.1, -0.32 + row * 0.32 + 0.1 * sin(i * PI / 3.0)))
				chart.stroke(put.call(wave), radius * 0.14, pale)
		"augur":
			var lids := []
			for i in 10:
				lids.append(Vector2(-0.66 + i * 1.32 / 9.0, -0.4 * sin(i * PI / 9.0)))
			for i in range(8, 0, -1):
				lids.append(Vector2(-0.66 + i * 1.32 / 9.0, 0.4 * sin(i * PI / 9.0)))
			chart.shape(put.call(lids), pale, 0.9)
			on.draw_circle(at, radius * 0.27, Color("c98a2e"), true, -1.0, true)
			on.draw_circle(at, radius * 0.14, Chart.INK, true, -1.0, true)
		"warlock":
			var moon := []
			for i in 15:
				moon.append(Vector2(-0.02, 0) + Vector2.from_angle(PI * 0.3 + i * PI * 1.4 / 14.0) * 0.6)
			for i in 13:
				moon.append(Vector2(0.2, 0) + Vector2.from_angle(PI * 1.68 - i * PI * 1.36 / 12.0) * 0.5)
			chart.shape(put.call(moon), pale, 0.9)
			chart.star(at + Vector2(0.28, 0) * radius, radius * 0.24, pale, 1.1)


## `what` is one of the numbers on the sheet.
static func vital(chart: Chart, at: Vector2, radius: float, what: String) -> void:
	var on := chart.on
	var put := _placing(at, radius)
	match what:
		"Health":
			var heart := []
			for i in 28:
				var turn := i * TAU / 28.0
				heart.append(Vector2(16.0 * pow(sin(turn), 3.0), -13.0 * cos(turn) + 5.0 * cos(2.0 * turn) + 2.0 * cos(3.0 * turn) + cos(4.0 * turn)) / 18.0)
			chart.shape(put.call(heart), Chart.RED, 1.2)
			chart.stroke(put.call([Vector2(-0.58, -0.2), Vector2(-0.5, -0.42), Vector2(-0.32, -0.5)]), 1.6, Color("eeb09c"))
		"Movement":
			chart.shape(put.call([Vector2(-0.5, -0.9), Vector2(0.14, -0.9), Vector2(0.12, 0.1), Vector2(0.8, 0.4), Vector2(0.86, 0.72), Vector2(-0.52, 0.72)]), HIDE, 1.2)
			chart.shape(put.call([Vector2(-0.6, -0.95), Vector2(0.24, -0.95), Vector2(0.2, -0.6), Vector2(-0.56, -0.6)]), Color("d3a468"), 1.1)
			chart.stroke(put.call([Vector2(-0.54, 0.84), Vector2(0.88, 0.84)]), 2.2)
		"Energy":
			var rays := []
			for i in 16:
				rays.append(Vector2.from_angle(i * TAU / 16.0 - PI / 2) * (0.95 if i % 2 == 0 else 0.55))
			chart.shape(put.call(rays), Chart.GOLD, 1.1)
			on.draw_circle(at, radius * 0.4, Color("f7dd8f"), true, -1.0, true)
			on.draw_arc(at, radius * 0.4, 0, TAU, 20, Chart.INK, 1.0, true)
		"Nerve":
			chart.stroke(put.call([Vector2(-0.6, 0.95), Vector2(-0.6, -0.95)]), 2.4)
			chart.shape(put.call([Vector2(-0.56, -0.86), Vector2(0.1, -0.72), Vector2(0.9, -0.84), Vector2(0.6, -0.36), Vector2(0.9, 0.12), Vector2(0.1, 0.22), Vector2(-0.56, 0.1)]), Chart.GREEN, 1.2)
			on.draw_circle(at + Vector2(-0.6, -0.95) * radius, 2.0, Chart.GOLD, true, -1.0, true)
		"Armour":
			var shield := [Vector2(-0.72, -0.8), Vector2(0, -0.92), Vector2(0.72, -0.8), Vector2(0.7, 0.05), Vector2(0.42, 0.6), Vector2(0, 0.95), Vector2(-0.42, 0.6), Vector2(-0.7, 0.05)]
			chart.shape(put.call(shield), STEEL, 1.2)
			on.draw_colored_polygon(put.call([shield[1], shield[2], shield[3], shield[4], shield[5]]), Color(Chart.INK, 0.18))
			chart.stroke(put.call([Vector2(0, -0.86), Vector2(0, 0.88)]), 1.2)
			chart.stroke(put.call([Vector2(-0.68, -0.15), Vector2(0.68, -0.15)]), 1.2)
		"Parry":
			for side: float in [-1.0, 1.0]:
				chart.shape(put.call([Vector2(0.8 * side, -0.94), Vector2(0.86 * side, -0.74), Vector2(-0.4 * side, 0.52), Vector2(-0.54 * side, 0.4)]), STEEL.lightened(0.25), 1.1)
				chart.stroke(put.call([Vector2(-0.74 * side, 0.18), Vector2(-0.2 * side, 0.72)]), 2.6, Chart.GOLD.darkened(0.25))
				chart.stroke(put.call([Vector2(-0.5 * side, 0.48), Vector2(-0.84 * side, 0.86)]), 2.8)


static func _placing(at: Vector2, radius: float) -> Callable:
	return func(points: Array) -> PackedVector2Array:
		return Transform2D(0.0, Vector2.ONE * radius, 0.0, at) * PackedVector2Array(points)
