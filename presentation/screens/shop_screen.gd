extends Node

func _ready() -> void:
	_lane()
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GrimUI.theme()
	layer.add_child(root)
	GrimUI.mount_stage(root)
	root.add_child(GrimUI.vignette())
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 70
	panel.offset_top = 36
	panel.offset_right = -70
	panel.offset_bottom = -36
	panel.add_theme_stylebox_override("panel", GrimUI.parchment())
	root.add_child(panel)
	var title := GrimUI.banner("The peddler", 360)
	title.position = Vector2(24, 12)
	panel.add_child(title)
	var gold := TextureRect.new()
	gold.texture = GrimUI.stat_icon("gold")
	gold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold.position = Vector2(860, 18)
	gold.size = Vector2(32, 32)
	gold.modulate = Color(0.45, 0.28, 0.08)
	panel.add_child(gold)
	var purse := GrimUI.label("%d gold" % App.run.gold, 18, GrimUI.body_font(), Color(0.32, 0.18, 0.1))
	purse.position = Vector2(900, 22)
	panel.add_child(purse)
	var hint := GrimUI.label("Hover a card for its working. Prices follow the tier.", 16, GrimUI.body_font(), Color(0.4, 0.24, 0.14))
	hint.position = Vector2(24, 70)
	panel.add_child(hint)
	var x := 36.0
	for index in App.run.shop.size():
		var row: Dictionary = App.run.shop[index]
		var item := Catalog.make_item(str(row["item_id"]), str(row["tier"]), 0, 0)
		var card := CardView.new()
		card.setup(item)
		card.position = Vector2(x, 120)
		panel.add_child(card)
		var buy := GrimUI.button("%d g" % int(row["price"]), maxf(96, card.size.x))
		buy.position = Vector2(x, 250)
		var which := index
		buy.pressed.connect(func() -> void:
			Sfx.play("res://assets/audio/sfx/shop/coins_01.ogg")
			var err := App.run.buy(which)
			if err == "":
				App.go_shop()
		)
		panel.add_child(buy)
		x += card.size.x + 18
	var carried := Loadout.new()
	carried.sell_enabled = true
	carried.position = Vector2(16, 400)
	carried.scale = Vector2(0.58, 0.58)
	carried.build()
	panel.add_child(carried)
	var reroll := GrimUI.button("Reroll %d" % App.run.shop_reroll, 200)
	reroll.position = Vector2(24, 620)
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


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.visible = false
