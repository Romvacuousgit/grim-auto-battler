extends CanvasLayer
## Hover tooltip for any item card. Values are already tier-scaled on the item.

var _panel: Panel
var _title: Label
var _body: Label
var pinned := false


func _ready() -> void:
	layer = 80
	_panel = Panel.new()
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", GrimUI.parchment())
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


func show_item(item: ItemState, at: Vector2) -> void:
	if item == null:
		return
	var cd := "Passive" if item.cd_us <= 0 else "%.1f s" % (float(item.cd_us) / 1000000.0)
	_title.text = item.card_name
	_body.text = "%s  ·  %d slot%s  ·  %s\n%s\n%s" % [
		item.tier_name.capitalize(),
		item.size,
		"" if item.size == 1 else "s",
		cd,
		item.rule,
		item.flavor,
	]
	_panel.visible = true
	var view := get_viewport().get_visible_rect().size
	var pos := at
	if pos.x + _panel.size.x > view.x - 8:
		pos.x = view.x - _panel.size.x - 8
	if pos.y + _panel.size.y > view.y - 8:
		pos.y = view.y - _panel.size.y - 8
	_panel.position = pos


func hide_item() -> void:
	if pinned:
		return
	_panel.visible = false
