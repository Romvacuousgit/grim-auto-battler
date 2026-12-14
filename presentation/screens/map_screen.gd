extends Node

const ROW_GAP := 112.0
var _preview: Panel
var _preview_text: RichTextLabel
var _preview_face: TextureRect
const LEFT := 200.0
const RIGHT_PAD := 48.0
const BOTTOM := 90.0

var _scroll: ScrollContainer
var _sheet: Control
var _nodes: Dictionary = {}


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var ground := ColorRect.new()
	ground.color = Color(0.05, 0.035, 0.025)
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ground)
	var skin := ColorRect.new()
	skin.set_anchors_preset(Control.PRESET_FULL_RECT)
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parchment: Shader = load("res://presentation/shaders/parchment.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = parchment
	skin.material = mat
	root.add_child(skin)
	var banner := ActBanner.new()
	banner.act_title = "Act %s" % _roman(App.run.act)
	if App.run.act >= 2:
		var dusk := ColorRect.new()
		dusk.color = Color(0.05, 0.06, 0.12, 0.38)
		dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dusk.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(dusk)
	banner.position = Vector2(220, 10)
	banner.size = Vector2(840, 58)
	root.add_child(banner)
	var legend := RoadLegend.new()
	legend.position = Vector2(48, 88)
	legend.size = Vector2(156, 520)
	root.add_child(legend)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = 214
	_scroll.offset_top = 76
	_scroll.offset_right = -16
	_scroll.offset_bottom = -16
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	root.add_child(_scroll)
	_nodes = App.run.map["nodes"]
	var height := BOTTOM + 13.0 * ROW_GAP + 80.0
	var width := 1280.0 - 190.0 - 16.0
	_sheet = Control.new()
	_sheet.custom_minimum_size = Vector2(width, height)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_sheet)
	var here := _current_row()
	var lines := MapLines.new()
	lines.segments = _segments()
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(lines)
	var open_ids: Array = App.run.reachable()
	for id in _nodes.keys():
		var node: Dictionary = _nodes[id]
		var kind := str(node["type"])
		var marker := MapNode.new()
		var row := int(node["row"])
		marker.setup(kind, str(node.get("special", "")))
		marker.position = _origin(int(node["col"]), row)
		marker.reachable = open_ids.has(id)
		marker.is_current = str(id) == App.run.node_id or (App.run.node_id == "" and marker.reachable)
		marker.disabled = false
		if not marker.reachable:
			marker.modulate = Color(0.55, 0.5, 0.48)
		if row > here + 1:
			marker.modulate = Color(0.55, 0.55, 0.58, 0.72)
		if node.has("fight_name"):
			var shown: Dictionary = node
			marker.mouse_entered.connect(func() -> void: _show_enemy(shown, marker))
			marker.mouse_exited.connect(func() -> void: _hide_enemy())
		var target := str(id)
		var allowed := marker.reachable
		marker.pressed.connect(func() -> void:
			if not allowed:
				return
			Sfx.click()
			var err := App.run.enter(target)
			if err == "":
				App.follow_phase()
		)
		_sheet.add_child(marker)
	var fog := ColorRect.new()
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.position = Vector2(0, 0)
	fog.size = Vector2(width, maxf(24.0, _origin(3, here + 2).y + 48.0))
	var fog_mat := ShaderMaterial.new()
	fog_mat.shader = load("res://presentation/shaders/map_fog.gdshader")
	fog.material = fog_mat
	_sheet.add_child(fog)
	var arrange := GrimUI.button("Arrange the board", 220)
	arrange.position = Vector2(1040, 668)
	arrange.pressed.connect(func() -> void:
		App.run.open_board()
		App.go_board()
	)
	root.add_child(arrange)
	_preview = Panel.new()
	_preview.visible = false
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.z_index = 30
	_preview.size = Vector2(280, 200)
	_preview.add_theme_stylebox_override("panel", GrimUI.dark_plate())
	root.add_child(_preview)
	_preview_text = RichTextLabel.new()
	_preview_text.bbcode_enabled = true
	_preview_text.scroll_active = false
	_preview_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_text.position = Vector2(88, 12)
	_preview_text.size = Vector2(180, 176)
	_preview_text.add_theme_color_override("default_color", GrimUI.CREAM)
	_preview_text.add_theme_font_override("normal_font", GrimUI.body_font())
	_preview_text.add_theme_font_size_override("normal_font_size", 16)
	_preview.add_child(_preview_text)
	_preview_face = TextureRect.new()
	_preview_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_face.position = Vector2(12, 16)
	_preview_face.size = Vector2(68, 68)
	_preview.add_child(_preview_face)
	await get_tree().process_frame
	var focus := _focus_scroll()
	var cap := OS.get_environment("ASHMARCH_CAPTURE")
	if cap == "map" or cap == "act2":
		_scroll.scroll_vertical = focus
		for id in _nodes.keys():
			var node: Dictionary = _nodes[id]
			if node.has("fight_name") and int(node["row"]) <= here + 1:
				_show_enemy(node, null)
				break
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "act2.png" if cap == "act2" else "map.png")
		get_tree().quit()
	else:
		var pan := create_tween()
		pan.tween_property(_scroll, "scroll_vertical", focus, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _tier_bb(tier: String) -> String:
	var colors := {
		"bronze": "#e0a060",
		"silver": "#d5dbe8",
		"gold": "#f0c14a",
		"diamond": "#bff6ff",
	}
	var hex: String = colors.get(tier.to_lower(), "#f4e6c8")
	return "[color=%s]%s[/color]" % [hex, tier.capitalize()]


func _show_enemy(node: Dictionary, marker: Control) -> void:
	if _preview == null:
		return
	var lines := "[b]%s[/b]\n%d life" % [str(node.get("fight_name", "")), int(node.get("fight_hp", 0))]
	for row in node.get("preview_items", []):
		lines += "\n%s (%s)" % [str(row["name"]), _tier_bb(str(row["tier"]))]
	_preview_text.text = lines
	var portrait := str(node.get("portrait", ""))
	if portrait == "" and str(node.get("enemy_id", "")) != "":
		portrait = UnitAvatar.key_for_enemy(str(node["enemy_id"]))
	var path := "res://assets/ui/portraits/%s.png" % portrait
	if ResourceLoader.exists(path):
		_preview_face.texture = load(path)
	_preview.visible = true
	if marker != null:
		var at := marker.global_position + Vector2(marker.size.x + 8, 0)
		if at.x + _preview.size.x > 1260:
			at.x = marker.global_position.x - _preview.size.x - 8
		_preview.global_position = at
	else:
		_preview.position = Vector2(420, 120)


func _hide_enemy() -> void:
	if _preview != null and OS.get_environment("ASHMARCH_CAPTURE") == "":
		_preview.visible = false


func _focus_scroll() -> int:
	var points: Array = []
	var ids: Array = []
	if App.run.node_id != "":
		ids.append(App.run.node_id)
	for id in App.run.reachable():
		if not ids.has(id):
			ids.append(id)
	for id in ids:
		if not _nodes.has(id):
			continue
		var node: Dictionary = _nodes[id]
		points.append(_center(int(node["col"]), int(node["row"]), str(node["type"])).y)
	return MapFocus.scroll_y(points, _scroll.size.y, _sheet.custom_minimum_size.y)


func _current_row() -> int:
	if App.run.node_id != "" and _nodes.has(App.run.node_id):
		return int(_nodes[App.run.node_id]["row"])
	return 0


func _origin(col: int, row: int) -> Vector2:
	var width := _sheet.custom_minimum_size.x
	var x := 4.0 + (float(clampi(col, 1, 5)) - 1.0) / 4.0 * (width - 96.0)
	var y := _sheet.custom_minimum_size.y - BOTTOM - float(row) * ROW_GAP
	return Vector2(x, y)


func _center(col: int, row: int, kind: String) -> Vector2:
	var span := 108.0 if kind == "boss" else 78.0
	return _origin(col, row) + Vector2(span, span) * 0.5


func _segments() -> Array:
	var out: Array = []
	for id in _nodes.keys():
		var node: Dictionary = _nodes[id]
		var kind := str(node["type"])
		var from := _center(int(node["col"]), int(node["row"]), kind)
		for link in node["links"]:
			var other: Dictionary = _nodes[link]
			var to := _center(int(other["col"]), int(other["row"]), str(other["type"]))
			out.append([from, to])
	return out


func _roman(act: int) -> String:
	match act:
		1:
			return "I"
		2:
			return "II"
		3:
			return "III"
		_:
			return str(act)


class MapLines extends Control:
	var segments: Array = []

	func _draw() -> void:
		for segment in segments:
			_ink(segment[0], segment[1])

	func _ink(a: Vector2, b: Vector2) -> void:
		var dir := b - a
		var dist := dir.length()
		if dist < 1.0:
			return
		var side := dir.orthogonal().normalized()
		var step := 14.0
		var i := 0
		while float(i) * step < dist:
			var t0 := float(i) * step / dist
			var t1 := minf(1.0, float(i + 1) * step / dist)
			var wobble := side * sin(float(i) * 1.7) * 2.2
			var p0 := a.lerp(b, t0) + wobble
			var p1 := a.lerp(b, t1) + wobble
			draw_line(p0, p1, Color(0.16, 0.09, 0.06, 0.9), 3.2)
			i += 2


class MapNode extends Button:
	var reachable := false
	var is_current := false
	var _ink := Color(0.55, 0.18, 0.16)
	var _kind := "fight"
	var _texture: Texture2D

	func setup(kind: String, special: String) -> void:
		_kind = kind
		var look := _look(kind)
		_texture = look[0]
		_ink = look[1]
		var span := 108.0 if kind == "boss" else 78.0
		custom_minimum_size = Vector2(span, span)
		size = custom_minimum_size
		focus_mode = Control.FOCUS_NONE
		flat = true
		var title := kind.capitalize()
		if special != "":
			title = special.capitalize()
		tooltip_text = title
		mouse_entered.connect(func() -> void:
			if not disabled:
				modulate = Color(1.2, 1.08, 0.9)
				queue_redraw()
		)
		mouse_exited.connect(func() -> void:
			modulate = Color.WHITE
			queue_redraw()
		)

	func _process(_delta: float) -> void:
		if is_current:
			queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.38
		if is_current:
			var pulse := 0.55 + 0.45 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0))
			draw_arc(center, radius + 8.0 + pulse * 6.0, 0, TAU, 32, Color(_ink.r, _ink.g, _ink.b, 0.35 + pulse * 0.5), 3.0, true)
		draw_circle(center, radius + 4.0, Color(0.12, 0.07, 0.05, 0.95))
		draw_circle(center, radius, _ink)
		draw_arc(center, radius, 0, TAU, 32, Color(0.95, 0.86, 0.62, 0.85), 2.0, true)
		if _texture != null:
			var icon := radius * 1.15
			draw_texture_rect(_texture, Rect2(center - Vector2(icon, icon) * 0.5, Vector2(icon, icon)), false, Color(0.96, 0.9, 0.78))
		if reachable and not is_current:
			draw_arc(center, radius + 6.0, 0, TAU, 28, Color(0.93, 0.78, 0.4, 0.9), 1.5, true)

	func _look(kind: String) -> Array:
		match kind:
			"elite":
				return [GrimUI.stat_icon("skull"), Color(0.72, 0.36, 0.14)]
			"shop":
				return [GrimUI.stat_icon("gold"), Color(0.62, 0.48, 0.16)]
			"rest":
				return [load("res://assets/icons/skills/regen_heal.png"), Color(0.26, 0.42, 0.3)]
			"trainer":
				return [GrimUI.skill_icon("haste"), Color(0.4, 0.28, 0.5)]
			"special":
				return [GrimUI.stat_icon("relic"), Color(0.5, 0.38, 0.22)]
			"mystery":
				return [load("res://assets/icons/skills/curse_star.png"), Color(0.34, 0.28, 0.5)]
			"boss":
				return [GrimUI.stat_icon("crown"), Color(0.62, 0.12, 0.1)]
			"pvp":
				return [GrimUI.stat_icon("attack"), Color(0.48, 0.2, 0.22)]
			_:
				return [GrimUI.skill_icon("bolt"), Color(0.55, 0.16, 0.14)]


class ActBanner extends Control:
	var act_title := "Act I"

	func _draw() -> void:
		var rect := Rect2(Vector2(18, 6), size - Vector2(36, 12))
		draw_rect(rect, Color(0.28, 0.16, 0.1, 0.92))
		draw_rect(rect, Color(0.78, 0.6, 0.32), false, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(0, size.y * 0.5), Vector2(18, 8), Vector2(18, size.y - 8)]), Color(0.28, 0.16, 0.1, 0.92))
		draw_colored_polygon(PackedVector2Array([Vector2(size.x, size.y * 0.5), Vector2(size.x - 18, 8), Vector2(size.x - 18, size.y - 8)]), Color(0.28, 0.16, 0.1, 0.92))
		draw_string(GrimUI.title_font(), Vector2(0, 38), act_title + "   —   The Barrow Road", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(0.95, 0.86, 0.68))


class RoadLegend extends Control:
	const ROWS := [
		["fight", "Fight"],
		["elite", "Elite"],
		["shop", "Shop"],
		["rest", "Rest"],
		["trainer", "Whetstone"],
		["mystery", "Mystery"],
		["boss", "Boss"],
	]

	func _draw() -> void:
		draw_string(GrimUI.title_font(), Vector2(0, 18), "The road", HORIZONTAL_ALIGNMENT_LEFT, size.x, 16, Color(0.28, 0.14, 0.08))
		var y := 36.0
		for row in ROWS:
			var kind := str(row[0])
			var ink := _ink(kind)
			draw_circle(Vector2(14, y), 9, ink)
			draw_arc(Vector2(14, y), 9, 0, TAU, 16, Color(0.95, 0.86, 0.62), 1.2, true)
			draw_string(GrimUI.body_font(), Vector2(30, y + 5), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 34, 16, Color(0.22, 0.12, 0.08))
			y += 28

	func _ink(kind: String) -> Color:
		match kind:
			"elite":
				return Color(0.72, 0.36, 0.14)
			"shop":
				return Color(0.62, 0.48, 0.16)
			"rest":
				return Color(0.26, 0.42, 0.3)
			"trainer":
				return Color(0.4, 0.28, 0.5)
			"mystery":
				return Color(0.34, 0.28, 0.5)
			"boss":
				return Color(0.62, 0.12, 0.1)
			_:
				return Color(0.55, 0.16, 0.14)
