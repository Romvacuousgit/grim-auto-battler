extends Node

var _nodes: Dictionary = {}


func _ready() -> void:
	_lane()
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GrimUI.theme()
	layer.add_child(root)
	root.add_child(GrimUI.vignette())
	var hud := GrimUI.label(_hud(), 20, GrimUI.body_font(), Color(0.93, 0.86, 0.72))
	hud.position = Vector2(24, 12)
	root.add_child(hud)
	var lines := MapLines.new()
	lines.nodes = App.run.map["nodes"]
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(lines)
	var open_ids: Array = App.run.reachable()
	for id in App.run.map["nodes"].keys():
		var node: Dictionary = App.run.map["nodes"][id]
		var button := Button.new()
		button.text = _mark(str(node["type"]), str(node.get("special", "")))
		button.position = _pos(int(node["col"]), int(node["row"]))
		button.size = Vector2(118, 36)
		button.theme = GrimUI.theme()
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_stylebox_override("normal", GrimUI.parchment())
		button.add_theme_stylebox_override("hover", GrimUI.parchment())
		button.add_theme_stylebox_override("pressed", GrimUI.parchment())
		button.add_theme_color_override("font_color", Color(0.25, 0.12, 0.08))
		button.disabled = not open_ids.has(id)
		if not button.disabled:
			button.modulate = Color(1.15, 0.95, 0.75)
		var target := str(id)
		button.pressed.connect(func() -> void:
			Sfx.click()
			var err := App.run.enter(target)
			if err == "":
				App.follow_phase()
		)
		root.add_child(button)
	var arrange := GrimUI.button("Arrange the board", 240)
	arrange.position = Vector2(24, 650)
	arrange.pressed.connect(func() -> void:
		App.run.open_board()
		App.go_board()
	)
	root.add_child(arrange)
	if OS.get_environment("ASHMARCH_CAPTURE") == "map":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "map.png")
		get_tree().quit()


func _hud() -> String:
	var run := App.run
	return "Ashmarch    Life %d/%d    Gold %d    Lv %d  (%d slots)    Road mark %d" % [run.hp, run.max_hp, run.gold, run.level(), run.board_slots(), run.seed]


func _pos(col: int, row: int) -> Vector2:
	return Vector2(150 + col * 140, 620 - row * 40)


func _mark(kind: String, special: String) -> String:
	match kind:
		"fight":
			return "Fight"
		"elite":
			return "Elite"
		"shop":
			return "Shop"
		"rest":
			return "Rest"
		"trainer":
			return "Trainer"
		"special":
			return special.capitalize()
		"mystery":
			return "Mystery"
		"boss":
			return "Boss"
		"pvp":
			return "Rival"
		_:
			return kind


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.queue_free()


class MapLines extends Control:
	var nodes: Dictionary = {}

	func _draw() -> void:
		for id in nodes.keys():
			var node: Dictionary = nodes[id]
			var from := _at(int(node["col"]), int(node["row"]))
			for link in node["links"]:
				var other: Dictionary = nodes[link]
				draw_line(from, _at(int(other["col"]), int(other["row"])), Color(0.55, 0.4, 0.28, 0.85), 2.0)

	func _at(col: int, row: int) -> Vector2:
		return Vector2(150 + col * 140 + 59, 620 - row * 40 + 18)
