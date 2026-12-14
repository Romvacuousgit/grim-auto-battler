extends Node

var _status: Label
var _loadout: Loadout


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
	shade.color = Color(0.02, 0.015, 0.02, 0.45)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GrimUI.full_rect(shade)
	root.add_child(shade)
	root.add_child(GrimUI.vignette())
	var title := GrimUI.banner("The board", 360)
	title.position = Vector2(28, 10)
	root.add_child(title)
	_status = GrimUI.cream("Drag an item. A bad fit snaps back.", 18)
	_status.position = Vector2(410, 24)
	_status.size = Vector2(520, 28)
	root.add_child(_status)
	_loadout = Loadout.new()
	_loadout.position = Vector2(20, 72)
	if App.run.phase == "upgrade":
		_loadout.upgrade_mode = "tier"
		ItemTip.upgrade_preview = true
		_status.text = "The Whetstone. Click an item to raise its tier."
	_loadout.build(_status, 176.0, 900.0)
	root.add_child(_loadout)
	var pit := DiscardPit.new()
	pit.position = Vector2(960, 590)
	root.add_child(pit)
	_loadout.discard_bin = pit
	var skills := GrimUI.skill_bar()
	skills.position = Vector2(760, 640)
	root.add_child(skills)
	_ledger(root)
	var fuse := GrimUI.button("Fuse a pair", 200)
	fuse.position = Vector2(28, 668)
	fuse.pressed.connect(func() -> void:
		var err := App.run.fuse_pair()
		_status.text = "Fused." if err == "" else err
		if err == "":
			App.go_board()
	)
	root.add_child(fuse)
	var leaving := App.run.phase == "board" or App.run.phase == "upgrade"
	var back := GrimUI.button("Back to the road" if leaving else "Into the fight", 260)
	back.position = Vector2(244, 668)
	back.pressed.connect(func() -> void:
		Sfx.click()
		if App.run.phase == "prep":
			App.run.confirm_prep()
			App.go_battle()
		elif App.run.phase == "upgrade":
			App.run.phase = "map"
			App.go_map()
		else:
			App.run.close_board()
			App.go_map()
	)
	root.add_child(back)
	var portrait := PortraitFrame.new()
	root.add_child(portrait)
	portrait.setup("occultist", "Mage", false)
	portrait.position = Vector2(500, 560)
	portrait.set_hp(App.run.hp, App.run.max_hp)
	var shot := OS.get_environment("ASHMARCH_CAPTURE")
	if shot == "board" or shot == "stash" or shot == "upgrade":
		await RenderingServer.frame_post_draw
		if shot == "stash":
			_loadout.pose_stash()
		elif shot == "upgrade":
			_loadout.show_upgrade_tip()
		elif shot == "board":
			_loadout.pose_for_shot()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "stash.png" if shot == "stash" else ("upgrade.png" if shot == "upgrade" else "board.png"))
		get_tree().quit()


func _ledger(root: Control) -> void:
	var side := Panel.new()
	side.position = Vector2(960, 72)
	side.size = Vector2(300, 500)
	side.add_theme_stylebox_override("panel", GrimUI.dark_plate())
	root.add_child(side)
	var heading := GrimUI.cream("What you carry", 22, GrimUI.title_font())
	heading.position = Vector2(16, 12)
	side.add_child(heading)
	var y := 52.0
	y = _stat(side, y, "gold", "%d gold" % App.run.gold)
	y = _stat(side, y, "crown", "Level %d" % App.run.level())
	var damage := 0.0
	var shield := 0.0
	for item in App.run.board:
		var card: ItemState = item
		damage += ItemRates.damage_per_second(card)
		shield += ItemRates.shield_per_second(card)
	y = _stat(side, y, "attack", "%.1f dmg / s" % damage)
	y = _stat(side, y, "armor", "%.1f shield / s" % shield)
	y += 8
	var rule := ColorRect.new()
	rule.color = Color(0.74, 0.54, 0.28, 0.7)
	rule.position = Vector2(16, y)
	rule.size = Vector2(268, 2)
	side.add_child(rule)
	y += 12
	for item in App.run.board:
		var card: ItemState = item
		y = _item_row(side, y, card)
	if App.run.stash.is_empty():
		var empty := GrimUI.cream("Stash is empty.", 16)
		empty.position = Vector2(16, y)
		side.add_child(empty)
	else:
		var kept := GrimUI.cream("Stash", 18, GrimUI.title_font())
		kept.position = Vector2(16, y)
		side.add_child(kept)
		y += 28
		for item in App.run.stash:
			y = _item_row(side, y, item)


func _stat(side: Control, y: float, icon: String, text: String) -> float:
	var mark := TextureRect.new()
	mark.texture = GrimUI.stat_icon(icon)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.position = Vector2(16, y)
	mark.size = Vector2(28, 28)
	mark.modulate = GrimUI.CREAM
	side.add_child(mark)
	var line := GrimUI.cream(text, 20)
	line.position = Vector2(52, y + 2)
	side.add_child(line)
	return y + 36


func _item_row(side: Control, y: float, card: ItemState) -> float:
	var mark := TextureRect.new()
	mark.texture = GrimUI.skill_icon(card.icon)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.position = Vector2(16, y)
	mark.size = Vector2(26, 26)
	var edge: Color = CardView.TIER_EDGE.get(card.tier, GrimUI.CREAM)
	mark.modulate = edge
	side.add_child(mark)
	var cd := "passive" if card.cd_us <= 0 else "%.1fs" % (float(card.cd_us) / 1000000.0)
	var line := GrimUI.cream("%s   %s   x%d   %s" % [card.card_name, card.tier_name, card.size, cd], 16)
	line.position = Vector2(48, y + 2)
	line.size = Vector2(240, 24)
	side.add_child(line)
	return y + 30


class DiscardPit extends Control:
	func _ready() -> void:
		custom_minimum_size = Vector2(200, 72)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.12, 0.05, 0.03, 0.94))
		draw_rect(rect, Color(0.72, 0.28, 0.16), false, 3.0)
		draw_string(GrimUI.title_font(), Vector2(0, 44), "Discard", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, GrimUI.CREAM)


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.visible = false
