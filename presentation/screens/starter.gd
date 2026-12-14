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
	var title := GrimUI.label("One thing to begin with", 40, GrimUI.title_font(), Color(0.93, 0.86, 0.72))
	title.position = Vector2(360, 36)
	root.add_child(title)
	var note := GrimUI.label("Three from the starter pool. The rest of the road is bought, found, or earned.", 18, GrimUI.body_font(), Color(0.8, 0.72, 0.6))
	note.position = Vector2(280, 90)
	root.add_child(note)
	var x := 160.0
	for item_id in App.run.offers:
		var item := Catalog.make_item(str(item_id), "bronze", 0, 0)
		var panel := Panel.new()
		panel.position = Vector2(x, 160)
		panel.size = Vector2(300, 420)
		panel.add_theme_stylebox_override("panel", GrimUI.parchment())
		root.add_child(panel)
		var icon := TextureRect.new()
		icon.texture = GrimUI.skill_icon(item.icon)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Color(0.45, 0.22, 0.12)
		icon.position = Vector2(90, 24)
		icon.size = Vector2(120, 120)
		panel.add_child(icon)
		var name := GrimUI.label(item.card_name, 26, GrimUI.title_font(), Color(0.28, 0.12, 0.08))
		name.position = Vector2(16, 160)
		panel.add_child(name)
		var rule := GrimUI.label(item.rule, 18, GrimUI.body_font(), Color(0.32, 0.18, 0.1))
		rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rule.position = Vector2(16, 210)
		rule.size = Vector2(268, 90)
		panel.add_child(rule)
		var slots := GrimUI.label("%d slot%s" % [item.size, "" if item.size == 1 else "s"], 16, GrimUI.body_font(), Color(0.4, 0.24, 0.12))
		slots.position = Vector2(16, 310)
		panel.add_child(slots)
		var take := GrimUI.button("Take it", 240)
		take.position = Vector2(24, 350)
		var chosen := str(item_id)
		take.pressed.connect(func() -> void:
			Sfx.click()
			App.run.choose_starter(chosen)
			App.go_battle()
		)
		panel.add_child(take)
		x += 330
	if OS.get_environment("ASHMARCH_CAPTURE") == "starter":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "starter.png")
		get_tree().quit()


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.queue_free()
