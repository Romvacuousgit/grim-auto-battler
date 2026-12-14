extends Node

func _ready() -> void:
	_lane()
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GrimUI.theme()
	layer.add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.015, 0.02, 0.35)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GrimUI.full_rect(shade)
	root.add_child(shade)
	root.add_child(GrimUI.vignette())
	var title := GrimUI.banner("One thing to begin with", 640)
	title.position = Vector2(320, 28)
	root.add_child(title)
	var note := GrimUI.cream("Three from the starter pool. Hover a card to read it. The rest of the road is bought, found, or earned.", 20)
	note.position = Vector2(180, 96)
	root.add_child(note)
	var x := 180.0
	var first_card: CardView
	var first_item: ItemState
	for entry in App.run.offers:
		var item_id := str(entry["item_id"]) if entry is Dictionary else str(entry)
		var tier_name := str(entry["tier"]) if entry is Dictionary else "bronze"
		var item := Catalog.make_item(item_id, tier_name, 0, 0)
		var card := CardView.new()
		card.setup(item)
		card.position = Vector2(x, 220)
		root.add_child(card)
		if first_card == null:
			first_card = card
			first_item = item
		var take := GrimUI.button("Take it", maxf(card.size.x, 140))
		take.position = Vector2(x, 360)
		var chosen := item_id
		take.pressed.connect(func() -> void:
			Sfx.click()
			App.run.choose_starter(chosen)
			App.go_battle()
		)
		root.add_child(take)
		x += card.size.x + 80
	var cap := OS.get_environment("ASHMARCH_CAPTURE")
	if cap == "starter" or cap == "tooltip":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if cap == "tooltip" and first_card != null and first_item != null:
			ItemTip.pinned = true
			ItemTip.show_item(first_item, first_card.get_global_rect())
			await RenderingServer.frame_post_draw
			GrimUI.save_shot(self, "tooltip.png")
		else:
			GrimUI.save_shot(self, "starter.png")
		get_tree().quit()


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.visible = false
