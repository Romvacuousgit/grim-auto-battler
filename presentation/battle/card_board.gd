class_name CardBoard
extends Control
## Wide carved board. Every socket is visible. Locked player sockets are dim.

var _cards: Dictionary = {}
var _status: Label
var _slots: int = 10
var _open_slots: int = 10
var _slot_w := 100.0
var _slot_h := 240.0
var _gap := 8.0
var _origin := Vector2(18, 22)


func build(entity: Fighter, side: String, open_slots: int, socket_count: int, board_size: Vector2) -> void:
	for child in get_children():
		child.queue_free()
	_cards.clear()
	_slots = maxi(socket_count, 1)
	_open_slots = _slots if side == "enemy" else clampi(open_slots, 1, _slots)
	custom_minimum_size = board_size
	size = board_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gap = 8.0
	var inner := board_size.x - _origin.x * 2.0
	_slot_w = (inner - _gap * float(_slots - 1)) / float(_slots)
	_slot_h = board_size.y - _origin.y - 16.0
	for item in entity.items:
		var piece: ItemState = item
		if piece.slot < 0 or piece.slot >= _slots:
			continue
		var card := CardView.new()
		card.setup(piece, side, _slot_w, _slot_h, _gap)
		card.skill_id = str(piece.uid)
		card.position = _socket_pos(piece.slot)
		add_child(card)
		_cards[str(piece.uid)] = card
	refresh(entity)
	queue_redraw()


func refresh(entity: Fighter) -> void:
	if _status == null:
		return
	var tags: PackedStringArray = []
	if entity.shield > 0:
		tags.append("Shield %d" % entity.shield)
	if entity.burn > 0:
		tags.append("Burn %d" % entity.burn)
	_status.text = "   ".join(tags)


func set_progress(skill_id: String, fraction: float) -> void:
	if _cards.has(skill_id):
		(_cards[skill_id] as CardView).set_progress(fraction)


func pulse(skill_id: String) -> void:
	if _cards.has(skill_id):
		(_cards[skill_id] as CardView).pulse()


func card_center(skill_id: String) -> Vector2:
	if not _cards.has(skill_id):
		return global_position + size * 0.5
	var card := _cards[skill_id] as CardView
	return card.get_global_rect().get_center()


func _socket_pos(index: int) -> Vector2:
	return Vector2(_origin.x + float(index) * (_slot_w + _gap), _origin.y)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.10, 0.065, 0.045, 0.96))
	draw_rect(rect.grow(-5), Color(0.05, 0.032, 0.025, 0.98))
	draw_rect(rect, Color(0.55, 0.42, 0.26), false, 4.0)
	draw_rect(rect.grow(-6), Color(0.28, 0.2, 0.14), false, 2.0)
	draw_rect(rect.grow(-10), Color(0.62, 0.5, 0.32, 0.7), false, 1.0)
	for corner in [Vector2(12, 12), Vector2(size.x - 12, 12), Vector2(12, size.y - 12), Vector2(size.x - 12, size.y - 12)]:
		draw_circle(corner, 5.5, Color(0.72, 0.58, 0.34))
		draw_arc(corner, 8.0, 0, TAU, 16, Color(0.35, 0.24, 0.16), 1.5, true)
	for index in _slots:
		var socket := Rect2(_socket_pos(index), Vector2(_slot_w, _slot_h))
		var locked := index >= _open_slots
		var well := Color(0.02, 0.015, 0.012, 0.92)
		var lip := Color(0.34, 0.24, 0.16, 0.95)
		if locked:
			well.a = 0.55
			lip = Color(0.16, 0.12, 0.1, 0.55)
		draw_rect(socket, well)
		draw_rect(socket, lip, false, 2.0)
		if locked:
			draw_line(socket.position + Vector2(10, 10), socket.end - Vector2(10, 10), Color(0.2, 0.14, 0.1, 0.45), 1.5)
