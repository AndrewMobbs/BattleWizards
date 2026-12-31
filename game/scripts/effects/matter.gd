class_name Matter
extends RefCounted
## What the things that fly about are made of. Each is made once and kept.

## The variables of a StandardMaterial3D.
const KINDS := {
	"stone": {"vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true, "roughness": 0.35, "cull_mode": BaseMaterial3D.CULL_DISABLED},
	"wood": {"vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true, "roughness": 0.8, "cull_mode": BaseMaterial3D.CULL_DISABLED},
	"brine": {"albedo_color": Color(0.70, 0.82, 0.83, 0.75), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.05},
	"venom": {"albedo_color": Color(0.38, 0.42, 0.10, 0.85), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.05},
	"down": {
		"albedo_color": Color(0.86, 0.88, 0.90), "cull_mode": BaseMaterial3D.CULL_DISABLED,
		"emission_enabled": true, "emission": Color(0.5, 0.6, 0.7), "emission_energy_multiplier": 0.35,
	},
	# Dead leaves and grass.
	"leaf": {"albedo_color": Color(0.40, 0.33, 0.15), "cull_mode": BaseMaterial3D.CULL_DISABLED},
	"spark": {"albedo_color": Color("ffc56b"), "emission_enabled": true, "emission": Color("ffc56b"), "emission_energy_multiplier": 5.0},
	"mote": {"albedo_color": Color(1.0, 0.80, 0.42), "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED},
	"splinter": {"albedo_color": Color("d8b27c"), "roughness": 0.8},
	"gore": {"albedo_color": Color(0.30, 0.012, 0.012), "roughness": 0.25},
}

static var _made: Dictionary[String, Material] = {}
static var _turbulence: ImageTexture3D


static func of(kind: String) -> StandardMaterial3D:
	if kind not in _made:
		var material := StandardMaterial3D.new()
		for what: String in KINDS[kind]:
			material.set(what, KINDS[kind][what])
		_made[kind] = material
	return _made[kind]


## A shader's material. Those that move by a uniform need one of their `own` each.
static func shaded(named: String, own := false) -> ShaderMaterial:
	if named not in _made:
		var made := ShaderMaterial.new()
		made.shader = load("res://shaders/%s.gdshader" % named)
		made.set_shader_parameter("turbulence", eddies())
		_made[named] = made
	return _made[named].duplicate() if own else _made[named]


## Everything made so far, for whoever keeps it ready.
static func kept() -> Array[Material]:
	return _made.values()


static func glow(colour: Color, energy := 3.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = energy
	return material


static func smoke() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.40, 0.36, 0.32, 0.5)
	material.albedo_texture = soft_spot(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.render_priority = 1
	return material


## Of one colour, whatever the light.
static func plain(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if colour.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


## Round, and thinner towards the edge.
static func soft_spot(colour: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, colour)
	gradient.set_color(1, Color(colour, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


## Smooth noise in three dimensions that repeats without a seam. Made once.
static func eddies() -> ImageTexture3D:
	if _turbulence == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.07
		noise.fractal_octaves = 3
		var layers := noise.get_seamless_image_3d(48, 48, 48)
		_turbulence = ImageTexture3D.new()
		_turbulence.create(layers[0].get_format(), 48, 48, 48, false, layers)
	return _turbulence
