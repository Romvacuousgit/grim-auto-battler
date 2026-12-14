extends Node

func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GrimUI.theme()
	layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.035)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var title := GrimUI.label("Credits", 42, GrimUI.title_font(), Color(0.9, 0.82, 0.68))
	title.position = Vector2(80, 36)
	root.add_child(title)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.position = Vector2(80, 110)
	body.size = Vector2(1100, 520)
	body.add_theme_font_override("normal_font", GrimUI.body_font())
	body.add_theme_font_size_override("normal_font_size", 20)
	body.add_theme_color_override("default_color", Color(0.82, 0.74, 0.62))
	body.text = "Icons by Lorc, Delapouite, sbed, Willdabeast, DarkZaitzev from game-icons.net, licensed CC BY 3.0.\n\nFonts: IM Fell English, Cinzel, Grenze Gotisch, Almendra, and UnifrakturCook, SIL Open Font License 1.1. Each family keeps its OFL.txt beside the files.\n\nCharacters and many props by Quaternius, CC0, via Poly Pizza. Lane graveyard pieces and UI panels by Kenney, CC0. Additional props by Kay Lousberg, CC0. Ground textures by ambientCG, CC0. Sounds by Kenney, StarNinjas, rubberduck, artisticdude, and Ogrebane, CC0.\n\nA full per-file list is in assets/LICENSES.md and CREDITS.md."
	root.add_child(body)
	var back := GrimUI.button("Back", 200)
	back.position = Vector2(80, 650)
	back.pressed.connect(func() -> void: App.go_menu())
	root.add_child(back)
