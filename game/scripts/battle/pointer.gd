class_name Pointer
extends RefCounted
## Finds what the player is pointing at.

var battle: Battle


func _init(for_battle: Battle) -> void:
	battle = for_battle


## What is under the mouse, ignoring floors and walls hidden from view: a point, and
## the unit or the door that is there.
func pick(screen: Vector2) -> Dictionary:
	var from := battle.rig.camera.project_ray_origin(screen)
	var ray := PhysicsRayQueryParameters3D.create(from, from + battle.rig.camera.project_ray_normal(screen) * 150.0, 3)
	# Someone whom only the birds can see can be pointed at through a roof or wall.
	if battle.ability == "" or not Abilities.is_at(battle.selected.ability(battle.ability), Abilities.At.GROUND):
		var people := PhysicsRayQueryParameters3D.create(from, ray.to, 2)
		var found := battle.get_world_3d().direct_space_state.intersect_ray(people)
		if not found.is_empty() and found.collider is Unit and found.collider.ghostly:
			return {"unit": found.collider, "point": found.collider.global_position}
	var skip: Array[RID] = []
	var nearest := INF
	var result := {}
	for i in 40:
		var hit := battle.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or from.distance_to(hit.position) > nearest:
			break
		if not (hit.collider is Piece and hit.collider.hidden_by_cutaway) and not (hit.collider is Unit and not hit.collider.visible):
			var at := _where_drawn(hit, from, ray.to)
			if at != Vector3.INF and from.distance_to(at) < nearest:
				nearest = from.distance_to(at)
				result = {"point": hit.collider.building.meant_by(at) if hit.collider is Piece and hit.collider.building else at}
				if hit.collider is Door:
					result["door"] = hit.collider
				if hit.collider is Unit:
					result = {"unit": hit.collider, "point": hit.collider.global_position}
		skip.append(hit.rid)
		ray.exclude = skip
	var door := battle.siege.door_named_at(screen) if battle.ability == "" and "unit" not in result else null
	return {"door": door, "point": door.global_position} if door else result


## Where a line that runs into something meets what is drawn of it, or INF. What
## stops arrows is simpler than what is seen: the arch over a gateway is one
## block, but people stand in plain view beneath it.
func _where_drawn(hit: Dictionary, from: Vector3, to: Vector3) -> Vector3:
	if not hit.collider is Piece:
		return hit.position
	var nearest := Vector3.INF
	var looks := false
	if hit.collider.building and hit.collider.building.opened:
		return _where_open(hit.collider, from, to)
	for look in hit.collider.get_children():
		if look is MeshInstance3D and look.mesh is ArrayMesh:
			looks = true
			var there: Transform3D = look.global_transform
			var met: Dictionary = look.mesh.generate_triangle_mesh().intersect_segment(there.affine_inverse() * from, there.affine_inverse() * to)
			if not met.is_empty():
				var at: Vector3 = there * met.position
				if nearest == Vector3.INF or from.distance_to(at) < from.distance_to(nearest):
					nearest = at
	# Close enough to the block: people walk on that, not on what is drawn.
	if not looks or nearest != Vector3.INF and nearest.distance_to(hit.position) < 0.5:
		return hit.position
	return nearest


## The same for a building that is open to view: the first thing in the way that
## hasn't been left out, and the step that it belongs to.
func _where_open(piece: Piece, from: Vector3, to: Vector3) -> Vector3:
	var way := from.direction_to(to)
	for look in piece.get_children():
		if not (look is MeshInstance3D and look.mesh is ArrayMesh):
			continue
		var back: Transform3D = look.global_transform.affine_inverse()
		var solid: TriangleMesh = look.mesh.generate_triangle_mesh()
		var start := from
		for i in 60:
			var met := solid.intersect_segment(back * start, back * to)
			if met.is_empty():
				break
			var at: Vector3 = look.global_transform * met.position
			if not piece.building.is_cut(at):
				return at
			start = at + way * 0.02
	return Vector3.INF
