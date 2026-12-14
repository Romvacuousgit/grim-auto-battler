extends Node

func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GrimUI.theme()
	layer.add_child(root)
	var lane := (load("res://assets/models/lane/lane_demo.tscn") as PackedScene).instantiate()
	add_child(lane)
	for child in lane.get_node("Fighters").get_children():
		child.visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.015, 0.02, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GrimUI.full_rect(shade)
	root.add_child(shade)
	var title := GrimUI.banner("Credits", 360)
	title.position = Vector2(80, 28)
	root.add_child(title)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.position = Vector2(80, 110)
	body.size = Vector2(1100, 520)
	body.add_theme_font_override("normal_font", GrimUI.body_font())
	body.add_theme_font_size_override("normal_font_size", 20)
	body.add_theme_color_override("default_color", GrimUI.CREAM)
	body.text = "Icons by Lorc, Delapouite, sbed, Willdabeast, DarkZaitzev from game-icons.net, licensed CC BY 3.0.\n\nFonts: IM Fell English, Cinzel, Grenze Gotisch, Almendra, and UnifrakturCook, SIL Open Font License 1.1. Each family keeps its OFL.txt beside the files.\n\nCharacters and many props by Quaternius, CC0, via Poly Pizza. Lane graveyard pieces and UI panels by Kenney, CC0. Additional props by Kay Lousberg, CC0. Ground textures by ambientCG, CC0. Sounds by Kenney, StarNinjas, rubberduck, artisticdude, and Ogrebane, CC0.\n\nA full per-file list is in assets/LICENSES.md and CREDITS.md."
	root.add_child(body)
	var back := GrimUI.button("Back", 200)
	back.position = Vector2(80, 650)
	back.pressed.connect(func() -> void: App.go_menu())
	root.add_child(back)
