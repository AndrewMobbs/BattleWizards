class_name Rubble
extends RefCounted
## What flies off scenery when it is struck, and what is left of it on the ground.

var fx: Effects


func _init(effects: Effects) -> void:
	fx = effects


## Breaks a piece of scenery into bits of whatever it was made of. They don't
## come to rest on anything in `gone`, and rubble already lying on it falls.
func debris(piece: Piece, gone: Array[RID]) -> void:
	for chunk in piece.rubble:
		chunk.reparent(fx)
		_drop(chunk, chunk.global_position + Vector3.UP * 0.3, gone)
	piece.rubble.clear()
	var at := piece.global_position + Vector3.UP * 0.8
	var look := _breakable(piece)
	if look == null:
		return
	# A length of a castle tower makes a bigger heap than a bit of wall.
	var spread := maxf(0.8, piece.reach * 0.4)
	for i in clampi(roundi(piece.reach * 5.0), 7, 24):
		var chunk := _chunk(look)
		chunk.global_position = at + Vector3(randf_range(-spread, spread), randf_range(0.2, 1.8), randf_range(-spread, spread))
		_drop(chunk, chunk.global_position + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)), gone)


## Knocks a few splinters off a piece that still stands, on the side of `caster`.
func chips(piece: Piece, struck: Vector3, caster: Vector3) -> void:
	var look := _breakable(piece)
	if look == null:
		return
	var out := caster - struck
	out.y = 0.0
	out = out.normalized()
	for i in randi_range(9, 14):
		var chunk := _chunk(look, randf_range(0.25, 0.6))
		chunk.global_position = struck + out * 0.2 + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.6), randf_range(-0.4, 0.4))
		_drop(chunk, struck + out * randf_range(0.5, 1.8) + Vector3(randf_range(-0.7, 0.7), 0.3, randf_range(-0.7, 0.7)), [])


## What a piece looks like, if there is anything in it to make rubble of.
func _breakable(piece: Piece) -> MeshInstance3D:
	for child in piece.get_children():
		if child is MeshInstance3D and not child.mesh.get_meta("broken", []).is_empty():
			return child
	return null


## A bit of whatever something is made of, in the same colours.
func _chunk(look: MeshInstance3D, size := 1.0) -> MeshInstance3D:
	var broken: PackedInt32Array = look.mesh.get_meta("broken")
	var chunk := MeshInstance3D.new()
	chunk.mesh = Masonry.chip(broken[randi() % broken.size()], randi() % Masonry.CHIPS)
	chunk.material_override = Masonry.material("scenery")
	for named: String in ["wash", "timber", "roofing", "stonework", "burnt"]:
		var shade: Variant = look.get_instance_shader_parameter(named)
		if shade != null:
			chunk.set_instance_shader_parameter(named, shade)
	chunk.scale = Vector3(randf_range(0.6, 1.3), randf_range(0.7, 1.3), randf_range(0.6, 1.3)) * size
	fx.add_child(chunk)
	return chunk


## Lets a bit of rubble fall to whatever is below `from`. It then belongs to the
## piece it lands on, to be hidden with it or fall again when it's destroyed.
func _drop(chunk: MeshInstance3D, from: Vector3, gone: Array[RID]) -> void:
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 30.0, 1, gone)
	var hit := fx.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		chunk.queue_free()
		return
	# Straight up, because out from a roof could be past its edge.
	var landing: Vector3 = hit.position + Vector3.UP * 0.05
	if hit.collider is Piece:
		hit.collider.hold(chunk)
	else:
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var lying := Basis(Quaternion(Vector3.UP, hit.normal)) \
			* Basis.from_euler(Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2)))
	var time := randf_range(0.35, 0.7)
	var tween := chunk.create_tween().set_parallel()
	tween.tween_property(chunk, "global_position", landing, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(chunk, "global_rotation", lying.get_euler(), time)
