class_name CardView
extends Control
## One spell card: frame, glyph, name, rule, and a cooldown sweep.

const SLOT_W := 86.0
const SLOT_H := 124.0
const GAP := 6.0

var skill_id: String = ""
var _veil: ColorRect
var _sweep: ShaderMaterial
var _edge: Color


func setup(skill: ItemState, side: String) -> void:
	skill_id = skill.card_id
	var width := skill.size * SLOT_W + float(skill.size - 1) * GAP
	custom_minimum_size = Vector2(width, SLOT_H)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge = GrimUI.BONE_DIM if side == "hero" else Color(0.55, 0.28, 0.22)
	var fill := Color(0.11, 0.07, 0.06, 0.94) if side == "hero" else Color(0.08, 0.05, 0.05, 0.94)

	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GrimUI.full_rect(frame)
	frame.add_theme_stylebox_override("panel", GrimUI.panel_style(fill, _edge, 2))
	add_child(frame)

	var glyph := CardGlyph.new()
	glyph.icon_name = skill.icon
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.set_anchors_preset(Control.PRESET_TOP_WIDE)
	glyph.offset_left = 8
	glyph.offset_right = -8
	glyph.offset_top = 8
	glyph.offset_bottom = 62
	add_child(glyph)
	var icon := TextureRect.new()
	icon.texture = GrimUI.skill_icon(skill.icon)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = Color(0.96, 0.84, 0.66)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_TOP_WIDE)
	icon.offset_left = 22
	icon.offset_right = -22
	icon.offset_top = 12
	icon.offset_bottom = 60
	add_child(icon)

	var title := GrimUI.label(skill.card_name, 15, GrimUI.title_font(), GrimUI.BONE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_top = -52
	title.offset_bottom = -30
	title.clip_text = true
	add_child(title)

	var rule := GrimUI.label(skill.rule, 14, GrimUI.strong_font(), GrimUI.BONE_DIM)
	rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rule.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	rule.offset_top = -30
	rule.offset_bottom = -14
	add_child(rule)

	_veil = ColorRect.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.color = Color(1, 1, 1, 1)
	GrimUI.full_rect(_veil)
	var shader: Shader = load("res://presentation/shaders/cooldown_sweep.gdshader")
	_sweep = ShaderMaterial.new()
	_sweep.shader = shader
	_sweep.set_shader_parameter("progress", 0.0)
	_veil.material = _sweep
	add_child(_veil)

	var pips := CardPips.new()
	pips.count = skill.size
	pips.tint = _edge
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	pips.offset_top = -14
	pips.offset_bottom = -2
	add_child(pips)
	set_progress(0.0)


func set_progress(fraction: float) -> void:
	if _sweep != null:
		_sweep.set_shader_parameter("progress", clampf(fraction, 0.0, 1.0))


func pulse() -> void:
	pivot_offset = size * 0.5
	scale = Vector2.ONE
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.06, 1.06), 0.08)
	tw.tween_property(self, "scale", Vector2.ONE, 0.14)


class CardGlyph extends Control:
	var icon_name: String = "bolt"

	func _draw() -> void:
		var center := size * 0.5
		var radius: float = minf(size.x, size.y) * 0.32
		var ink := _ink(icon_name)
		draw_circle(center, radius + 6.0, Color(0.03, 0.025, 0.02, 0.9))
		draw_arc(center, radius + 6.0, 0, TAU, 24, ink * Color(1, 1, 1, 0.8), 1.5, true)
		match icon_name:
			"bolt":
				var pts := PackedVector2Array([
					center + Vector2(-6, -16),
					center + Vector2(4, -2),
					center + Vector2(-2, -2),
					center + Vector2(8, 16),
					center + Vector2(-4, 2),
					center + Vector2(2, 2),
				])
				draw_colored_polygon(pts, ink)
			"frost":
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(0, -16),
					center + Vector2(12, 0),
					center + Vector2(0, 16),
					center + Vector2(-12, 0),
				]), ink)
				draw_line(center + Vector2(0, -10), center + Vector2(0, 10), Color(0.9, 0.96, 1), 1.5)
			"burn":
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(0, -16),
					center + Vector2(12, 6),
					center + Vector2(4, 6),
					center + Vector2(8, 16),
					center + Vector2(0, 8),
					center + Vector2(-8, 16),
					center + Vector2(-4, 6),
					center + Vector2(-12, 6),
				]), ink)
			"ward":
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(0, -16),
					center + Vector2(14, -6),
					center + Vector2(10, 14),
					center + Vector2(0, 8),
					center + Vector2(-10, 14),
					center + Vector2(-14, -6),
				]), ink)
			"strike":
				draw_line(center + Vector2(-12, 12), center + Vector2(12, -12), ink, 4.0)
				draw_line(center + Vector2(-4, -12), center + Vector2(12, -12), ink, 3.0)
				draw_line(center + Vector2(12, -12), center + Vector2(12, 4), ink, 3.0)
			"chill":
				draw_circle(center, 5, ink)
				for arm in 4:
					var dir := Vector2.from_angle(float(arm) * TAU / 4.0)
					draw_line(center + dir * 8, center + dir * 16, ink, 2.0)
			"slam":
				draw_arc(center + Vector2(0, 4), 14, PI * 1.05, PI * 1.95, 12, ink, 4.0, true)
				draw_line(center + Vector2(-8, 8), center + Vector2(0, 16), ink, 3.0)
				draw_line(center + Vector2(8, 8), center + Vector2(0, 16), ink, 3.0)
			_:
				draw_circle(center + Vector2(-5, 2), 4, ink)
				draw_circle(center + Vector2(6, 2), 4, ink)
				draw_line(center + Vector2(-2, 10), center + Vector2(8, 6), ink, 2.0)

	func _ink(kind: String) -> Color:
		match kind:
			"frost", "chill":
				return GrimUI.FROST
			"ward":
				return GrimUI.BONE
			"burn", "bolt":
				return GrimUI.EMBER
			_:
				return Color(0.78, 0.32, 0.26)


class CardPips extends Control:
	var count: int = 1
	var tint: Color = GrimUI.BONE_DIM

	func _draw() -> void:
		var gap := 8.0
		var total := float(count - 1) * gap
		var start := size.x * 0.5 - total * 0.5
		for index in count:
			draw_circle(Vector2(start + float(index) * gap, size.y * 0.5), 2.2, tint)
