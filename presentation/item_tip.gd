extends CanvasLayer
## Hover tooltip for any item card. Values are already tier-scaled on the item.

var _panel: Panel
var _title: Label
var _body: Label
var pinned := false
var upgrade_preview := false


func _ready() -> void:
	layer = 80
	_panel = Panel.new()
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", GrimUI.panel_style(Color(0.93, 0.84, 0.66, 0.98), Color(0.28, 0.14, 0.08), 3))
	_panel.size = Vector2(340, 210)
	add_child(_panel)
	_title = GrimUI.label("", 20, GrimUI.title_font(), Color(0.28, 0.12, 0.08))
	_title.position = Vector2(16, 12)
	_title.size = Vector2(308, 28)
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_panel.add_child(_title)
	_body = GrimUI.label("", 16, GrimUI.body_font(), Color(0.3, 0.18, 0.1))
	_body.position = Vector2(16, 46)
	_body.size = Vector2(308, 150)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_body)


func show_item(item: ItemState, anchor: Rect2) -> void:
	if item == null:
		return
	var cd := "Passive" if item.cd_us <= 0 else "%.1f s" % (float(item.cd_us) / 1000000.0)
	var dps := ItemRates.damage_per_second(item)
	var sps := ItemRates.shield_per_second(item)
	var rates := ""
	if dps > 0.0:
		rates += "\n%.1f damage / s" % dps
	if sps > 0.0:
		rates += "\n%.1f shield / s" % sps
	_title.text = item.card_name
	var extra := ""
	if upgrade_preview and item.tier < 3:
		var nxt := Catalog.make_item(item.card_id, Catalog.tier_name(item.tier + 1), 0, 0)
		extra = "\n\nNext, %s:\n%s" % [nxt.tier_name.capitalize(), nxt.rule]
	elif upgrade_preview:
		extra = "\n\nAlready diamond."
	_body.text = "%s  ·  %d slot%s  ·  %s%s\n%s\n%s%s" % [
		item.tier_name.capitalize(),
		item.size,
		"" if item.size == 1 else "s",
		cd,
		rates,
		item.rule,
		item.flavor,
		extra,
	]
	_panel.size.y = 280 if extra != "" else 210
	_panel.visible = true
	_panel.position = _clear_of(anchor)


func _clear_of(anchor: Rect2) -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var gap := 14.0
	var candidates: Array[Vector2] = [
		Vector2(anchor.end.x + gap, anchor.position.y),
		Vector2(anchor.position.x - _panel.size.x - gap, anchor.position.y),
		Vector2(anchor.position.x, anchor.end.y + gap),
		Vector2(anchor.position.x, anchor.position.y - _panel.size.y - gap),
	]
	for candidate in candidates:
		var pos: Vector2 = candidate
		pos.x = clampf(pos.x, 8.0, maxf(8.0, view.x - _panel.size.x - 8.0))
		pos.y = clampf(pos.y, 8.0, maxf(8.0, view.y - _panel.size.y - 8.0))
		var tip := Rect2(pos, _panel.size)
		if not tip.intersects(anchor.grow(4.0)):
			return pos
	return Vector2(8, 8)


func hide_item() -> void:
	if pinned:
		return
	_panel.visible = false
