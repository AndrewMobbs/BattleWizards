class_name Crow
extends RefCounted
## Builds the Augur's crows. They face -z, and the shader moves their wings.

const PLUMAGE := Color(0.022, 0.023, 0.03)
const BEAK := Color(0.05, 0.048, 0.045)
## Cross sections from the tip of the beak to the rump: how far back, how wide,
## how deep and how high.
const BODY: Array[Vector4] = [
	Vector4(-0.300, 0.002, 0.002, 0.004), Vector4(-0.262, 0.010, 0.013, 0.010), Vector4(-0.236, 0.015, 0.019, 0.013),
	Vector4(-0.230, 0.024, 0.026, 0.015), Vector4(-0.200, 0.036, 0.037, 0.019), Vector4(-0.165, 0.036, 0.038, 0.015),
	Vector4(-0.120, 0.043, 0.043, 0.006), Vector4(-0.050, 0.058, 0.055, 0.000), Vector4(0.040, 0.056, 0.052, 0.000),
	Vector4(0.120, 0.038, 0.034, 0.006), Vector4(0.190, 0.018, 0.012, 0.010)]
const SIDES := 10

static var _mesh: ArrayMesh
static var _material: ShaderMaterial


static func create() -> MeshInstance3D:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/crow.gdshader")
	var crow := MeshInstance3D.new()
	crow.mesh = shape()
	crow.material_override = _material
	crow.set_instance_shader_parameter("phase", randf() * 10.0)
	return crow


## The mesh alone, for a bird of another colour.
static func shape() -> ArrayMesh:
	if _mesh == null:
		_mesh = _build()
	return _mesh


static func _build() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_body(tool)
	# Tail feathers, fanned out and overlapping.
	for i in 7:
		var turn := (i - 3) * 0.13
		var length := 0.235 - absf(i - 3) * 0.012
		_feather(tool, Vector3((i - 3) * 0.006, 0.012 - absf(i - 3) * 0.002, 0.14), Vector3(sin(turn), 0, cos(turn)), length, 0.021, 0.0)
	for side: float in [-1.0, 1.0]:
		_wing(tool, side)
	return tool.commit()


static func _body(tool: SurfaceTool) -> void:
	for i in BODY.size() - 1:
		for s in SIDES:
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ring := BODY[i + step.x]
				var turn := TAU * (s + step.y) / SIDES
				corners.append(Vector3(cos(turn) * ring.y, sin(turn) * ring.z + ring.w, ring.x))
				normals.append(Vector3(cos(turn) / maxf(ring.y, 0.01), sin(turn) / maxf(ring.z, 0.01), 0).normalized())
			for c: int in [0, 1, 2, 0, 2, 3]:
				tool.set_color(BEAK if i < 2 else PLUMAGE)
				tool.set_uv(Vector2.ZERO)
				tool.set_normal(normals[c])
				tool.add_vertex(corners[c])


## An arm covered in small feathers, flight feathers behind it, and long
## separate fingers at the tip.
static func _wing(tool: SurfaceTool, side: float) -> void:
	# Leading and trailing edges of the arm and hand, from the body outwards.
	var front: Array[Vector2] = [Vector2(0.03, -0.095), Vector2(0.14, -0.125), Vector2(0.25, -0.155), Vector2(0.33, -0.165), Vector2(0.41, -0.145), Vector2(0.46, -0.115)]
	var back: Array[Vector2] = [Vector2(0.03, 0.055), Vector2(0.14, 0.03), Vector2(0.25, 0.0), Vector2(0.33, -0.03), Vector2(0.41, -0.07), Vector2(0.46, -0.105)]
	for i in front.size() - 1:
		_quad(tool, side, [front[i], front[i + 1], back[i + 1], back[i]], 0.004)
	for i in 9:
		var share := i / 8.0
		var root := Vector3(side * lerpf(0.05, 0.31, share), 0.001 * i, lerpf(0.0, -0.06, share))
		var lean := lerpf(0.02, 0.35, share)
		_feather(tool, root, Vector3(side * sin(lean), 0, cos(lean)), lerpf(0.13, 0.19, share), 0.026, 1.0)
	for i in 7:
		var share := i / 6.0
		var root := Vector3(side * lerpf(0.33, 0.44, share), 0.002 + 0.0015 * i, lerpf(-0.07, -0.12, share))
		var lean := lerpf(0.5, 1.42, share)
		_feather(tool, root, Vector3(side * sin(lean), 0, cos(lean)), 0.21 + 0.09 * sin(share * 2.6), 0.017, 1.0)


static func _quad(tool: SurfaceTool, side: float, at: Array[Vector2], height: float) -> void:
	for c: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(PLUMAGE)
		tool.set_uv(Vector2(1, 0))
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(at[c].x * side, height, at[c].y))


## A flat feather with a rounded tip.
static func _feather(tool: SurfaceTool, root: Vector3, along: Vector3, length: float, half: float, wing: float) -> void:
	var across := along.cross(Vector3.UP)
	var outline: Array[Vector3] = []
	for p: Vector2 in [Vector2(0, -0.7), Vector2(0.55, -1.0), Vector2(0.88, -0.75), Vector2(1.0, 0.0), Vector2(0.88, 0.75), Vector2(0.55, 1.0), Vector2(0, 0.7)]:
		outline.append(root + along * length * p.x + across * half * p.y)
	for i in range(1, outline.size() - 1):
		for p: Vector3 in [outline[0], outline[i], outline[i + 1]]:
			tool.set_color(PLUMAGE * (1.0 if wing == 0.0 else 1.25))
			tool.set_uv(Vector2(wing, 0))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(p)


## One crow wheeling about somebody's head, and diving at it.
class Mobber:
	var view := Crow.create()
	var way_out: Vector3
	var _spin: float
	var _phase: float
	var _last := Vector3.INF


	func _init(i: int) -> void:
		_phase = i * 2.4
		_spin = (1.0 if i % 3 else -1.0) * randf_range(3.2, 4.6)
		way_out = Vector3(cos(_phase), randf_range(0.7, 1.3), sin(_phase))
		view.scale = Vector3.ONE * randf_range(0.85, 1.05)
		view.set_instance_shader_parameter("frenzy", 1.0)


	## Where it is around the target's feet.
	func place(time: float) -> Vector3:
		var turn := _phase + time * _spin
		var out := 0.95 + 0.35 * sin(time * 2.7 + _phase * 1.7)
		return Vector3(cos(turn) * out, 1.95 + 0.5 * sin(time * 3.1 + _phase), sin(turn) * out)


	## Moves it, facing the way it goes and leaning into the turn.
	func fly_to(at: Vector3) -> void:
		var along := at - _last
		view.position = at
		if _last != Vector3.INF and along.length() > 0.001 and absf(along.normalized().y) < 0.98:
			view.basis = Basis.looking_at(along) * Basis(Vector3.BACK, -0.5 * signf(_spin)) * Basis.from_scale(view.scale)
		_last = at
