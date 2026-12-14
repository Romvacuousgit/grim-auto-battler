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
	var camera := lane.get_node("Camera") as Camera3D
	camera.position = Vector3(0, 2.6, 16.5)
	camera.fov = 48
	var mount: Node3D = lane.get_node("Fighters")
	for child in mount.get_children():
		child.visible = false
	_hero = UnitAvatar.new()
	mount.add_child(_hero)
	_hero.setup("occultist")
	_hero.position = Vector3(-3.2, 0, 0)
	_hero.face_hero()
	var enemy_id := App.run.pending_enemy if App.run.pending_enemy != "" else str(Catalog.rules["opening_enemy"])
	var echo := App.run.is_echo_fight() and App.run.has_echo()
	if echo:
		enemy_id = "ghost"
	elif App.run.is_echo_fight():
		enemy_id = str(Catalog.rules["boss_enemy"])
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
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var veil_shader: Shader = load("res://presentation/shaders/battle_veil.gdshader")
	var veil_mat := ShaderMaterial.new()
	veil_mat.shader = veil_shader
	veil.material = veil_mat
	root.add_child(veil)
	var enemy: Fighter = _state["enemy"]
	var hero: Fighter = _state["hero"]
	_enemy_board = CardBoard.new()
	root.add_child(_enemy_board)
	_hero_board = CardBoard.new()
	root.add_child(_hero_board)
	var divider := BoardDivider.new()
	root.add_child(divider)
	_enemy_portrait = PortraitFrame.new()
	root.add_child(_enemy_portrait)
	_enemy_portrait.setup(UnitAvatar.key_for_enemy(enemy_id), enemy.fighter_name, true, echo)
	_hero_portrait = PortraitFrame.new()
	root.add_child(_hero_portrait)
	_hero_portrait.setup("occultist", hero.fighter_name, false)
	_place_duel(divider)
	_corner(root, Vector2(12, 8), "Purse", "%d gold" % App.run.gold, "Level %d" % App.run.level())
	_corner(root, Vector2(12, 656), "Stash", "%d kept" % App.run.stash.size(), "%d slots" % App.run.board_slots())
	var hint := GrimUI.label("Esc pause     F9 debug", 14, GrimUI.body_font(), Color(0.75, 0.66, 0.52, 0.8))
	hint.position = Vector2(1040, 8)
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
	var opening := App.run.phase == "opening"
	_fighting = not opening
	if opening:
		var begin := GrimUI.button("Begin the fight", 320)
		begin.position = Vector2(480, 330)
		begin.pressed.connect(func() -> void:
			Sfx.click()
			begin.visible = false
			_fighting = true
		)
		root.add_child(begin)
	var cap := OS.get_environment("ASHMARCH_CAPTURE")
	if cap == "prefight":
		_fighting = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "prefight.png")
		get_tree().quit()
	if cap == "skillbar":
		_fighting = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "skillbar.png")
		get_tree().quit()
	if cap == "echo":
		_fighting = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "echo.png")
		get_tree().quit()
	if cap == "combat" or cap == "boss":
		_fighting = true
		for _i in 30:
			_apply(CombatSim.step(_state))
		var shown: Fighter = _state["hero"]
		if shown.shield <= 0:
			shown.shield = 12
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


func _place_duel(divider: Control) -> void:
	var view := get_viewport().get_visible_rect().size
	var portrait_h := _enemy_portrait.size.y
	var gap := 26.0
	var board_h := (view.y - portrait_h * 2.0 - gap) * 0.5
	var board_size := Vector2(view.x - 28.0, board_h)
	var enemy: Fighter = _state["enemy"]
	var hero: Fighter = _state["hero"]
	_enemy_board.build(enemy, "enemy", 10, 10, board_size)
	_enemy_board.position = Vector2(14, portrait_h)
	_hero_board.build(hero, "hero", App.run.board_slots(), 10, board_size)
	_hero_board.position = Vector2(14, portrait_h + board_h + gap)
	divider.position = Vector2(14, portrait_h + board_h)
	divider.size = Vector2(board_size.x, gap)
	_enemy_portrait.position = Vector2((view.x - _enemy_portrait.size.x) * 0.5, 0)
	_hero_portrait.position = Vector2((view.x - _hero_portrait.size.x) * 0.5, view.y - portrait_h)
	var skills := GrimUI.skill_bar()
	skills.position = _hero_portrait.position + Vector2(_hero_portrait.size.x + 12, 40)
	_hero_portrait.get_parent().add_child(skills)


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
		_hero_portrait.set_hp(hero.hp, hero.max_hp, hero.shield)
	if _enemy_portrait != null:
		_enemy_portrait.set_hp(enemy.hp, enemy.max_hp, enemy.shield)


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


func _corner(root: Control, at: Vector2, title: String, line_a: String, line_b: String) -> void:
	var panel := CornerPlate.new()
	panel.position = at
	panel.size = Vector2(168, 64)
	panel.title = title
	panel.line_a = line_a
	panel.line_b = line_b
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)


func _menu_panel(title: String, labels: PackedStringArray) -> Control:
	var panel := Panel.new()
	panel.position = Vector2(390, 180)
	panel.size = Vector2(500, 420)
	panel.add_theme_stylebox_override("panel", GrimUI.dark_plate())
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var heading := GrimUI.cream(title, 32, GrimUI.title_font())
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


class BoardDivider extends Control:
	func _draw() -> void:
		var y := size.y * 0.5
		draw_line(Vector2(8, y - 3), Vector2(size.x - 8, y - 3), Color(0.55, 0.4, 0.22, 0.9), 2.0)
		draw_line(Vector2(8, y + 3), Vector2(size.x - 8, y + 3), Color(0.35, 0.24, 0.16, 0.8), 1.0)


class CornerPlate extends Control:
	var title := ""
	var line_a := ""
	var line_b := ""

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.09, 0.06, 0.04, 0.92))
		draw_rect(rect, Color(0.55, 0.4, 0.22), false, 2.0)
		var font := GrimUI.title_font()
		draw_string(font, Vector2(10, 20), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 14, Color(0.78, 0.64, 0.4))
		draw_string(GrimUI.body_font(), Vector2(10, 40), line_a, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 15, Color(0.93, 0.86, 0.72))
		draw_string(GrimUI.body_font(), Vector2(10, 58), line_b, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 14, Color(0.75, 0.66, 0.52))
