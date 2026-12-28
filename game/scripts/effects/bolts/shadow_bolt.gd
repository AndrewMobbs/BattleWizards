class_name ShadowBolt
extends Bolt
## The Warlock's: the shadow that they don't cast, reaching out over the ground.


func loose(_from: Vector3, to: Vector3, feet: Vector3, hit: bool, _lifted: float, _way: PackedVector3Array) -> void:
	const WIDE := 0.8
	const BEYOND := 1.0
	var flat := (to - feet) * Vector3(1, 0, 1)
	var distance := maxf(flat.length(), 0.5)
	var way := flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var beside := way.cross(Vector3.UP)
	var parts := clampi(ceili((distance + BEYOND) / 0.3), 6, 90)
	var rows := []
	for i in parts + 1:
		var along := (distance + BEYOND) * i / parts
		# From the height of the straight line between them, so that it keeps to
		# their floor and goes over whatever lies in between.
		var from := feet + way * along
		from.y = lerpf(feet.y + Senses.EYE, to.y, minf(along / distance, 1.0))
		var row := []
		for k in 5:
			var side := (k / 4.0 - 0.5) * 2.0 * WIDE
			row.append([ground(from + beside * side, 1.0) + Vector3.UP * 0.04, Vector2(along, side)])
		rows.append(row)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in parts:
		for k in 4:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var corner: Array = rows[i + c.x][k + c.y]
				tool.set_uv(corner[1])
				tool.add_vertex(corner[0])
	var strip := MeshInstance3D.new()
	strip.mesh = tool.commit()
	var material := Matter.shaded("bolt_shadow", true)
	strip.material_override = material
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolts.add_child(strip)
	material.set_shader_parameter("tail", -2.0)
	var tween := strip.create_tween()
	tween.tween_method(func(head: float) -> void: material.set_shader_parameter("head", head), 0.0, distance - 0.12, flight_time(feet, to, 17.0) + 0.12) \
			.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await tween.finished
	# It closes on them, then draws back in along its own length.
	var after := strip.create_tween()
	after.tween_method(func(grip: float) -> void: material.set_shader_parameter("grip", grip), 0.0, 1.0 if hit else 0.35, 0.16)
	after.tween_interval(0.12)
	after.tween_method(func(tail: float) -> void: material.set_shader_parameter("tail", tail), 0.0, distance + BEYOND, 0.5)
	after.parallel().tween_method(func(fade: float) -> void: material.set_shader_parameter("fade", fade), 1.0, 0.0, 0.5).set_ease(Tween.EASE_IN)
	after.tween_callback(strip.queue_free)
	if hit:
		var floor_there := ground(to)
		for i in 3:
			puff(floor_there + Vector3.UP * (0.25 + i * 0.4), Color(0.012, 0.006, 0.02, 0.55), 6, 0.55 - i * 0.08, 0.35, 0.85 + i * 0.1, 1.6)
