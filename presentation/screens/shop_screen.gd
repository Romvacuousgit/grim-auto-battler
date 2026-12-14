extends Node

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
	panel.offset_left = 70
	panel.offset_top = 36
	panel.offset_right = -70
	panel.offset_bottom = -36
	panel.add_theme_stylebox_override("panel", GrimUI.parchment())
	root.add_child(panel)
	var title := GrimUI.label("The peddler", 36, GrimUI.title_font(), Color(0.28, 0.12, 0.08))
	title.position = Vector2(24, 16)
	panel.add_child(title)
	var gold := TextureRect.new()
	gold.texture = GrimUI.stat_icon("gold")
	gold.position = Vector2(780, 18)
	gold.size = Vector2(36, 36)
	gold.modulate = Color(0.45, 0.28, 0.08)
	panel.add_child(gold)
	panel.add_child(_label("%d gold" % App.run.gold, Vector2(824, 22)))
	var y := 80.0
	for index in App.run.shop.size():
		var row: Dictionary = App.run.shop[index]
		var holder := Control.new()
		holder.position = Vector2(28, y)
		holder.size = Vector2(44, 44)
		holder.clip_contents = true
		var icon := TextureRect.new()
		icon.texture = GrimUI.skill_icon(str(row["icon"]))
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Color(0.45, 0.22, 0.12)
		holder.add_child(icon)
		panel.add_child(holder)
		panel.add_child(_label("%s  ·  %s  ·  %d slot" % [row["name"], row["tier"], int(row["size"])], Vector2(84, y)))
		panel.add_child(_label(str(row["rule"]), Vector2(84, y + 24)))
		var buy := GrimUI.button("%d g" % int(row["price"]), 120)
		buy.position = Vector2(900, y)
		var which := index
		buy.pressed.connect(func() -> void:
			Sfx.play("res://assets/audio/sfx/shop/coins_01.ogg")
			var err := App.run.buy(which)
			if err == "":
				App.go_shop()
		)
		panel.add_child(buy)
		y += 72
	var reroll := GrimUI.button("Reroll %d" % App.run.shop_reroll, 200)
	reroll.position = Vector2(24, 560)
	reroll.pressed.connect(func() -> void:
		App.run.reroll_shop()
		App.go_shop()
	)
	panel.add_child(reroll)
	var leave := GrimUI.button("Leave", 180)
	leave.position = Vector2(860, 560)
	leave.pressed.connect(func() -> void:
		App.run.leave_node()
		App.go_map()
	)
	panel.add_child(leave)
	if OS.get_environment("ASHMARCH_CAPTURE") == "shop":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "shop.png")
		get_tree().quit()


func _label(text: String, at: Vector2) -> Label:
	var node := GrimUI.label(text, 18, GrimUI.body_font(), Color(0.32, 0.18, 0.1))
	node.position = at
	return node


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.queue_free()
