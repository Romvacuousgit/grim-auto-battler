extends Node3D
## The side-on lane: a 3D road with foreground and background dressing.
## vista "menu" frames a quiet establishing shot. vista "battle" frames the duel.

@export var vista: String = "battle"

var camera: Camera3D
var actors: Node3D
var _menu_base := Vector3.ZERO
var _time := 0.0

const KIT := "res://assets/models/kenney_graveyard/"


func _ready() -> void:
	_build_world()
	if vista == "menu":
		_dress_menu()


func _process(delta: float) -> void:
	if vista != "menu" or camera == null:
		return
	_time += delta
	camera.position.x = _menu_base.x + sin(_time * 0.13) * 0.22


func _build_world() -> void:
	var env := WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color(0.012, 0.013, 0.018)
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(0.16, 0.18, 0.22)
	world.ambient_light_energy = 0.42
	world.tonemap_mode = Environment.TONE_MAP_FILMIC
	world.tonemap_exposure = 0.92
	world.adjustment_enabled = true
	world.adjustment_brightness = 0.96
	world.adjustment_contrast = 1.14
	world.adjustment_saturation = 0.58
	world.fog_enabled = true
	world.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	world.fog_density = 0.028
	world.fog_light_color = Color(0.05, 0.055, 0.07)
	world.fog_aerial_perspective = 0.55
	world.glow_enabled = true
	world.glow_intensity = 0.45
	world.glow_bloom = 0.12
	world.glow_hdr_threshold = 0.85
	world.ssao_enabled = true
	world.ssao_radius = 1.4
	world.ssao_intensity = 1.1
	env.environment = world
	add_child(env)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, -28, 0)
	moon.light_color = Color(0.62, 0.7, 0.82)
	moon.light_energy = 0.85
	moon.shadow_enabled = true
	moon.shadow_opacity = 0.7
	add_child(moon)

	_ground()
	_dressing()

	actors = Node3D.new()
	actors.name = "Actors"
	add_child(actors)

	camera = Camera3D.new()
	camera.fov = 34.0
	if vista == "menu":
		camera.position = Vector3(-0.4, 1.7, 7.4)
		camera.look_at(Vector3(1.1, 1.05, -0.6))
		_menu_base = camera.position
	else:
		camera.position = Vector3(1.35, 1.72, 8.1)
		camera.look_at(Vector3(1.35, 1.12, 0.0))
	camera.current = true
	add_child(camera)


func _ground() -> void:
	var earth := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(28, 0.3, 18)
	earth.mesh = slab
	earth.position = Vector3(1.2, -0.16, -0.4)
	earth.material_override = _mat(Color(0.07, 0.065, 0.06), 1.0)
	add_child(earth)

	var path := MeshInstance3D.new()
	var strip := BoxMesh.new()
	strip.size = Vector3(18, 0.08, 2.6)
	path.mesh = strip
	path.position = Vector3(1.4, 0.0, 0.0)
	path.material_override = _mat(Color(0.11, 0.1, 0.09), 0.96)
	add_child(path)


func _dressing() -> void:
	var props := [
		["pine.glb", Vector3(-5.2, 0, -4.6), 0.4, 1.55],
		["pine-crooked.glb", Vector3(-1.4, 0, -5.2), 1.1, 1.45],
		["pine.glb", Vector3(3.4, 0, -4.8), 2.4, 1.7],
		["pine-crooked.glb", Vector3(6.8, 0, -4.2), -0.6, 1.35],
		["crypt.glb", Vector3(-6.6, 0, -2.8), 0.5, 1.8],
		["column-large.glb", Vector3(6.4, 0, -2.6), 0.2, 1.55],
		["gravestone-cross.glb", Vector3(-3.2, 0, -2.5), 0.15, 1.7],
		["gravestone-round.glb", Vector3(-1.6, 0, -2.35), -0.2, 1.65],
		["gravestone-bevel.glb", Vector3(0.6, 0, -2.55), 0.4, 1.6],
		["gravestone-broken.glb", Vector3(2.6, 0, -2.4), 0.8, 1.6],
		["coffin.glb", Vector3(4.8, 0, -2.15), 0.3, 1.45],
		["stone-wall.glb", Vector3(8.2, 0, -1.8), 1.57, 1.5],
		["trunk.glb", Vector3(-4.4, 0, -1.7), 1.2, 1.4],
		["pillar-obelisk.glb", Vector3(-7.2, 0, -1.4), 0.0, 1.5],
		["iron-fence.glb", Vector3(-3.6, 0, 2.55), 0.08, 1.65],
		["iron-fence-damaged.glb", Vector3(3.8, 0, 2.65), -0.05, 1.6],
		["rocks-tall.glb", Vector3(-5.3, 0, 2.15), 0.6, 1.7],
		["rocks.glb", Vector3(5.6, 0, 2.05), 0.2, 1.8],
		["fence.glb", Vector3(1.2, 0, -3.3), 0.2, 1.5],
		["candle.glb", Vector3(-2.5, 0, -2.2), 0.0, 1.4],
		["lantern-candle.glb", Vector3(3.3, 0.55, -2.15), 0.4, 1.3],
	]
	for entry in props:
		_prop(str(entry[0]), entry[1], float(entry[2]), float(entry[3]))
	_brazier(Vector3(-2.15, 0, 1.15))
	_brazier(Vector3(4.55, 0, 1.05))
	for x in range(-4, 8):
		_prop("road.glb", Vector3(float(x) * 1.15, 0.02, 0.0), 0.0, 1.85)


func _dress_menu() -> void:
	var mage := UnitAvatar.new()
	mage.name = "MenuMage"
	actors.add_child(mage)
	mage.setup("mage")
	mage.position = Vector3(-0.15, 0.04, 0.0)
	mage.face_right()
	var watcher := UnitAvatar.new()
	watcher.name = "MenuWatcher"
	actors.add_child(watcher)
	watcher.setup("skeleton")
	watcher.position = Vector3(4.4, 0.04, -0.35)
	watcher.face_left()


func _brazier(at: Vector3) -> void:
	_prop("fire-basket.glb", at, 0.4, 1.8)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 0.55, 0)
	light.light_color = Color(1.0, 0.55, 0.28)
	light.light_energy = 2.4
	light.omni_range = 5.5
	light.shadow_enabled = false
	add_child(light)
	var motes := CPUParticles3D.new()
	motes.position = at + Vector3(0, 0.35, 0)
	motes.amount = 14
	motes.lifetime = 1.3
	motes.explosiveness = 0.0
	motes.direction = Vector3(0, 1, 0)
	motes.spread = 16
	motes.gravity = Vector3(0, 0.35, 0)
	motes.initial_velocity_min = 0.25
	motes.initial_velocity_max = 0.7
	motes.scale_amount_min = 0.04
	motes.scale_amount_max = 0.09
	var quad := QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.62, 0.28, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.15)
	mat.emission_energy_multiplier = 2.0
	quad.material = mat
	motes.mesh = quad
	add_child(motes)


func _prop(file_name: String, at: Vector3, yaw: float, prop_scale: float) -> void:
	var packed: PackedScene = load(KIT + file_name)
	if packed == null:
		return
	var node := packed.instantiate() as Node3D
	node.position = at
	node.rotation.y = yaw
	node.scale = Vector3.ONE * prop_scale
	add_child(node)


func _mat(color: Color, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = 0.0
	return mat
