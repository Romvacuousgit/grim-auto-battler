class_name CardView
extends Control
## Item card: tier-coloured ground, a large icon, one number, cooldown sweep.

const SLOT_W := 78.0
const SLOT_H := 108.0
const GAP := 8.0

const TIER_EDGE := {
	0: Color(0.72, 0.42, 0.18),
	1: Color(0.82, 0.86, 0.92),
	2: Color(0.95, 0.74, 0.28),
	3: Color(0.78, 0.96, 1.0),
}
const TIER_FILL := {
	0: Color(0.20, 0.10, 0.06, 0.96),
	1: Color(0.14, 0.16, 0.2, 0.96),
	2: Color(0.22, 0.14, 0.04, 0.96),
	3: Color(0.07, 0.13, 0.18, 0.96),
}

var skill_id: String = ""
var item: ItemState
var _veil: ColorRect
var _sweep: ShaderMaterial
var _tier: int = 0
var _edge: Color = TIER_EDGE[0]
var _used_w := SLOT_W
var _used_gap := GAP


func setup(skill: ItemState, _side: String = "", slot_w: float = -1.0, slot_h: float = -1.0, gap: float = -1.0) -> void:
	item = skill
	skill_id = skill.card_id
	_tier = skill.tier
	_edge = TIER_EDGE.get(skill.tier, TIER_EDGE[0])
	_used_w = SLOT_W if slot_w < 0.0 else slot_w
	var used_h := SLOT_H if slot_h < 0.0 else slot_h
	_used_gap = GAP if gap < 0.0 else gap
	var width := float(skill.size) * _used_w + float(skill.size - 1) * _used_gap
	custom_minimum_size = Vector2(width, used_h)
	size = custom_minimum_size
	offset_right = offset_left + width
	offset_bottom = offset_top + used_h
	mouse_filter = Control.MOUSE_FILTER_STOP
	var big := used_h >= 160.0
	var icon := TextureRect.new()
	icon.texture = GrimUI.skill_icon(skill.icon)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = _edge.lightened(0.42)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	var pad := 22.0 if big else 12.0
	icon.offset_left = pad
	icon.offset_right = -pad
	icon.offset_top = pad
	icon.offset_bottom = -(46.0 if big else 28.0)
	add_child(icon)
	if skill.badge != "":
		var number := GrimUI.label(skill.badge, 28 if big else 16, GrimUI.title_font(), _edge.lightened(0.25))
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		number.offset_top = -42 if big else -24
		number.offset_bottom = -8
		number.offset_right = -12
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
	queue_redraw()


func _process(_delta: float) -> void:
	if _tier == 3:
		queue_redraw()


func _draw() -> void:
	var fill: Color = TIER_FILL.get(_tier, TIER_FILL[0])
	var edge := _edge
	var glow := 0.34
	if _tier == 3:
		var shimmer := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 240.0)
		edge = edge.lerp(Color(0.95, 1.0, 1.0), 0.45 * shimmer)
		glow = 0.28 + 0.35 * shimmer
	draw_rect(Rect2(Vector2(-7, -7), size + Vector2(14, 14)), Color(edge.r, edge.g, edge.b, glow))
	draw_rect(Rect2(Vector2.ZERO, size), fill)
	var thick := 6.0 if size.y >= 160.0 else 3.0
	draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), edge, false, thick)
	draw_rect(Rect2(Vector2(thick + 4.0, thick + 4.0), size - Vector2(thick + 4.0, thick + 4.0) * 2.0), Color(edge.r, edge.g, edge.b, 0.45), false, 1.5)
	if item == null:
		return
	var pip_y := size.y - 14.0
	for index in item.size:
		var cx := (float(index) + 0.5) * _used_w + float(index) * _used_gap
		draw_circle(Vector2(cx, pip_y), 4.0, edge.lightened(0.35))
	if item.size > 1:
		draw_string(GrimUI.strong_font(), Vector2(size.x - 36.0, 20.0), "x%d" % item.size, HORIZONTAL_ALIGNMENT_RIGHT, 28.0, 14, edge.lightened(0.4))
	if item.cd_us > 0:
		var cd := "%.0fs" % (float(item.cd_us) / 1000000.0)
		draw_string(GrimUI.strong_font(), Vector2(8, 18), cd, HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, 13, edge.lightened(0.35))


func set_progress(fraction: float) -> void:
	if _sweep != null:
		_sweep.set_shader_parameter("progress", clampf(fraction, 0.0, 1.0))


func pulse() -> void:
	pivot_offset = size * 0.5
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.04, 1.04), 0.08)
	tw.tween_property(self, "scale", Vector2.ONE, 0.14)


func _on_enter() -> void:
	if item != null:
		ItemTip.show_item(item, get_global_rect())


func _on_exit() -> void:
	ItemTip.hide_item()
