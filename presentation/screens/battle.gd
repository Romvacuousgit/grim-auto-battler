extends Node

var _state: Dictionary = {}
var _hero_board: CardBoard
var _enemy_board: CardBoard
var _hero_portrait: PortraitFrame
var _enemy_portrait: PortraitFrame
var _hero: UnitAvatar
var _enemy: UnitAvatar
var _accum := 0.0
var _fighting := false
var _pause_panel: Control
var _debug_panel: Control
const TICK := 0.05


func _ready() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	var mount: Node3D = lane.get_node("Fighters")
	for child in mount.get_children():
		child.visible = false
	_hero = UnitAvatar.new()
	mount.add_child(_hero)
	_hero.setup("occultist")
	_hero.position = Vector3(-3.2, 0, 0)
	_hero.face_hero()
	var enemy_id := App.run.pending_enemy if App.run.pending_enemy != "" else str(Catalog.rules["opening_enemy"])
	_enemy = UnitAvatar.new()
	mount.add_child(_enemy)
	_enemy.setup(UnitAvatar.key_for_enemy(enemy_id))
	_enemy.position = Vector3(2.4, 0, 0)
	_enemy.face_enemy()
	_state = App.run.begin_fight()
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var enemy: Fighter = _state["enemy"]
	var hero: Fighter = _state["hero"]
	_enemy_portrait = PortraitFrame.new()
	root.add_child(_enemy_portrait)
	_enemy_portrait.setup(UnitAvatar.key_for_enemy(enemy_id), enemy.fighter_name, true)
	_enemy_board = CardBoard.new()
	_enemy_board.build(enemy, "enemy", -1, true)
	root.add_child(_enemy_board)
	_hero_board = CardBoard.new()
	_hero_board.build(hero, "hero", App.run.board_slots(), true)
	root.add_child(_hero_board)
	_hero_portrait = PortraitFrame.new()
	root.add_child(_hero_portrait)
	_hero_portrait.setup("occultist", hero.fighter_name, false)
	_place_duel()
	var hint := GrimUI.label("Esc pause     F9 debug", 14, GrimUI.body_font(), Color(0.75, 0.66, 0.52, 0.8))
	hint.position = Vector2(1040, 690)
	root.add_child(hint)
	var input := Node.new()
	input.set_script(load("res://presentation/battle/always_input.gd"))
	add_child(input)
	input.escape_pressed.connect(_toggle_pause)
	input.debug_pressed.connect(_toggle_debug)
	_pause_panel = _menu_panel("The field holds", ["Resume", "Restart the fight", "Abandon the run"])
	_debug_panel = _menu_panel("Debug", ["Restart the fight", "Speed up", "Instant win", "New seed"])
	root.add_child(_pause_panel)
	root.add_child(_debug_panel)
	_pause_panel.visible = false
	_debug_panel.visible = false
	_refresh()
	_fighting = true
	if OS.get_environment("ASHMARCH_CAPTURE") == "combat" or OS.get_environment("ASHMARCH_CAPTURE") == "boss":
		for _i in 30:
			_apply(CombatSim.step(_state))
		_refresh()
		_fighting = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "boss.png" if OS.get_environment("ASHMARCH_CAPTURE") == "boss" else "combat.png")
		get_tree().quit()


func _process(delta: float) -> void:
	if not _fighting or get_tree().paused:
		return
	_accum += delta
	var guard := 0
	while _accum >= TICK and guard < 30 and _fighting:
		_accum -= TICK
		guard += 1
		_apply(CombatSim.step(_state))
		if str(_state["result"]) != "ongoing":
			_fighting = false
			_finish()
			break
	_refresh()


func _apply(events: Array) -> void:
	for event in events:
		var kind := str(event.get("type", ""))
		if kind == "cast":
			var actor := str(event.get("actor", ""))
			if actor == "hero":
				_hero.play_cast()
			else:
				_enemy.play_cast()
			Sfx.play("res://assets/audio/sfx/combat/swing_01.ogg")
		elif kind == "damage":
			var target := str(event.get("target", ""))
			if int(event.get("hp_loss", 0)) > 0:
				(_hero if target == "hero" else _enemy).play_hit()
			elif int(event.get("absorbed", 0)) > 0:
				(_hero if target == "hero" else _enemy).play_block()
		elif kind == "death":
			var who := str(event.get("actor", ""))
			(_hero if who == "hero" else _enemy).play_death()


func _place_duel() -> void:
	var view := get_viewport().get_visible_rect().size
	_enemy_portrait.position = Vector2((view.x - _enemy_portrait.size.x) * 0.5, 2)
	_enemy_board.position = Vector2((view.x - _enemy_board.size.x) * 0.5, _enemy_portrait.position.y + _enemy_portrait.size.y + 4)
	_hero_portrait.position = Vector2((view.x - _hero_portrait.size.x) * 0.5, view.y - _hero_portrait.size.y - 2)
	_hero_board.position = Vector2((view.x - _hero_board.size.x) * 0.5, _hero_portrait.position.y - _hero_board.size.y - 4)


func _refresh() -> void:
	if _hero_board != null:
		_hero_board.refresh(_state["hero"])
		_paint(_hero_board, _state["hero"])
	if _enemy_board != null:
		_enemy_board.refresh(_state["enemy"])
		_paint(_enemy_board, _state["enemy"])
	var hero: Fighter = _state["hero"]
	var enemy: Fighter = _state["enemy"]
	if _hero_portrait != null:
		_hero_portrait.set_hp(hero.hp, hero.max_hp)
	if _enemy_portrait != null:
		_enemy_portrait.set_hp(enemy.hp, enemy.max_hp)


func _paint(board: CardBoard, body: Fighter) -> void:
	for item in body.items:
		var card: ItemState = item
		var cap := maxi(1, maxi(card.cd_us, 1000000))
		board.set_progress(str(card.uid), clampf(float(card.charge_us) / float(cap), 0.0, 1.0))


func _finish() -> void:
	var won := str(_state["result"]) == "victory"
	var hero: Fighter = _state["hero"]
	App.run.hp = hero.hp
	App.run.max_hp = hero.max_hp
	if won:
		App.run.note_victory()
	else:
		App.run.note_defeat()
	await get_tree().create_timer(0.8).timeout
	App.follow_phase()


func _toggle_pause() -> void:
	if _debug_panel.visible:
		_debug_panel.visible = false
		return
	_pause_panel.visible = not _pause_panel.visible
	get_tree().paused = _pause_panel.visible


func _toggle_debug() -> void:
	_debug_panel.visible = not _debug_panel.visible


func _menu_panel(title: String, labels: PackedStringArray) -> Control:
	var panel := Panel.new()
	panel.position = Vector2(390, 180)
	panel.size = Vector2(500, 420)
	panel.add_theme_stylebox_override("panel", GrimUI.parchment())
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var heading := GrimUI.label(title, 32, GrimUI.title_font(), Color(0.28, 0.12, 0.08))
	heading.position = Vector2(28, 20)
	panel.add_child(heading)
	var y := 90.0
	for text in labels:
		var button := GrimUI.button(text, 420)
		button.position = Vector2(36, y)
		button.process_mode = Node.PROCESS_MODE_ALWAYS
		var captured := text
		button.pressed.connect(func() -> void: _menu_action(captured))
		panel.add_child(button)
		y += 70
	return panel


func _menu_action(text: String) -> void:
	Sfx.click()
	match text:
		"Resume":
			_pause_panel.visible = false
			get_tree().paused = false
		"Restart the fight":
			get_tree().paused = false
			_pause_panel.visible = false
			_debug_panel.visible = false
			App.go_battle()
		"Abandon the run":
			get_tree().paused = false
			App.go_menu()
		"Speed up":
			Engine.time_scale = 1.0 if Engine.time_scale > 3.0 else Engine.time_scale + 2.0
			App.tempo = Engine.time_scale
		"Instant win":
			get_tree().paused = false
			_debug_panel.visible = false
			_apply(CombatSim.force_victory(_state))
			_fighting = false
			_finish()
		"New seed":
			get_tree().paused = false
			App.prepare(randi() % 90000 + 1)
			App.go_starter()
