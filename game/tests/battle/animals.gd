extends BattleTest
## Farm animals and wild ones: where they are, and what they make of a battle.


func _farm(land: String, seed: int) -> Hundred:
	if land not in ["lowland", "forest"]:
		return Hundred.outland("Village", land, seed)
	var farm := Hundred.create("Farm", Hundred.Kind.FARM, seed)
	farm.style = land
	return farm


## Goes to the first wild place that has a kind of animal in it.
func _find(kind: String) -> Animal:
	for seed in 60:
		var wild := Hundred.create("Wild", Hundred.Kind.WILD, seed)
		wild.style = "forest"
		var map := wild.make_map()
		tree.root.add_child(map)
		map.build()
		var found := map.animals.any(func(animal: Animal) -> bool: return animal.kind == kind)
		map.free()
		if found:
			await go_to(wild)
			return battle.map.animals.filter(func(animal: Animal) -> bool: return animal.kind == kind)[0]
	return null


func test_animals_suit_the_land() -> void:
	for land: String in Livestock.FARMS:
		var stocked := 0
		for seed in 8:
			var map := _farm(land, seed + 30).make_map() as CountryMap
			tree.root.add_child(map)
			map.build()
			var strange := map.animals.filter(func(animal: Animal) -> bool: return animal.kind != "cock" and animal.kind not in Livestock.FARMS[land])
			check(strange.is_empty(), "only what lives in the %s" % land)
			check(map.animals.size() <= 13, "and never a crowd: %d" % map.animals.size())
			check(map.animals.all(func(animal: Animal) -> bool: return map.building_at(animal.global_position) == null and map.how_far_inland(animal.global_position) > 0.0), "none of them indoors or in the sea")
			stocked += int(not map.animals.is_empty())
			map.free()
		check(stocked >= 5, "most farms in the %s have some: %d of 8" % [land, stocked])


func test_farm_animals_are_only_scenery() -> void:
	for seed in 40:
		var farm := _farm("lowland", seed)
		var map := farm.make_map()
		tree.root.add_child(map)
		map.build()
		var has_cow := map.animals.any(func(animal: Animal) -> bool: return animal.kind == "cow")
		map.free()
		if has_cow:
			await go_to(farm)
			break
	var cow: Animal = battle.map.animals.filter(func(animal: Animal) -> bool: return animal.kind == "cow")[0]
	var stand := cow.get_parent() as Piece
	check(stand.called == "cow" and stand.unbreakable, "a cow blocks the way")
	var before := cow.global_position
	await cast_at("fireball", before + Vector3(1.5, 0, 0))
	check(is_instance_valid(cow) and stand in battle.map.pieces and cow.global_position == before, "and a fireball only startles it")


func test_wild_animals_run() -> void:
	var stag := await _find("hind")
	var before := stag.global_position
	battle.map.disturb(before + Vector3(30, 0, 0))
	check(not stag.is_processing(), "nobody is near enough to matter")
	battle.map.disturb(before + Vector3(0, 0, 6))
	check(stag.is_processing(), "but it runs from someone near it")
	for i in 900:
		stag._process(1.0 / 30.0)
		if stag.gone:
			break
	check(stag.gone and not stag.visible, "right off the map")


func test_hidden_enemies_disturb_nothing() -> void:
	var hind := await _find("hind")
	var foe := lone_foe()
	foe.spotted = false
	await place(foe, hind.global_position + Vector3(3, 0, 0))
	await battle.walking.along(foe, PackedVector3Array([foe.global_position, foe.global_position + Vector3(0.4, 0, 0)]))
	check(not foe.spotted and not hind.is_processing(), "an animal doesn't give away someone unseen")


func test_bears_stand_first() -> void:
	var bear := await _find("bear")
	var before := bear.global_position
	battle.map.startle(before + Vector3(0, 0, 9), 8.0)
	bear._process(1.0)
	check(bear.global_position == before and bear._player.current_animation == "start", "a bear rises to look at the noise")
	for i in 90:
		bear._process(1.0 / 30.0)
	check(bear.global_position.distance_to(before) > 1.0, "and then makes off")


func test_fowls_scatter() -> void:
	for seed in range(3, 30):
		await go_to(_farm("lowland", seed))
		if battle.map.animals.any(func(animal: Animal) -> bool: return animal.kind == "hen"):
			break
	var hen: Animal = battle.map.animals.filter(func(animal: Animal) -> bool: return animal.kind == "hen")[0]
	var before := hen.global_position
	hen.notice(before + Vector3(0.8, 0, 0))
	for i in 120:
		hen._process(1.0 / 30.0)
	var gone := flat_gap(hen.global_position, before)
	check(gone > 0.9 and gone < 7.0 and not hen.gone, "a hen runs a little way and stops: %.1f m" % gone)
	check(absf(hen.global_position.y - battle.map.surface_height(hen.global_position)) < 0.05, "on the ground")
