class_name PortraitFrame
extends Control
## Ornate bust with a thick life bar. The number and any shield sit on the bar.

var _spectral := false
var _name_above := true
var _display := ""
var _hp := 1
var _max_hp := 1
var _shield := 0
var _bust := Rect2(46, 28, 158, 132)


func setup(unit_key: String, display_name: String, name_above: bool, spectral: bool = false) -> void:
	_name_above = name_above
	_spectral = spectral
	_display = display_name
	custom_minimum_size = Vector2(240, 148)
	size = custom_minimum_size
	_bust = Rect2(36, 20, 168, 84) if name_above else Rect2(36, 42, 168, 80)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var viewport := SubViewport.new()
	viewport.size = Vector2i(512, 420)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var world := Node3D.new()
	viewport.add_child(world)
	var env := WorldEnvironment.new()
	var atmosphere := Environment.new()
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color(0.04, 0.035, 0.04, 1)
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color(0.5, 0.46, 0.52)
	atmosphere.ambient_light_energy = 0.85
	env.environment = atmosphere
	world.add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-28, 18, 0)
	moon.light_color = Color(0.78, 0.8, 0.92)
	moon.light_energy = 1.4
	world.add_child(moon)
	var warm := OmniLight3D.new()
	warm.position = Vector3(0.35, 1.15, 1.3)
	warm.light_color = Color(1.0, 0.62, 0.34)
	warm.light_energy = 1.4
	warm.omni_range = 4.0
	world.add_child(warm)
	var figure := UnitAvatar.new()
	world.add_child(figure)
	figure.setup(unit_key)
	figure.rotation.y = 0.0
	var camera := Camera3D.new()
	if unit_key == "dragon":
		camera.position = Vector3(0.1, 1.3, 3.4)
	elif unit_key == "wolf" or unit_key == "spider":
		camera.position = Vector3(0.15, 0.65, 2.2)
	else:
		camera.position = Vector3(0.02, 1.2, 1.7)
	camera.fov = 30
	camera.current = true
	world.add_child(camera)
	var view := SubViewportContainer.new()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.position = _bust.position + Vector2(8, 8)
	view.size = _bust.size - Vector2(16, 16)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(viewport)
	add_child(view)
	var aim := Vector3(0, 1.05, 0)
	if unit_key == "dragon":
		aim = Vector3(0, 1.15, 0)
	elif unit_key == "wolf" or unit_key == "spider":
		aim = Vector3(0, 0.42, 0)
	camera.look_at(aim)
	queue_redraw()


func set_hp(current: int, maximum: int, shield: int = 0) -> void:
	_hp = current
	_max_hp = maxi(maximum, 1)
	_shield = shield
	queue_redraw()


func _draw() -> void:
	var frame := _bust.grow(8)
	draw_rect(frame, Color(0.07, 0.045, 0.035, 0.96))
	var rim := Color(0.62, 0.85, 0.95) if _spectral else Color(0.62, 0.46, 0.26)
	draw_rect(frame, rim, false, 3.0)
	draw_rect(frame.grow(-5), Color(0.32, 0.22, 0.14), false, 1.5)
	for corner in [frame.position, frame.position + Vector2(frame.size.x, 0), frame.position + Vector2(0, frame.size.y), frame.end]:
		draw_circle(corner, 4.5, Color(0.78, 0.62, 0.36))
	var font := GrimUI.title_font()
	var name_y := 1.0 if _name_above else size.y - 20.0
	draw_string(font, Vector2(0, name_y + 15), _display, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.93, 0.86, 0.72))
	var bar := Rect2(8, size.y - 34, size.x - 16, 30) if _name_above else Rect2(8, 4, size.x - 16, 30)
	draw_rect(bar.grow(3), Color(0.08, 0.05, 0.04, 0.95))
	draw_rect(bar, Color(0.12, 0.06, 0.05))
	var ratio := clampf(float(_hp) / float(_max_hp), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), GrimUI.HP)
	if _shield > 0:
		var guard := clampf(float(_shield) / float(_max_hp), 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * guard, bar.size.y)), Color(GrimUI.SHIELD.r, GrimUI.SHIELD.g, GrimUI.SHIELD.b, 0.55))
	draw_rect(bar, Color(0.85, 0.72, 0.48), false, 2.0)
	var life := "%d / %d" % [_hp, _max_hp]
	if _shield > 0:
		life += "    %d" % _shield
	draw_string(font, bar.position + Vector2(0, 22), life, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 18, Color(0.98, 0.94, 0.88))
