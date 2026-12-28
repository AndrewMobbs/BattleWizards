class_name Vignette
extends Control
## The painted country behind a wizard on their character sheet. Everyone at the
## college has their own, from their story. art/backgrounds paints them.

const PICTURES := "res://interface/backgrounds/%s.webp"

var who: Wizard:
	set(value):
		if value != who:
			who = value
			_picture = load(picture_of(who))
			queue_redraw()

## Kept here, because drawing a picture doesn't stop it from being freed.
var _picture: Texture2D


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func picture_of(wizard: Wizard) -> String:
	return PICTURES % wizard.namesake().to_snake_case()


func _draw() -> void:
	if who == null:
		return
	draw_texture_rect(_picture, Rect2(Vector2.ZERO, size), false)
	# Warlocks don't cast a shadow.
	if who.class_id != "warlock":
		draw_set_transform(Vector2(size.x * 0.5 + 10, size.y * 0.93), 0.0, Vector2(1.0, 0.2))
		for ring in 4:
			draw_circle(Vector2.ZERO, 66.0 - ring * 12.0, Color(Chart.INK, 0.13), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
