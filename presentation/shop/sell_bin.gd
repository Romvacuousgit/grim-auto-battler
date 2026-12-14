class_name SellBin
extends Control
## Framed coin-bin. Shows what a dragged item would pay.

var preview := 0


func _ready() -> void:
	custom_minimum_size = Vector2(168, 132)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_preview(amount: int) -> void:
	if preview == amount:
		return
	preview = amount
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.1, 0.06, 0.04, 0.94))
	draw_rect(rect, Color(0.86, 0.68, 0.32), false, 3.0)
	var font := GrimUI.title_font()
	draw_string(font, Vector2(1, 37), "Sell", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(0, 36), "Sell", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, GrimUI.CREAM)
	var line := "Drag an item in" if preview <= 0 else "+%d gold" % preview
	draw_string(GrimUI.body_font(), Vector2(1, 78), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0, 0, 0, 0.8))
	draw_string(GrimUI.body_font(), Vector2(0, 77), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.95, 0.78, 0.4))
