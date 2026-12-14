class_name PortraitFrame
extends Control
## Bust portrait rendered from the unit's 3D model, in a dark ornate frame.

var _bar: ColorRect
var _fill: ColorRect
var _name: Label


func setup(unit_key: String, display_name: String, name_above: bool) -> void:
	custom_minimum_size = Vector2(150, 196)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var viewport := SubViewport.new()
	viewport.size = Vector2i(480, 520)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var world := Node3D.new()
	viewport.add_child(world)
	var env := WorldEnvironment.new()
	var atmosphere := Environment.new()
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color(0.05, 0.05, 0.07, 0)
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color(0.45, 0.42, 0.5)
	atmosphere.ambient_light_energy = 0.8
	env.environment = atmosphere
	world.add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-30, 20, 0)
	moon.light_color = Color(0.75, 0.78, 0.9)
	moon.light_energy = 1.3
	world.add_child(moon)
	var warm := OmniLight3D.new()
	warm.position = Vector3(0.4, 1.2, 1.2)
	warm.light_color = Color(1.0, 0.62, 0.35)
	warm.light_energy = 1.2
	warm.omni_range = 4.0
	world.add_child(warm)
	var figure := UnitAvatar.new()
	world.add_child(figure)
	figure.setup(unit_key)
	figure.rotation.y = 0.0
	var camera := Camera3D.new()
	if unit_key == "dragon":
		camera.position = Vector3(0.15, 1.35, 3.6)
	elif unit_key == "wolf" or unit_key == "spider":
		camera.position = Vector3(0.2, 0.7, 2.4)
	else:
		camera.position = Vector3(0.05, 1.25, 1.85)
	camera.fov = 32
	camera.current = true
	world.add_child(camera)
	var view := SubViewportContainer.new()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.position = Vector2(14, 28 if name_above else 14)
	view.size = Vector2(122, 136)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(viewport)
	add_child(view)
	var aim := Vector3(0, 1.05, 0)
	if unit_key == "dragon":
		aim = Vector3(0, 1.2, 0)
	elif unit_key == "wolf" or unit_key == "spider":
		aim = Vector3(0, 0.45, 0)
	camera.look_at(aim)
	_name = GrimUI.label(display_name, 14, GrimUI.title_font(), Color(0.9, 0.82, 0.68))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.position = Vector2(0, 0 if name_above else 172)
	_name.size = Vector2(150, 20)
	add_child(_name)
	_bar = ColorRect.new()
	_bar.color = Color(0.08, 0.05, 0.04, 0.9)
	_bar.position = Vector2(10, 176 if name_above else 4)
	_bar.size = Vector2(130, 10)
	add_child(_bar)
	_fill = ColorRect.new()
	_fill.color = Color(0.62, 0.16, 0.12)
	_fill.position = _bar.position
	_fill.size = _bar.size
	add_child(_fill)


func set_hp(current: int, maximum: int) -> void:
	var ratio := clampf(float(current) / float(maxi(maximum, 1)), 0.0, 1.0)
	_fill.size.x = _bar.size.x * ratio


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.045, 0.035, 0.92))
	draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color(0.55, 0.4, 0.22), false, 2.0)
	draw_rect(Rect2(Vector2(7, 7), size - Vector2(14, 14)), Color(0.25, 0.16, 0.1), false, 1.0)
