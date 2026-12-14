extends Node

func _ready() -> void:
	var cap := OS.get_environment("ASHMARCH_CAPTURE")
	if cap == "class":
		App.go_class_select()
		return
	if cap == "starter":
		App.prepare(7)
		App.go_starter()
		return
	if cap == "map":
		_boot_map()
		return
	if cap == "rest" or cap == "trainer" or cap == "reward" or cap == "elite" or cap == "upgrade":
		_boot_wayside(cap)
		return
	if cap == "prefight":
		_boot_prefight()
		return
	if cap == "echo":
		_boot_echo()
		return
	if cap == "act2":
		_boot_act2()
		return
	if cap == "board":
		_boot_board()
		return
	if cap == "shop":
		_boot_shop()
		return
	if cap == "skillbar":
		_boot_skillbar()
		return
	if cap == "stash":
		_boot_board()
		return
	if cap == "combat" or cap == "boss":
		_boot_fight(cap)
		return
	if cap == "tooltip":
		App.prepare(7)
		App.go_starter()
		return
	_build()


func _build() -> void:
	_lane()
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GrimUI.theme()
	layer.add_child(root)
	root.add_child(GrimUI.vignette())
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_right = 480
	panel.add_theme_stylebox_override("panel", GrimUI.dark_plate())
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 48
	box.offset_top = 64
	box.offset_right = -36
	box.offset_bottom = -48
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var title := GrimUI.cream("Ashmarch", 78, load("res://assets/fonts/UnifrakturCook/UnifrakturCook-Bold.ttf"))
	box.add_child(title)
	box.add_child(GrimUI.cream("A staff against the barrow dark.", 22))
	box.add_child(HSeparator.new())
	var begin := GrimUI.button("New Run")
	begin.pressed.connect(func() -> void:
		Sfx.click()
		App.go_class_select()
	)
	box.add_child(begin)
	var credits := GrimUI.button("Credits")
	credits.pressed.connect(func() -> void:
		Sfx.click()
		get_tree().change_scene_to_file("res://presentation/screens/credits.tscn")
	)
	box.add_child(credits)
	var quit := GrimUI.button("Quit")
	quit.pressed.connect(func() -> void: get_tree().quit())
	box.add_child(quit)
	var version := GrimUI.cream("Version %s" % str(ProjectSettings.get_setting("application/config/version")), 16)
	version.position = Vector2(28, 680)
	root.add_child(version)
	if OS.get_environment("ASHMARCH_CAPTURE") == "menu":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "menu.png")
		get_tree().quit()


var _camera: Camera3D


func _process(_delta: float) -> void:
	if _camera == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	_camera.position.x = sin(t * 0.12) * 0.45
	_camera.position.y = 1.85 + sin(t * 0.2) * 0.06


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	_camera = lane.get_node("Camera") as Camera3D
	for child in lane.get_node("Fighters").get_children():
		child.queue_free()
	var mage := UnitAvatar.new()
	lane.get_node("Fighters").add_child(mage)
	mage.setup("occultist")
	mage.position = Vector3(2.4, 0, 0)
	mage.face_hero()


func _boot_map() -> void:
	App.prepare(11)
	App.run.choose_starter(str(App.run.offers[0]["item_id"]))
	App.run.note_victory()
	while App.run.picks_left > 0:
		App.run.skip_offer()
	for id in App.run.map["nodes"].keys():
		var node: Dictionary = App.run.map["nodes"][id]
		if int(node["row"]) == 8:
			App.run.node_id = str(id)
			break
	App.go_map()


func _boot_wayside(kind: String) -> void:
	App.prepare(11)
	App.run.choose_starter(str(App.run.offers[0]["item_id"]))
	if kind == "reward":
		App.run.note_victory()
		App.go_wayside()
	elif kind == "rest":
		App.run.skill_offers = App.run._roll_skill_ids(3)
		App.run.skill_next = "map"
		App.run.phase = "skill_pick"
		App.go_wayside()
	elif kind == "elite":
		App.run.skill_offers = App.run._roll_skill_ids(3)
		App.run.skill_next = "reward"
		App.run.offers = App.run._reward_offers(1)
		App.run.phase = "skill_pick"
		App.go_wayside()
	elif kind == "upgrade":
		App.run.phase = "upgrade"
		App.go_board()
	else:
		App.run.phase = kind
		App.go_wayside()


func _boot_skillbar() -> void:
	App.prepare(15)
	App.run.offers = [{"item_id": "ember_bolt", "tier": "bronze"}, {"item_id": "seeker", "tier": "bronze"}, {"item_id": "kindling", "tier": "bronze"}]
	App.run.choose_starter("ember_bolt")
	App.run.skills = ["grave_edge", "opening_pyre", "barrow_vitality"]
	App.run.phase = "fight"
	App.run.pending_enemy = str(Catalog.rules["opening_enemy"])
	App.go_battle()


func _boot_prefight() -> void:
	App.prepare(15)
	App.run.offers = [
		{"item_id": "ember_bolt", "tier": "bronze"},
		{"item_id": "seeker", "tier": "bronze"},
		{"item_id": "kindling", "tier": "bronze"},
	]
	App.run.choose_starter("ember_bolt")
	App.go_battle()


func _boot_echo() -> void:
	App.prepare(15)
	App.run.choose_starter(str(App.run.offers[0]["item_id"]))
	var snap := App.run.echo_snapshot()
	snap["display_name"] = "Your Echo"
	EchoStore.save_echo(1, snap)
	for id in App.run.map["nodes"].keys():
		var node: Dictionary = App.run.map["nodes"][id]
		if str(node["type"]) == "boss":
			App.run.node_id = str(id)
			break
	App.run.phase = "fight"
	App.run.pending_enemy = "echo"
	App.go_battle()


func _boot_act2() -> void:
	App.prepare(11)
	App.run.choose_starter(str(App.run.offers[0]["item_id"]))
	App.run.act = 2
	App.run.map = MapGen.generate(11, 2)
	App.run.node_id = ""
	for id in App.run.map["nodes"].keys():
		var node: Dictionary = App.run.map["nodes"][id]
		if int(node["row"]) == 8:
			App.run.node_id = str(id)
			break
	App.run.phase = "map"
	App.go_map.call_deferred()


func _boot_board() -> void:
	App.prepare(12)
	App.run.offers = [
		{"item_id": "cinder_fan", "tier": "bronze"},
		{"item_id": "ember_bolt", "tier": "silver"},
		{"item_id": "kindling", "tier": "gold"},
	]
	App.run.choose_starter("cinder_fan")
	App.run.note_victory()
	while App.run.picks_left > 0 and App.run.offers.size() > 0:
		var offered: Dictionary = App.run.offers[0]
		App.run.take_offer(str(offered["item_id"]))
	App.run.open_board()
	App.go_board()


func _boot_shop() -> void:
	App.prepare(13)
	App.run.choose_starter(str(App.run.offers[0]["item_id"]))
	App.run.note_victory()
	while App.run.phase == "reward":
		App.run.skip_offer()
	App.run.gold = 80
	App.run._roll_shop()
	App.run.shop_skills = App.run._roll_skill_shelf()
	App.run.skills = ["grave_edge"]
	App.run.phase = "shop"
	App.go_shop()


func _boot_fight(kind: String) -> void:
	App.prepare(15)
	App.run.offers = [
		{"item_id": "ember_bolt", "tier": "bronze"},
		{"item_id": "seeker", "tier": "bronze"},
		{"item_id": "kindling", "tier": "bronze"},
	]
	App.run.choose_starter("ember_bolt")
	if kind == "combat":
		App.run.board.clear()
		var showcase := [
			["ember_bolt", "bronze", 0],
			["rime_shard", "silver", 1],
			["kindling", "gold", 2],
			["seeker", "diamond", 3],
		]
		var uid := 1
		for spec in showcase:
			App.run.board.append(Catalog.make_item(str(spec[0]), str(spec[1]), int(spec[2]), uid))
			uid += 1
	if kind == "boss":
		App.run.phase = "fight"
		App.run.pending_enemy = str(Catalog.rules["boss_enemy"])
	App.go_battle()
