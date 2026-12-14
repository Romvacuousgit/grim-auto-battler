class_name Loadout
extends Control
## Drag items across the board and the stash. A bad drop snaps back.

const SLOT_W := 74.0
const SLOT_H := 108.0
const GAP := 6.0
const MAX_SLOTS := 10

var sell_enabled := false
var _origin := Vector2(16, 36)
var _stash_y := 168.0
var _sell := Rect2()
var _cards: Array[CardView] = []
var _selected := -1
var _ghost: CardView
var _dragging := false
var _press := Vector2.ZERO
var _drag_uid := -1
var _hover_slot := -1
var _hover_ok := false
var _status: Label


func build(host_status: Label = null) -> void:
	for child in get_children():
		child.queue_free()
	_cards.clear()
	_dragging = false
	_ghost = null
	_fit = null
	_status = host_status
	_origin = Vector2(16, 48)
	custom_minimum_size = Vector2(_origin.x * 2.0 + float(MAX_SLOTS) * SLOT_W + float(MAX_SLOTS - 1) * GAP, 360)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_stash_y = _origin.y + SLOT_H + 36.0
	_sell = Rect2(size.x - 150.0, 4.0, 136.0, 28.0) if sell_enabled else Rect2()
	for item in App.run.board:
		var card: ItemState = item
		_add_card(card, _socket_pos(card.slot))
	var x := _origin.x
	for item in App.run.stash:
		var kept: ItemState = item
		_add_card(kept, Vector2(x, _stash_y))
		x += kept.size * SLOT_W + GAP + 8.0
	queue_redraw()


func pose_for_shot() -> void:
	if _cards.is_empty():
		return
	var card := _cards[0]
	_begin(card)
	_hover_slot = 3
	_hover_ok = App.run.can_place(card.item.uid, 3) == ""
	_ghost.position = _socket_pos(3) + Vector2(18, -28)
	_ghost.modulate = Color(1, 1, 1, 0.8)
	_ghost.z_index = 30
	_paint_fit()
	queue_redraw()


func _add_card(item: ItemState, at: Vector2) -> void:
	var card := CardView.new()
	card.setup(item, "hero", SLOT_W, SLOT_H, GAP)
	card.position = at
	card.gui_input.connect(_on_card_input.bind(card))
	add_child(card)
	_cards.append(card)


func _gui_input(event: InputEvent) -> void:
	if _dragging:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var slot := _slot_at(event.position)
		if slot >= 0:
			click_slot(slot)
			accept_event()


func _socket_pos(index: int) -> Vector2:
	return Vector2(_origin.x + float(index) * (SLOT_W + GAP), _origin.y)


func _slot_at(local: Vector2) -> int:
	if local.y < _origin.y or local.y > _origin.y + SLOT_H:
		return -1
	var along := local.x - _origin.x
	var pitch := SLOT_W + GAP
	if along < 0.0:
		return -1
	var index := int(along / pitch)
	if index < 0 or index >= MAX_SLOTS:
		return -1
	var within := along - float(index) * pitch
	if within > SLOT_W:
		return -1
	return index


func _on_card_input(event: InputEvent, card: CardView) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.global_position
			_begin(card)
		else:
			_finish(event.global_position)


func _begin(card: CardView) -> void:
	_dragging = true
	_drag_uid = card.item.uid
	_selected = card.item.uid
	ItemTip.hide_item()
	_ghost = CardView.new()
	_ghost.setup(card.item, "hero", SLOT_W, SLOT_H, GAP)
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.modulate = Color(1, 1, 1, 0.86)
	_ghost.z_index = 20
	add_child(_ghost)
	_ghost.global_position = card.global_position


func _process(_delta: float) -> void:
	if not _dragging or _ghost == null:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _ghost.visible:
		return
	var mouse := get_global_mouse_position()
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_ghost.global_position = mouse - _ghost.size * 0.35
		var local := get_local_mouse_position()
		_hover_slot = _slot_at(local)
		_hover_ok = _hover_slot >= 0 and App.run.can_place(_drag_uid, _hover_slot) == ""
		_paint_fit()
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not _dragging:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_finish(event.global_position)


func _finish(at: Vector2) -> void:
	if not _dragging:
		return
	var moved := at.distance_to(_press) > 10.0
	var local: Vector2 = get_global_transform().affine_inverse() * at
	var uid := _drag_uid
	_dragging = false
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	if not moved:
		_selected = uid
		if _status != null:
			_status.text = "Selected. Click a socket, or drag."
		queue_redraw()
		return
	var err := ""
	if sell_enabled and _sell.has_point(local):
		err = App.run.sell(uid)
	elif local.y >= _stash_y - 8.0 and local.y <= _stash_y + SLOT_H + 8.0:
		err = App.run.to_stash(uid)
	else:
		var slot := _slot_at(local)
		if slot < 0:
			err = "snap"
		else:
			err = App.run.place(uid, slot)
	if err == "":
		if _status != null:
			_status.text = "Placed."
		_rebuild()
	else:
		if _status != null and err != "snap":
			_status.text = err
		else:
			if _status != null:
				_status.text = "It snaps back."
		queue_redraw()


func click_slot(slot: int) -> void:
	if _selected < 0:
		return
	var err := App.run.place(_selected, slot)
	if _status != null:
		_status.text = "Placed." if err == "" else err
	if err == "":
		_rebuild()


func _rebuild() -> void:
	var status := _status
	var selling := sell_enabled
	build(status)
	sell_enabled = selling


func _draw() -> void:
	var open := App.run.board_slots()
	draw_string(GrimUI.title_font(), Vector2(_origin.x, 22), "Board  %d / %d" % [App.run.filled_slots(), open], HORIZONTAL_ALIGNMENT_LEFT, 280, 16, Color(0.24, 0.12, 0.08))
	for index in MAX_SLOTS:
		var socket := Rect2(_socket_pos(index), Vector2(SLOT_W, SLOT_H))
		var locked := index >= open
		draw_rect(socket, Color(0.1, 0.06, 0.04, 0.35 if not locked else 0.18))
		var lip := Color(0.28, 0.16, 0.1, 0.8)
		var marked := _dragging and _hover_slot >= 0 and index >= _hover_slot and index < _hover_slot + _footprint()
		if marked:
			var wash := Color(0.2, 0.62, 0.28, 0.55) if _hover_ok else Color(0.72, 0.16, 0.12, 0.55)
			draw_rect(socket, wash)
			lip = wash.lightened(0.3)
		draw_rect(socket, lip, false, 3.0 if marked else 2.0)
		if locked:
			var level := _unlock(index)
			draw_string(GrimUI.body_font(), socket.position + Vector2(4, socket.size.y * 0.55), "Lv %d" % level, HORIZONTAL_ALIGNMENT_LEFT, socket.size.x - 8, 14, Color(0.35, 0.22, 0.14, 0.8))
	for item in App.run.board:
		var card: ItemState = item
		if card.size <= 1:
			continue
		var span := Rect2(_socket_pos(card.slot), Vector2(card.size * SLOT_W + float(card.size - 1) * GAP, SLOT_H))
		draw_rect(span.grow(2), Color(0.72, 0.52, 0.28, 0.9), false, 2.0)
	draw_string(GrimUI.title_font(), Vector2(_origin.x, _stash_y - 8), "Stash  %d / %d" % [App.run.stash.size(), App.run.stash_slots()], HORIZONTAL_ALIGNMENT_LEFT, 240, 16, Color(0.24, 0.12, 0.08))
	if sell_enabled:
		draw_rect(_sell, Color(0.42, 0.14, 0.1, 0.9))
		draw_rect(_sell, Color(0.85, 0.55, 0.28), false, 2.0)
		draw_string(GrimUI.strong_font(), _sell.position + Vector2(0, 20), "Sell", HORIZONTAL_ALIGNMENT_CENTER, _sell.size.x, 16, Color(0.95, 0.86, 0.68))


var _fit: ColorRect


func _paint_fit() -> void:
	if _fit != null:
		_fit.queue_free()
		_fit = null
	if not _dragging or _hover_slot < 0:
		return
	_fit = ColorRect.new()
	_fit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit.z_index = 18
	var span := _footprint()
	_fit.position = _socket_pos(_hover_slot)
	_fit.size = Vector2(float(span) * SLOT_W + float(span - 1) * GAP, SLOT_H)
	_fit.color = Color(0.25, 0.72, 0.32, 0.5) if _hover_ok else Color(0.75, 0.18, 0.14, 0.5)
	add_child(_fit)


func _footprint() -> int:
	var item := App.run._find(_drag_uid)
	return item.size if item != null else 1


func _unlock(index: int) -> int:
	for row in Catalog.rules["levels"]:
		if int(row["slots"]) > index:
			return int(row["level"])
	return 7
