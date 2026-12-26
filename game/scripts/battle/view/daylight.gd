class_name Daylight
extends Node3D
## The sun, the sky and the mist over a map.


func _init(map: BattleMap) -> void:
	# Low, warm sun against a cool, clouded sky, so that shapes stand out and gold and silk catch the light.
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.72, 0.7, 0)
	sun.light_color = Color("ffdfb0")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	var look := ProceduralSkyMaterial.new()
	look.sky_top_color = Color("6f8199")
	look.sky_horizon_color = Color("c9c3b4")
	look.ground_bottom_color = Color("3a352c")
	look.ground_horizon_color = Color("8a8272")
	var sky := Sky.new()
	sky.sky_material = look
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("5c6670")
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.7
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.4
	if map.gloomy:
		# A low, cold light through mist, with the lit windows showing up against it.
		sun.rotation = Vector3(-0.50, 0.85, 0)
		sun.light_color = Color("c9cfe0")
		sun.light_energy = 1.15
		look.sky_top_color = Color("4a5058")
		look.sky_horizon_color = Color("8d948c")
		look.ground_horizon_color = Color("555a52")
		environment.background_color = Color("434a4b")
		environment.fog_enabled = true
		environment.fog_light_color = Color("4b5350")
		environment.fog_density = 0.0028
		environment.fog_height = -2.5
		environment.fog_height_density = 0.10
	if map.sky:
		sun.rotation.x = map.sky["tilt"]
		sun.light_color = map.sky["sun"]
		sun.light_energy = map.sky["energy"]
		look.sky_top_color = map.sky["top"]
		look.sky_horizon_color = map.sky["horizon"]
		environment.background_color = map.sky["back"]
		environment.fog_enabled = true
		environment.fog_light_color = map.sky["mist"]
		environment.fog_light_energy = 0.7
		environment.fog_density = map.sky["thick"]
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
