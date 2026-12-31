class_name Overlays
extends Node3D
## What is drawn on the ground to help the player choose: where a wizard can
## walk, how far a spell reaches, whom it would hit, and what it would do there.

const HARM_COLOUR := Color(1.0, 0.45, 0.15, 0.35)
const CALM_COLOUR := Color(0.7, 0.85, 1.0, 0.3)
const REFUSED_COLOUR := Color(0.9, 0.12, 0.1, 0.4)
const REACH_COLOUR := Color(0.35, 0.65, 1.0, 0.28)
const REACH_EDGE_COLOUR := Color(0.65, 0.85, 1.0, 0.75)
const DEEP_COLOUR := Color(0.06, 0.20, 0.48, 0.62)
const SHALLOW_COLOUR := Color(0.60, 0.85, 1.0, 0.38)
const ENEMY_COLOUR := Color("ff5a3c")
const WARNING_COLOUR := Color("ffd12e")
const FRIEND_COLOUR := Color("7ff0b0")

## Around the selected wizard.
var ring := MeshInstance3D.new()
## Where they can walk.
var reach := MeshInstance3D.new()
## How far the chosen ability reaches, and a mark on everyone it could hit.
var spell_range := MeshInstance3D.new()
var marks: Array[Node3D] = []
## The marks on villagers who might be hit from the spot under the mouse.
var warnings: Array[Node3D] = []

## What is lit up because the chosen spell could put it out.
var _on_fire: Array[MeshInstance3D] = []
## Where water would land, seen on the ground.
var _splash := Decal.new()
## Where a flood would be too deep, and where people could wade it.
var _waters := MeshInstance3D.new()
var _path := MeshInstance3D.new()
var _area := MeshInstance3D.new()
var _line := MeshInstance3D.new()


func _ready() -> void:
	_overlay(reach, Color.WHITE)
	reach.material_override.vertex_color_use_as_albedo = true
	reach.material_override.vertex_color_is_srgb = true
	_overlay(_waters, Color.WHITE)
	_waters.material_override.vertex_color_use_as_albedo = true
	_waters.material_override.vertex_color_is_srgb = true
	_overlay(_path, Color(1.0, 0.95, 0.7, 0.9), true)
	_overlay(_area, HARM_COLOUR)
	_overlay(_line, HARM_COLOUR, true)
	_overlay(ring, Color(1.0, 0.9, 0.4, 0.9))
	_overlay(spell_range, Color.WHITE, true)
	spell_range.material_override.vertex_color_use_as_albedo = true
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	_area.mesh = sphere
	_area.visible = false
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.55
	ring.mesh = torus
	_splash.texture_albedo = Matter.soft_spot(Color(0.30, 0.68, 1.0, 0.85))
	_splash.visible = false
	add_child(_splash)


## Takes away everything but the ring.
func clear() -> void:
	clear_preview()
	reach.mesh = null
	clear_range()


## Takes away what is drawn for the spot under the mouse.
func clear_preview() -> void:
	_path.mesh = null
	_line.mesh = null
	_waters.mesh = null
	_area.visible = false
	_splash.visible = false
	Masonry.material("dousing").set_shader_parameter("reach", 0.0)
	for each in warnings:
		each.queue_free()
	warnings.clear()


func clear_range() -> void:
	spell_range.mesh = null
	for look in _on_fire:
		if is_instance_valid(look):
			look.material_overlay = null
	_on_fire.clear()
	for each in marks:
		each.queue_free()
	marks.clear()


func show_reach(shape: ReachView) -> void:
	var colours := PackedColorArray()
	colours.resize(shape.inside.size() + shape.edge.size())
	colours.fill(REACH_COLOUR)
	for i in range(shape.inside.size(), colours.size()):
		colours[i] = REACH_EDGE_COLOUR
	reach.mesh = Ribbon.mesh(shape.inside + shape.edge, colours)


## A dome or a ball over a place, this big each way.
func show_area(at: Vector3, size: Vector3, colour: Color) -> void:
	_area.global_position = at
	_area.scale = size
	_area.material_override.albedo_color = colour
	_area.visible = true


## Lights up everything that burns, as one glowing shape.
func show_fires(blazes: Array[Blaze]) -> void:
	for blaze in blazes:
		for piece in blaze.burning():
			for look in piece.get_children():
				if look is MeshInstance3D and look not in piece.rubble and not piece.hidden_by_cutaway:
					look.material_overlay = Masonry.material("dousing")
					_on_fire.append(look)


## Turns the part of any fire within `radius` of a place to the colour of water. If it
## `falls` from the sky, height makes no difference.
func show_dousing(at: Vector3, radius: float, falls := false) -> void:
	var look := Masonry.material("dousing")
	look.set_shader_parameter("landing", at)
	look.set_shader_parameter("reach", radius)
	look.set_shader_parameter("falls", float(falls))
	_splash.global_position = at
	_splash.size = Vector3(radius * 2.0, radius * 2.0, radius * 2.0)
	_splash.visible = not falls


## Lays the height that a flood would reach over the ground: dark where nobody could
## stand in it.
func show_waters(map: BattleMap, waters: Inundation) -> void:
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	for square in waters.squares():
		for off in Inundation.SQUARE:
			var corner := square + off
			var p := Inundation.corner_point(map, corner)
			var colour := DEEP_COLOUR if waters.is_too_deep(corner) else SHALLOW_COLOUR
			if corner not in waters.land and corner not in waters.channel:
				colour.a = 0.0
			vertices.append(Vector3(p.x, waters.surface(p) + 0.05, p.z))
			colours.append(colour)
	_waters.mesh = Ribbon.mesh(vertices, colours)


## A strip along the ground, or a square around a single point.
func show_band(points: PackedVector3Array, half_width: float, colour: Color) -> void:
	show_bands([points], half_width, colour)


## Several at once.
func show_bands(lines: Array[PackedVector3Array], half_width: float, colour: Color) -> void:
	var vertices := PackedVector3Array()
	var lift := Vector3.UP * 0.1
	for points in lines:
		if points.size() == 1:
			points = PackedVector3Array([points[0] + Vector3.LEFT * half_width, points[0] + Vector3.RIGHT * half_width])
		for i in range(1, points.size()):
			vertices.append_array(Ribbon.strip(points[i - 1] + lift, points[i] + lift, half_width))
	_line.mesh = Ribbon.mesh(vertices)
	_line.material_override.albedo_color = colour


## The way someone would walk, with a ring where they would stop.
func show_path(path: PackedVector3Array) -> void:
	var vertices := PackedVector3Array()
	var lift := Vector3.UP * 0.1
	for i in range(1, path.size()):
		vertices.append_array(Ribbon.strip(path[i - 1] + lift, path[i] + lift, 0.05))
	var end := path[path.size() - 1] + lift
	for i in 16:
		var p := Vector3(cos(TAU * i / 16), 0, sin(TAU * i / 16)) * Unit.RADIUS
		var q := Vector3(cos(TAU * (i + 1) / 16), 0, sin(TAU * (i + 1) / 16)) * Unit.RADIUS
		vertices.append_array([end + p, end + q, end + q * 0.75, end + p, end + q * 0.75, end + p * 0.75])
	_path.mesh = Ribbon.mesh(vertices)


## Marks whoever the chosen spell would touch at the spot under the mouse, most often
## villagers whom it might hit by mistake.
func warn(units: Array[Unit], colour := WARNING_COLOUR, words := "Bystander") -> void:
	for unit in units:
		warnings.append(_mark_on(unit, colour, words))


## Puts a ring round someone, and perhaps a few words over it.
func mark(target: Unit, colour: Color, words := "") -> void:
	marks.append(_mark_on(target, colour, words))


func _mark_on(target: Unit, colour: Color, words: String) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = ring.mesh
	_overlay(made, colour, true)
	made.global_position = target.global_position + Vector3.UP * 0.05
	if words == "":
		return made
	var label := Label3D.new()
	label.text = words
	label.modulate = Color("ffd9a0")
	label.font = Fonts.roman
	label.font_size = 54
	label.outline_size = 16
	label.fixed_size = true
	label.pixel_size = 0.0004
	label.no_depth_test = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 0.35
	made.add_child(label)
	return made


func _overlay(node: MeshInstance3D, colour: Color, on_top := false) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = on_top
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
