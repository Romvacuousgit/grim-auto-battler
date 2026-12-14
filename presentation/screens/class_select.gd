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
	var title := GrimUI.label("Choose a calling", 42, GrimUI.title_font(), Color(0.93, 0.86, 0.72))
	title.position = Vector2(360, 28)
	root.add_child(title)
	_plaque(root, Vector2(70, 110), "Mage", "res://assets/ui/portraits/hero_occultist.png", "Robes, a staff, and whatever the road will sell. The lane does the walking.", false)
	_plaque(root, Vector2(470, 110), "Knight", "res://assets/ui/portraits/hero_warrior.png", "Sealed. The oath is not yours yet.", true)
	_plaque(root, Vector2(870, 110), "Rogue", "res://assets/ui/portraits/hero_rogue.png", "Sealed. The knife stays in the dark.", true)
	var go := GrimUI.button("Take the staff", 320)
	go.position = Vector2(480, 620)
	go.pressed.connect(func() -> void:
		Sfx.click()
		App.prepare(int(Time.get_unix_time_from_system()) % 100000 + 1)
		App.go_starter()
	)
	root.add_child(go)
	if OS.get_environment("ASHMARCH_CAPTURE") == "class":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		GrimUI.save_shot(self, "class_select.png")
		get_tree().quit()


func _plaque(root: Control, at: Vector2, title: String, portrait: String, blurb: String, sealed: bool) -> void:
	var panel := Panel.new()
	panel.position = at
	panel.size = Vector2(340, 480)
	panel.add_theme_stylebox_override("panel", GrimUI.parchment())
	if sealed:
		panel.modulate = Color(0.55, 0.55, 0.55)
	root.add_child(panel)
	var face := TextureRect.new()
	face.texture = load(portrait)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.position = Vector2(70, 24)
	face.size = Vector2(200, 200)
	panel.add_child(face)
	var name := GrimUI.label(title, 32, GrimUI.title_font(), Color(0.28, 0.13, 0.08))
	name.position = Vector2(24, 230)
	panel.add_child(name)
	var body := GrimUI.label(blurb, 18, GrimUI.body_font(), Color(0.33, 0.2, 0.12))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.position = Vector2(24, 280)
	body.size = Vector2(290, 120)
	panel.add_child(body)
	if sealed:
		var lock := GrimUI.label("SEALED", 22, GrimUI.title_font(), Color(0.35, 0.16, 0.12))
		lock.position = Vector2(24, 420)
		panel.add_child(lock)


func _lane() -> void:
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.queue_free()
