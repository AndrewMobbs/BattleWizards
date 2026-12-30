class_name Studio
extends SubViewport
## Where wizards stand to have their portraits taken, for the character sheets and for
## the playing cards. Nothing is behind them, so that a painted picture can be.

## How far they are turned from the viewer.
const TURNED := 0.35

## What they stand on, which can be turned round.
var stand := Node3D.new()
var _camera := Camera3D.new()
var _shown := ""


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	add_child(_camera)
	frame(24.0, 1.02)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color(0, 0, 0, 0)
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("cfc6b4")
	surroundings.environment.ambient_light_energy = 0.75
	surroundings.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(surroundings)
	for lamp: Array in [[Vector3(-0.6, 0.7, 0), Color("ffe2b8"), 1.9], [Vector3(-0.3, -2.4, 0), Color("a9bbd6"), 1.1]]:
		var light := DirectionalLight3D.new()
		light.rotation = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		add_child(light)
	add_child(stand)


## How much is in the picture: an angle in degrees, and the height that is in the middle.
func frame(angle: float, middle: float) -> void:
	_camera.fov = angle
	_camera.look_at_from_position(Vector3(0, middle + 0.18, 5.4), Vector3(0, middle, 0))


## Has a wizard stand there, with what they carry.
func pose(who: Wizard) -> void:
	var gear: Dictionary = Items.of(who.worn["offhand"]) if "offhand" in who.worn else {}
	var now := "%s %s %s" % [who.look, who.held(), gear.get("wear", "")]
	if now == _shown:
		return
	clear()
	_shown = now
	var figure := Figure.new()
	stand.add_child(figure)
	figure.setup(who.look, Color.WHITE, "", -1, who.held())
	if "wear" in gear:
		figure.wear(gear["wear"])
	figure.rotation.y = PI
	stand.rotation.y = TURNED


func clear() -> void:
	_shown = ""
	Trim.clear(stand)
