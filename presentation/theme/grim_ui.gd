class_name GrimUI
extends RefCounted
## Shared colors, type, and controls. Every visible control should come
## through here so the game never falls back to the engine's default chrome.

const INK := Color(0.045, 0.04, 0.035, 0.92)
const PANEL := Color(0.07, 0.055, 0.048, 0.9)
const BONE := Color(0.86, 0.78, 0.64)
const BONE_DIM := Color(0.62, 0.54, 0.44)
const EMBER := Color(0.86, 0.48, 0.24)
const BLOOD := Color(0.55, 0.16, 0.13)
const FROST := Color(0.62, 0.78, 0.82)
const HP := Color(0.62, 0.18, 0.15)
const SHIELD := Color(0.74, 0.8, 0.84)
const SLOT := Color(0.1, 0.08, 0.07, 0.55)

static var _title: Font
static var _body: Font
static var _body_strong: Font
static var _theme: Theme


static func title_font() -> Font:
	if _title == null:
		var base: Font = load("res://assets/fonts/Cinzel/Cinzel-VF.ttf")
		var variation := FontVariation.new()
		variation.base_font = base
		variation.variation_opentype = {"wght": 640}
		_title = variation
	return _title


static func body_font() -> Font:
	if _body == null:
		_body = load("res://assets/fonts/IM-Fell-English/IMFeENrm28P.ttf")
	return _body


static func strong_font() -> Font:
	if _body_strong == null:
		_body_strong = load("res://assets/fonts/Cinzel/Cinzel-VF.ttf")
	return _body_strong


static func theme() -> Theme:
	if _theme == null:
		var made := Theme.new()
		made.default_font = body_font()
		made.default_font_size = 18
		made.set_color("font_color", "Label", BONE)
		made.set_color("font_color", "Button", BONE)
		made.set_font("font", "Label", body_font())
		made.set_font("font", "Button", strong_font())
		_theme = made
	return _theme


static func label(text: String, size: int, font: Font, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.theme = theme()
	node.add_theme_font_override("font", font)
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func button(text: String, wide: float = 280.0) -> Button:
	var node := Button.new()
	node.text = text
	node.theme = theme()
	node.focus_mode = Control.FOCUS_ALL
	node.custom_minimum_size = Vector2(wide, 52)
	node.add_theme_font_override("font", strong_font())
	node.add_theme_font_size_override("font_size", 20)
	var ink := Color(0.24, 0.14, 0.09)
	node.add_theme_color_override("font_color", ink)
	node.add_theme_color_override("font_hover_color", Color(0.12, 0.06, 0.04))
	node.add_theme_color_override("font_pressed_color", ink)
	node.add_theme_color_override("font_focus_color", ink)
	var normal := _nine("res://assets/ui/kenney_rpg_expansion/PNG/buttonLong_brown.png")
	var hover := _nine("res://assets/ui/kenney_rpg_expansion/PNG/buttonLong_brown.png")
	var pressed := _nine("res://assets/ui/kenney_rpg_expansion/PNG/buttonLong_brown_pressed.png")
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", pressed)
	node.add_theme_stylebox_override("focus", hover)
	node.add_theme_stylebox_override("disabled", _plate(Color(0.06, 0.05, 0.05, 0.7), Color(0.3, 0.27, 0.24)))
	return node


static func panel_style(fill: Color, edge: Color, edge_width: int = 1) -> StyleBoxFlat:
	return _plate(fill, edge, edge_width)


static func line_edit() -> LineEdit:
	var node := LineEdit.new()
	node.theme = theme()
	node.custom_minimum_size = Vector2(148, 40)
	node.alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_font_override("font", strong_font())
	node.add_theme_font_size_override("font_size", 18)
	node.add_theme_color_override("font_color", BONE)
	node.add_theme_color_override("font_placeholder_color", BONE_DIM)
	node.add_theme_color_override("caret_color", EMBER)
	var box := _plate(Color(0.04, 0.035, 0.03, 0.95), BONE_DIM)
	node.add_theme_stylebox_override("normal", box)
	node.add_theme_stylebox_override("focus", _plate(Color(0.08, 0.05, 0.04, 0.98), EMBER))
	return node


static func full_rect(node: Control) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = 0
	node.offset_top = 0
	node.offset_right = 0
	node.offset_bottom = 0


static func vignette() -> ColorRect:
	var node := ColorRect.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.color = Color(1, 1, 1, 1)
	var shader: Shader = load("res://presentation/shaders/vignette.gdshader")
	var material := ShaderMaterial.new()
	material.shader = shader
	node.material = material
	full_rect(node)
	return node


static func save_shot(host: Node, filename: String) -> void:
	var directory := OS.get_environment("ASHMARCH_SHOT_DIR")
	if directory == "":
		directory = ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(directory)
	var image := host.get_viewport().get_texture().get_image()
	var path := directory.path_join(filename)
	image.save_png(path)
	print("SHOT ", path)


static func parchment() -> StyleBoxTexture:
	return _nine("res://assets/ui/kenney_rpg_expansion/PNG/panel_brown.png")


static func skill_icon(stem: String) -> Texture2D:
	var mapped := {
		"burn": "burn_embers", "frost": "freeze_snowflake", "ward": "shield_guard",
		"bolt": "strike_slash", "strike": "strike_heavy", "haste": "haste_lightning",
	}
	var file_name: String = str(mapped.get(stem, "summon_staff"))
	return load("res://assets/icons/skills/%s.png" % file_name)


static func stat_icon(stem: String) -> Texture2D:
	return load("res://assets/icons/stats/%s.png" % stem)


static func _nine(path: String) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(path)
	box.texture_margin_left = 14
	box.texture_margin_right = 14
	box.texture_margin_top = 14
	box.texture_margin_bottom = 14
	box.set_content_margin_all(10)
	return box


static func _plate(fill: Color, edge: Color, edge_width: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(edge_width)
	box.set_corner_radius_all(2)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 8
	return box
