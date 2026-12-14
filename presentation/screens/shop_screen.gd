extends Node

func _ready() -> void:
	_lane()
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = GrimUI.theme()
	layer.add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.015, 0.02, 0.5)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GrimUI.full_rect(shade)
	root.add_child(shade)
	root.add_child(GrimUI.vignette())
	var title := GrimUI.banner("The peddler", 380)
	title.position = Vector2(24, 12)
	root.add_child(title)
	var coin := TextureRect.new()
	coin.texture = GrimUI.stat_icon("gold")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.position = Vector2(1040, 16)
	coin.size = Vector2(40, 40)
	coin.modulate = Color(0.95, 0.78, 0.35)
	root.add_child(coin)
	var purse := GrimUI.cream(str(App.run.gold), 32, GrimUI.title_font())
	purse.position = Vector2(1088, 18)
	root.add_child(purse)
	var portrait := PortraitFrame.new()
	root.add_child(portrait)
	portrait.setup("wraith", "Peddler", true)
	portrait.position = Vector2(1036, 78)
	var x := 24.0
	for index in App.run.shop.size():
		var row: Dictionary = App.run.shop[index]
		var item := Catalog.make_item(str(row["item_id"]), str(row["tier"]), 0, 0)
		var card := CardView.new()
		card.setup(item)
		card.position = Vector2(x, 84)
		root.add_child(card)
		var tag := Button.new()
		tag.text = str(int(row["price"]))
		tag.theme = GrimUI.theme()
		tag.focus_mode = Control.FOCUS_NONE
		tag.position = Vector2(x, 84 + card.size.y - 6)
		tag.custom_minimum_size = Vector2(card.size.x, 36)
		tag.add_theme_font_override("font", GrimUI.title_font())
		tag.add_theme_font_size_override("font_size", 18)
		tag.add_theme_color_override("font_color", GrimUI.CREAM)
		tag.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.01, 0.9))
		tag.add_theme_constant_override("outline_size", 4)
		var plate := GrimUI.panel_style(Color(0.16, 0.09, 0.05, 0.94), Color(0.86, 0.68, 0.32), 2)
		tag.add_theme_stylebox_override("normal", plate)
		tag.add_theme_stylebox_override("hover", plate)
		tag.add_theme_stylebox_override("pressed", plate)
		var which := index
		tag.pressed.connect(func() -> void:
			Sfx.play("res://assets/audio/sfx/shop/coins_01.ogg")
			var err := App.run.buy(which)
			if err == "":
				App.go_shop()
		)
		root.add_child(tag)
		var mark := TextureRect.new()
		mark.texture = GrimUI.stat_icon("gold")
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.position = Vector2(6, 4)
		mark.size = Vector2(26, 26)
		mark.modulate = Color(0.95, 0.78, 0.35)
		tag.add_child(mark)
		x += card.size.x + 14
	var bin := SellBin.new()
	bin.position = Vector2(1040, 340)
	root.add_child(bin)
	var carried := Loadout.new()
	carried.sell_enabled = true
	carried.sell_bin = bin
	carried.position = Vector2(16, 250)
	carried.build(null, 150.0, 860.0)
	root.add_child(carried)
	var reroll := GrimUI.button("Reroll %d" % App.run.shop_reroll, 200)
	reroll.position = Vector2(24, 662)
	reroll.pressed.connect(func() -> void:
		App.run.reroll_shop()
		App.go_shop()
	)
	root.add_child(reroll)
	var leave := GrimUI.button("Leave", 180)
	leave.position = Vector2(1060, 640)
	leave.pressed.connect(func() -> void:
		App.run.leave_node()
		App.go_map()
	)
	root.add_child(leave)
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
