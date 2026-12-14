extends Node

var _root: Control
var _loadout: Loadout
var _ghost: CardView
var _drag_index := -1
var _drag_item: ItemState
var _drag_from := Vector2.ZERO
var _drag_grab := Vector2.ZERO
var _note: Label


func _ready() -> void:
	_lane()
	var layer := CanvasLayer.new()
	add_child(layer)
	_root = Control.new()
	var root := _root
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
		card.gui_input.connect(_ware_input.bind(index, item, card))
		root.add_child(card)
		var tag := Panel.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.position = Vector2(x, 84 + card.size.y - 8)
		tag.size = Vector2(card.size.x, 34)
		tag.add_theme_stylebox_override("panel", GrimUI.panel_style(Color(0.12, 0.07, 0.04, 0.94), Color(0.86, 0.68, 0.32), 2))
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
		var price := GrimUI.cream(str(int(row["price"])), 18, GrimUI.title_font())
		price.position = Vector2(34, 4)
		tag.add_child(price)
		x += card.size.x + 14
	var bin := SellBin.new()
	bin.position = Vector2(1040, 520)
	root.add_child(bin)
	_note = GrimUI.cream("", 18)
	_note.position = Vector2(240, 668)
	_note.size = Vector2(500, 28)
	root.add_child(_note)
	_loadout = Loadout.new()
	_loadout.sell_enabled = true
	_loadout.sell_bin = bin
	_loadout.position = Vector2(16, 250)
	_loadout.build(_note, 150.0, 860.0)
	root.add_child(_loadout)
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
	var shelf := GrimUI.cream("Skills", 20, GrimUI.title_font())
	shelf.position = Vector2(1040, 250)
	root.add_child(shelf)
	var sy := 282.0
	for index in App.run.shop_skills.size():
		var row: Dictionary = App.run.shop_skills[index]
		var buy := GrimUI.button("%s  %d" % [str(row["name"]), int(row["price"])], 220)
		buy.position = Vector2(1020, sy)
		buy.tooltip_text = str(row["text"])
		var which := index
		buy.pressed.connect(func() -> void:
			var err := App.run.buy_skill(which)
			if err == "":
				App.go_shop()
		)
		root.add_child(buy)
		sy += 58
	var skills := GrimUI.skill_bar()
	skills.position = Vector2(24, 220)
	root.add_child(skills)
	if OS.get_environment("ASHMARCH_CAPTURE") == "shop":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "shop.png")
		get_tree().quit()


func _ware_input(event: InputEvent, index: int, item: ItemState, card: CardView) -> void:
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_drag_index = index
		_drag_item = item
		_drag_from = event.global_position
		_drag_grab = event.global_position - card.global_position
		_ghost = CardView.new()
		_ghost.setup(item)
		_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ghost.modulate = Color(1, 1, 1, 0.85)
		_ghost.z_index = 40
		_root.add_child(_ghost)
		_ghost.global_position = card.global_position
	else:
		_drop_ware(event.global_position)


func _process(_delta: float) -> void:
	if _ghost == null or _drag_item == null or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var mouse := get_viewport().get_mouse_position()
	_ghost.global_position = mouse - _drag_grab
	var target := _loadout.drop_target(mouse)
	var slot := int(target.get("slot", -1))
	var zone := str(target.get("zone", ""))
	var dest := slot if zone == "board" else -1
	var fits := zone != "" and zone != "sell" and App.run.buy_problem(_drag_index, dest) == ""
	_loadout.show_offer_fit(_drag_item.size, mouse, fits)


func _drop_ware(at: Vector2) -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	if _drag_index < 0:
		return
	var moved := at.distance_to(_drag_from) > 12.0
	var index := _drag_index
	_drag_index = -1
	_loadout.clear_preview()
	if not moved:
		return
	var target := _loadout.drop_target(at)
	var zone := str(target.get("zone", ""))
	if zone != "board" and zone != "stash":
		_note.text = "It snaps back."
		return
	var slot := int(target["slot"]) if zone == "board" else -1
	var err := App.run.buy_onto(index, slot)
	_note.text = "Bought." if err == "" else err
	if err == "":
		Sfx.play("res://assets/audio/sfx/shop/coins_01.ogg")
		App.go_shop()


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.visible = false
