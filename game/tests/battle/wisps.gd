extends TestCase
## The model of the will-o'-the-wisp. There is no spell that calls one up yet.


func _light(wisp: Wisp) -> float:
	return (wisp.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D).light_energy


func test_a_small_child_of_flame() -> void:
	var wisp := Wisp.new()
	tree.root.add_child(wisp)
	await tree.process_frame
	var box := wisp.body.global_transform * wisp.body.get_aabb()
	check(box.size.y > 0.9 and box.size.y < 1.4, "it is as tall as a child, %.2f m with its hood" % box.size.y)
	check(box.position.y > 0.05, "and hangs clear of the ground, by %.2f m" % box.position.y)
	check(wisp.can("idle") and wisp.can("beckon"), "it hovers and beckons")
	check(_light(wisp) > 0.5, "and lights what is round it")
	wisp.free()


func test_it_goes_out() -> void:
	var wisp := Wisp.new()
	tree.root.add_child(wisp)
	await tree.create_timer(wisp.go_out() + 0.2).timeout
	# The light follows in the frame after, and process_frame comes at the start of one.
	for i in 2:
		await tree.process_frame
	check(wisp.body.get_instance_shader_parameter("gone") == 1.0, "nothing is left of it")
	check(is_zero_approx(_light(wisp)), "nor of its light")
	wisp.free()
