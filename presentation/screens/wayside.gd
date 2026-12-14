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
	var panel := Panel.new()
	panel.position = Vector2(160, 70)
	panel.size = Vector2(720, 560)
	panel.add_theme_stylebox_override("panel", GrimUI.dark_plate())
	root.add_child(panel)
	var run := App.run
	match run.phase:
		"reward":
			_title(panel, "What the dead leave")
			_body(panel, run.offer_note if run.offer_note != "" else "Take one.")
			_offers(panel)
		"rest":
			_title(panel, "A rest")
			_body(panel, "Sleep, or temper one item on the board.")
			_button(panel, "Rest  (heal %d%%)" % int(Catalog.rules["rest_heal_percent"]), Vector2(40, 180), func() -> void:
				run.rest_heal()
				App.go_map()
			)
			_button(panel, "Temper the first item", Vector2(40, 250), func() -> void:
				if run.board.is_empty():
					return
				run.temper((run.board[0] as ItemState).uid)
				App.go_map()
			)
		"trainer":
			_title(panel, "The skill trainer")
			_body(panel, "Hone, inscribe, or mend. One choice.")
			_button(panel, "Hone  (upgrade one tier)", Vector2(40, 170), func() -> void:
				if run.board.is_empty():
					return
				run.hone((run.board[0] as ItemState).uid)
				App.follow_phase()
			)
			_button(panel, "Inscribe Kindled  (%d g)" % run.inscribe_cost(), Vector2(40, 240), func() -> void:
				if run.board.is_empty():
					return
				run.inscribe((run.board[0] as ItemState).uid, "kindled")
				App.follow_phase()
			)
			_button(panel, "Mend  (heal %d%%)" % int(Catalog.rules["trainer"]["mend_percent"]), Vector2(40, 310), func() -> void:
				run.mend()
				App.go_map()
			)
		"special":
			_special(panel)
		"mystery":
			_title(panel, "A mystery")
			_body(panel, "Something in the ditch offers a trade.")
			_button(panel, "Take 15 gold", Vector2(40, 200), func() -> void:
				run.gold += 15
				run.phase = "map"
				App.go_map()
			)
			_button(panel, "Heal 10", Vector2(40, 270), func() -> void:
				run.hp = mini(run.max_hp, run.hp + 10)
				run.phase = "map"
				App.go_map()
			)
		"victory":
			_title(panel, "The act is quiet")
			_body(panel, "Boss and rival are behind you. Life %d." % run.hp)
			_button(panel, "Back to the road's mouth", Vector2(40, 220), func() -> void: App.go_menu())
		"defeat":
			_title(panel, "The staff goes dark")
			_body(panel, "The run ends here.")
			_button(panel, "Leave", Vector2(40, 220), func() -> void: App.go_menu())
		_:
			_title(panel, run.phase)
			_button(panel, "Continue", Vector2(40, 200), func() -> void: App.go_map())
	if run.phase == "rest" or run.phase == "trainer":
		var who := "zombie" if run.phase == "rest" else "skeleton_swordsman"
		var named := "The sleeper" if run.phase == "rest" else "The trainer"
		var portrait := PortraitFrame.new()
		root.add_child(portrait)
		portrait.setup(who, named, true)
		portrait.position = Vector2(920, 120)
	var cap := OS.get_environment("ASHMARCH_CAPTURE")
	if cap == "rest" or cap == "trainer":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "%s.png" % cap)
		get_tree().quit()


func _special(panel: Control) -> void:
	var kind := ""
	if App.run.node_id != "" and App.run.map["nodes"].has(App.run.node_id):
		kind = str(App.run.map["nodes"][App.run.node_id].get("special", "tithe"))
	_title(panel, kind.capitalize() if kind != "" else "A special room")
	match kind:
		"cache":
			_body(panel, "Two silver things. Take one.")
			var offers: Array = App.run._reward_offers(2, "silver")
			var y := 180.0
			for entry in offers:
				var captured := str(entry["item_id"]) if entry is Dictionary else str(entry)
				var tier_name := str(entry["tier"]) if entry is Dictionary else "silver"
				_button(panel, Catalog.make_item(captured, tier_name, 0, 0).card_name, Vector2(40, y), func() -> void:
					App.run.special_cache_take(captured)
					App.follow_phase()
				)
				y += 70
		"toll":
			_body(panel, "Pay %d gold to upgrade the first item, or leave." % int(Catalog.rules["gold"]["toll"]))
			_button(panel, "Pay the toll", Vector2(40, 200), func() -> void:
				if App.run.board.is_empty():
					return
				App.run.special_toll((App.run.board[0] as ItemState).uid)
				App.follow_phase()
			)
			_button(panel, "Leave", Vector2(40, 270), func() -> void:
				App.run.leave_node()
				App.go_map()
			)
		"reliquary":
			_body(panel, "An enchantment, or %d gold." % int(Catalog.rules["gold"]["reliquary_decline"]))
			_button(panel, "Kindled on the first item", Vector2(40, 190), func() -> void:
				if not App.run.board.is_empty():
					(App.run.board[0] as ItemState).enchant = "kindled"
				App.run.phase = "map"
				App.go_map()
			)
			_button(panel, "Take the gold", Vector2(40, 260), func() -> void:
				App.run.gold += int(Catalog.rules["gold"]["reliquary_decline"])
				App.run.phase = "map"
				App.go_map()
			)
		_:
			_body(panel, "The box wants a tithe.")
			_button(panel, "+12 experience", Vector2(40, 200), func() -> void:
				App.run.special_tithe(true)
				App.go_map()
			)
			_button(panel, "+25 gold", Vector2(40, 270), func() -> void:
				App.run.special_tithe(false)
				App.go_map()
			)


func _offers(panel: Control) -> void:
	var x := 40.0
	for entry in App.run.offers:
		var captured := str(entry["item_id"]) if entry is Dictionary else str(entry)
		var tier_name := str(entry["tier"]) if entry is Dictionary else "bronze"
		var item := Catalog.make_item(captured, tier_name, 0, 0)
		var card := CardView.new()
		card.setup(item)
		card.position = Vector2(x, 150)
		panel.add_child(card)
		var take := GrimUI.button("Take", maxf(110, card.size.x))
		take.position = Vector2(x, 280)
		take.pressed.connect(func() -> void:
			App.run.take_offer(captured)
			App.follow_phase()
		)
		panel.add_child(take)
		x += card.size.x + 24
	_button(panel, "Skip for 8 gold", Vector2(40, 360), func() -> void:
		App.run.skip_offer()
		App.follow_phase()
	)


func _title(panel: Control, text: String) -> void:
	var label := GrimUI.cream(text, 36, GrimUI.title_font())
	label.position = Vector2(32, 24)
	panel.add_child(label)


func _body(panel: Control, text: String) -> void:
	var label := GrimUI.cream(text, 20)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(32, 90)
	label.size = Vector2(760, 60)
	panel.add_child(label)


func _button(panel: Control, text: String, at: Vector2, action: Callable) -> void:
	var button := GrimUI.button(text, 520)
	button.position = at
	button.pressed.connect(action)
	panel.add_child(button)


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.queue_free()
