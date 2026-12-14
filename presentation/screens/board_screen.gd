extends Node

var _selected: int = -1
var _status: Label


func _ready() -> void:
	_lane()
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GrimUI.theme()
	layer.add_child(root)
	root.add_child(GrimUI.vignette())
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 80
	panel.offset_top = 40
	panel.offset_right = -80
	panel.offset_bottom = -40
	panel.add_theme_stylebox_override("panel", GrimUI.parchment())
	root.add_child(panel)
	var title := GrimUI.label("The board", 36, GrimUI.title_font(), Color(0.28, 0.12, 0.08))
	title.position = Vector2(24, 12)
	panel.add_child(title)
	_status = GrimUI.label("Select an item, then a slot. %d slots open." % App.run.board_slots(), 18, GrimUI.body_font(), Color(0.35, 0.2, 0.12))
	_status.position = Vector2(24, 58)
	panel.add_child(_status)
	var slot_x := 24.0
	for slot in App.run.board_slots():
		var socket := GrimUI.button(str(slot + 1), 72)
		socket.position = Vector2(slot_x, 100)
		var index := slot
		socket.pressed.connect(func() -> void: _drop(index))
		panel.add_child(socket)
		slot_x += 80
	var y := 180.0
	for item in App.run.board:
		y = _row(panel, item, y, true)
	var stash_label := GrimUI.label("Stash", 22, GrimUI.title_font(), Color(0.28, 0.12, 0.08))
	stash_label.position = Vector2(24, y)
	panel.add_child(stash_label)
	y += 36
	for item in App.run.stash:
		y = _row(panel, item, y, false)
	var fuse := GrimUI.button("Fuse a pair", 200)
	fuse.position = Vector2(24, 560)
	fuse.pressed.connect(func() -> void:
		_status.text = App.run.fuse_pair()
		if _status.text == "":
			App.go_board()
	)
	panel.add_child(fuse)
	var back := GrimUI.button("Back to the road" if App.run.phase == "board" else "Into the fight", 280)
	back.position = Vector2(700, 560)
	back.pressed.connect(func() -> void:
		Sfx.click()
		if App.run.phase == "prep":
			App.run.confirm_prep()
			App.go_battle()
		else:
			App.run.close_board()
			App.go_map()
	)
	panel.add_child(back)
	if OS.get_environment("ASHMARCH_CAPTURE") == "board":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "board.png")
		get_tree().quit()


func _row(panel: Control, item: ItemState, y: float, on_board: bool) -> float:
	var button := GrimUI.button("%s  (%d)  %s" % [item.card_name, item.size, item.rule], 860)
	button.position = Vector2(24, y)
	var uid := item.uid
	button.pressed.connect(func() -> void:
		_selected = uid
		_status.text = "Selected %s. Choose a slot, or send it to the %s." % [item.card_name, "board" if not on_board else "stash"]
	)
	panel.add_child(button)
	if on_board:
		var stash := GrimUI.button("Stash", 110)
		stash.position = Vector2(900, y)
		stash.pressed.connect(func() -> void:
			_status.text = App.run.to_stash(uid)
			if _status.text == "":
				App.go_board()
		)
		panel.add_child(stash)
	return y + 58


func _drop(slot: int) -> void:
	if _selected < 0:
		_status.text = "Select an item first."
		return
	var err := App.run.place(_selected, slot)
	_status.text = "Placed." if err == "" else err
	if err == "":
		App.go_board()


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.queue_free()
