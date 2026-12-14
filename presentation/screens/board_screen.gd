extends Node

var _status: Label
var _summary: Label
var _loadout: Loadout


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GrimUI.theme()
	layer.add_child(root)
	GrimUI.mount_stage(root)
	root.add_child(GrimUI.vignette())
	var title := GrimUI.banner("The board", 420)
	title.position = Vector2(40, 12)
	root.add_child(title)
	_status = GrimUI.label("Drag an item onto the sockets. A bad fit snaps back.", 16, GrimUI.body_font(), Color(0.28, 0.14, 0.08))
	_status.position = Vector2(480, 28)
	_status.size = Vector2(420, 24)
	root.add_child(_status)
	_loadout = Loadout.new()
	_loadout.position = Vector2(24, 84)
	_loadout.build(_status)
	root.add_child(_loadout)
	var side := Panel.new()
	side.position = Vector2(980, 84)
	side.size = Vector2(276, 520)
	side.add_theme_stylebox_override("panel", GrimUI.parchment())
	root.add_child(side)
	var heading := GrimUI.label("What you carry", 20, GrimUI.title_font(), Color(0.28, 0.12, 0.08))
	heading.position = Vector2(16, 12)
	side.add_child(heading)
	_summary = GrimUI.label("", 15, GrimUI.body_font(), Color(0.26, 0.14, 0.08))
	_summary.position = Vector2(16, 48)
	_summary.size = Vector2(246, 450)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_summary)
	_fill_summary()
	var fuse := GrimUI.button("Fuse a pair", 200)
	fuse.position = Vector2(24, 652)
	fuse.pressed.connect(func() -> void:
		var err := App.run.fuse_pair()
		_status.text = "Fused." if err == "" else err
		if err == "":
			App.go_board()
	)
	root.add_child(fuse)
	var back := GrimUI.button("Back to the road" if App.run.phase == "board" else "Into the fight", 280)
	back.position = Vector2(250, 652)
	back.pressed.connect(func() -> void:
		Sfx.click()
		if App.run.phase == "prep":
			App.run.confirm_prep()
			App.go_battle()
		else:
			App.run.close_board()
			App.go_map()
	)
	root.add_child(back)
	if OS.get_environment("ASHMARCH_CAPTURE") == "board":
		await RenderingServer.frame_post_draw
		_loadout.pose_for_shot()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "board.png")
		get_tree().quit()


func _fill_summary() -> void:
	var run := App.run
	var lines: PackedStringArray = []
	lines.append("Gold %d    Lv %d" % [run.gold, run.level()])
	lines.append("Slots %d / %d    Stash %d / %d" % [run.filled_slots(), run.board_slots(), run.stash.size(), run.stash_slots()])
	var damage := 0.0
	var shield := 0.0
	lines.append("")
	for item in run.board:
		var card: ItemState = item
		var dps := ItemRates.damage_per_second(card)
		var sps := ItemRates.shield_per_second(card)
		damage += dps
		shield += sps
		var cd := "passive" if card.cd_us <= 0 else "%.1fs" % (float(card.cd_us) / 1000000.0)
		lines.append("%s  %s  x%d  %s" % [card.card_name, card.tier_name, card.size, cd])
		if dps > 0.0 or sps > 0.0:
			lines.append("  %.1f dmg/s   %.1f sh/s" % [dps, sps])
	lines.append("")
	lines.append("Board  %.1f dmg/s   %.1f sh/s" % [damage, shield])
	if run.stash.is_empty():
		lines.append("Stash is empty.")
	else:
		lines.append("Stash:")
		for item in run.stash:
			var kept: ItemState = item
			lines.append("  %s  %s" % [kept.card_name, kept.tier_name])
	_summary.text = "\n".join(lines)
