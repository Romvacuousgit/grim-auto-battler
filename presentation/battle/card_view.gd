class_name CardView
extends Control
## Item card: tier-coloured ground, icon, a small number, cooldown sweep.
## Hover opens the shared tooltip. No title text on the face.

const SLOT_W := 78.0
const SLOT_H := 108.0
const GAP := 8.0

const TIER_EDGE := {
	0: Color(0.62, 0.38, 0.18),
	1: Color(0.78, 0.82, 0.86),
	2: Color(0.92, 0.72, 0.28),
	3: Color(0.78, 0.95, 1.0),
}
const TIER_FILL := {
	0: Color(0.22, 0.12, 0.07, 0.94),
	1: Color(0.16, 0.17, 0.2, 0.94),
	2: Color(0.24, 0.16, 0.05, 0.94),
	3: Color(0.08, 0.14, 0.18, 0.94),
}

var skill_id: String = ""
var item: ItemState
var _veil: ColorRect
var _sweep: ShaderMaterial
var _glow: ColorRect
var _tier: int = 0


func setup(skill: ItemState, _side: String = "") -> void:
	item = skill
	skill_id = skill.card_id
	_tier = skill.tier
	var width := skill.size * SLOT_W + float(skill.size - 1) * GAP
	custom_minimum_size = Vector2(width, SLOT_H)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var edge: Color = TIER_EDGE.get(skill.tier, TIER_EDGE[0])
	var fill: Color = TIER_FILL.get(skill.tier, TIER_FILL[0])

	_glow = ColorRect.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.color = Color(edge.r, edge.g, edge.b, 0.35)
	_glow.position = Vector2(-3, -3)
	_glow.size = size + Vector2(6, 6)
	add_child(_glow)

	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GrimUI.full_rect(frame)
	frame.add_theme_stylebox_override("panel", GrimUI.panel_style(fill, edge, 2))
	add_child(frame)

	var icon := TextureRect.new()
	icon.texture = GrimUI.skill_icon(skill.icon)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = edge.lightened(0.35)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 14
	icon.offset_right = -14
	icon.offset_top = 10
	icon.offset_bottom = -28
	add_child(icon)

	if skill.badge != "":
		var number := GrimUI.label(skill.badge, 16, GrimUI.title_font(), edge.lightened(0.2))
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		number.offset_top = -26
		number.offset_bottom = -4
		number.offset_right = -8
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(number)

	_veil = ColorRect.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.color = Color(1, 1, 1, 1)
	GrimUI.full_rect(_veil)
	var shader: Shader = load("res://presentation/shaders/cooldown_sweep.gdshader")
	_sweep = ShaderMaterial.new()
	_sweep.shader = shader
	_sweep.set_shader_parameter("progress", 1.0)
	_veil.material = _sweep
	add_child(_veil)
	set_progress(1.0)
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)


func _process(_delta: float) -> void:
	if _tier != 3 or _glow == null:
		return
	var pulse := 0.25 + 0.25 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 280.0))
	_glow.color.a = pulse


func set_progress(fraction: float) -> void:
	if _sweep != null:
		_sweep.set_shader_parameter("progress", clampf(fraction, 0.0, 1.0))


func pulse() -> void:
	pivot_offset = size * 0.5
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.06, 1.06), 0.08)
	tw.tween_property(self, "scale", Vector2.ONE, 0.14)


func _on_enter() -> void:
	if item != null:
		ItemTip.show_item(item, get_global_rect().position + Vector2(size.x + 8, 0))


func _on_exit() -> void:
	ItemTip.hide_item()
