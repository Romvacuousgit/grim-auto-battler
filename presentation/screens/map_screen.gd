extends Node

const COL_GAP := 210.0
const ROW_GAP := 118.0
const LEFT := 150.0
const TOP_PAD := 90.0

var _scroll: ScrollContainer
var _sheet: Control
var _lines: MapLines


func _ready() -> void:
	_lane()
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GrimUI.theme()
	layer.add_child(root)
	var hud := GrimUI.label(_hud(), 18, GrimUI.body_font(), Color(0.93, 0.86, 0.72))
	hud.position = Vector2(24, 8)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_top = 36
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	root.add_child(_scroll)
	var rows := 14
	var height := TOP_PAD + float(rows) * ROW_GAP + 160.0
	var width := LEFT + 6.0 * COL_GAP + 180.0
	_sheet = Control.new()
	_sheet.custom_minimum_size = Vector2(width, height)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_sheet)
	var parchment := Panel.new()
	parchment.position = Vector2(36, 24)
	parchment.size = Vector2(width - 72, height - 48)
	parchment.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parchment.add_theme_stylebox_override("panel", GrimUI.parchment())
	_sheet.add_child(parchment)
	var nodes: Dictionary = App.run.map["nodes"]
	var here := _current_row(nodes)
	var fog := ColorRect.new()
	fog.color = Color(0.03, 0.035, 0.04, 0.72)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.position = Vector2(0, 0)
	fog.size = Vector2(width, 150)
	_sheet.add_child(fog)
	var edge := ColorRect.new()
	edge.color = Color(0.02, 0.025, 0.03, 0.4)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.position = Vector2(0, 0)
	edge.size = Vector2(48, height)
	_sheet.add_child(edge)
	_lines = MapLines.new()
	_lines.nodes = nodes
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_lines)
	var open_ids: Array = App.run.reachable()
	for id in nodes.keys():
		var node: Dictionary = nodes[id]
		var kind := str(node["type"])
		var marker := MapNode.new()
		marker.setup(kind, str(node.get("special", "")))
		marker.position = _origin(int(node["col"]), int(node["row"]))
		marker.reachable = open_ids.has(id)
		marker.is_current = str(id) == App.run.node_id or (App.run.node_id == "" and open_ids.has(id) and int(node["row"]) <= here + 1)
		marker.disabled = not marker.reachable
		if int(node["row"]) > here + 1:
			marker.modulate = marker.modulate.darkened(0.35)
		var target := str(id)
		marker.pressed.connect(func() -> void:
			Sfx.click()
			var err := App.run.enter(target)
			if err == "":
				App.follow_phase()
		)
		_sheet.add_child(marker)
	var arrange := GrimUI.button("Arrange the board", 240)
	arrange.position = Vector2(24, 640)
	arrange.pressed.connect(func() -> void:
		App.run.open_board()
		App.go_board()
	)
	root.add_child(arrange)
	await get_tree().process_frame
	if OS.get_environment("ASHMARCH_CAPTURE") == "map":
		_scroll.scroll_vertical = 0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "map.png")
		get_tree().quit()
	else:
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _current_row(nodes: Dictionary) -> int:
	if App.run.node_id != "" and nodes.has(App.run.node_id):
		return int(nodes[App.run.node_id]["row"])
	return 0


func _origin(col: int, row: int) -> Vector2:
	var height := _sheet.custom_minimum_size.y
	return Vector2(LEFT + float(col) * COL_GAP, height - 120.0 - float(row) * ROW_GAP)


func _hud() -> String:
	var run := App.run
	return "Ashmarch    Life %d/%d    Gold %d    Lv %d  (%d slots)    Road mark %d" % [run.hp, run.max_hp, run.gold, run.level(), run.board_slots(), run.seed]


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.visible = false


class MapLines extends Control:
	var nodes: Dictionary = {}

	func _draw() -> void:
		for id in nodes.keys():
			var node: Dictionary = nodes[id]
			var from := _center(int(node["col"]), int(node["row"]), str(node["type"]))
			for link in node["links"]:
				var other: Dictionary = nodes[link]
				_dashed(from, _center(int(other["col"]), int(other["row"]), str(other["type"])))

	func _center(col: int, row: int, kind: String) -> Vector2:
		var host: Node = get_parent()
		var height := 1800.0
		if host is Control:
			height = (host as Control).custom_minimum_size.y
		var span := 110.0 if kind == "boss" else 72.0
		return Vector2(150.0 + float(col) * 210.0 + span * 0.5, height - 120.0 - float(row) * 118.0 + span * 0.5)

	func _dashed(a: Vector2, b: Vector2) -> void:
		var dir := b - a
		var dist := dir.length()
		if dist < 1.0:
			return
		var step := 12.0
		var ink := Color(0.22, 0.13, 0.08, 0.85)
		var i := 0
		while float(i) * step < dist:
			var t0 := float(i) * step / dist
			var t1 := minf(1.0, float(i + 1) * step / dist)
			draw_line(a.lerp(b, t0), a.lerp(b, t1), ink, 2.2)
			i += 2


class MapNode extends Button:
	var reachable := false
	var is_current := false
	var _ink := Color(0.72, 0.32, 0.24)
	var _kind := "fight"

	func setup(kind: String, special: String) -> void:
		_kind = kind
		var look := _look(kind)
		_ink = look[1]
		custom_minimum_size = Vector2(110, 110) if kind == "boss" else Vector2(72, 72)
		size = custom_minimum_size
		focus_mode = Control.FOCUS_NONE
		flat = true
		var title := kind.capitalize()
		if special != "":
			title = special.capitalize()
		tooltip_text = title
		var icon := TextureRect.new()
		icon.texture = look[0]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 14
		icon.offset_top = 14
		icon.offset_right = -14
		icon.offset_bottom = -14
		icon.modulate = _ink.lightened(0.25)
		add_child(icon)
		mouse_entered.connect(func() -> void:
			if not disabled:
				modulate = Color(1.25, 1.12, 0.9)
		)
		mouse_exited.connect(func() -> void:
			modulate = Color.WHITE
		)

	func _process(_delta: float) -> void:
		if is_current:
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.1, 0.07, 0.05, 0.92))
		var pulse := 1.0
		if is_current:
			pulse = 0.65 + 0.35 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0))
		draw_rect(rect, Color(_ink.r, _ink.g, _ink.b, pulse), false, 4.0 if _kind == "boss" else 2.0)
		if reachable and not is_current:
			draw_rect(rect.grow(-3), Color(0.85, 0.7, 0.4, 0.9), false, 1.0)

	func _look(kind: String) -> Array:
		match kind:
			"elite":
				return [GrimUI.stat_icon("skull"), Color(0.82, 0.45, 0.18)]
			"shop":
				return [GrimUI.stat_icon("gold"), Color(0.78, 0.62, 0.22)]
			"rest":
				return [load("res://assets/icons/skills/regen_heal.png"), Color(0.32, 0.52, 0.36)]
			"trainer":
				return [GrimUI.skill_icon("haste"), Color(0.55, 0.4, 0.72)]
			"special":
				return [GrimUI.stat_icon("relic"), Color(0.62, 0.46, 0.24)]
			"mystery":
				return [load("res://assets/icons/skills/curse_star.png"), Color(0.48, 0.36, 0.68)]
			"boss":
				return [GrimUI.stat_icon("crown"), Color(0.78, 0.18, 0.14)]
			"pvp":
				return [GrimUI.stat_icon("attack"), Color(0.7, 0.28, 0.26)]
			_:
				return [GrimUI.skill_icon("bolt"), Color(0.72, 0.28, 0.22)]
