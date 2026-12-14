class_name Loadout
extends Control
## Drag items across the board and the stash. A bad drop snaps back.

const MAX_SLOTS := 10
const STASH_H := 112.0

var sell_enabled := false
var sell_bin: Control
var discard_bin: Control
var upgrade_mode := ""
var _grab := Vector2.ZERO
var _stash_mark: ColorRect
var _origin := Vector2(18, 52)
var _stash_y := 240.0
var _slot_w := 74.0
var _slot_h := 160.0
var _gap := 8.0
var _board_w := 900.0
var _card_h := 160.0
var _cards: Array[CardView] = []
var _selected := -1
var _ghost: CardView
var _dragging := false
var _press := Vector2.ZERO
var _drag_uid := -1
var _hover_slot := -1
var _hover_ok := false
var _status: Label


func build(host_status: Label = null, card_h: float = 168.0, board_w: float = 900.0) -> void:
	for child in get_children():
		child.queue_free()
	_cards.clear()
	_dragging = false
	_ghost = null
	_fit = null
	_status = host_status
	_card_h = card_h
	_board_w = board_w
	_gap = 8.0
	_slot_h = card_h
	_slot_w = (_board_w - 36.0 - _gap * float(MAX_SLOTS - 1)) / float(MAX_SLOTS)
	_origin = Vector2(18, 56)
	_stash_y = _origin.y + _slot_h + 64.0
	var extra := 188.0 if sell_enabled else 0.0
	custom_minimum_size = Vector2(_board_w + extra, _stash_y + STASH_H + 20.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	for item in App.run.board:
		var card: ItemState = item
		_add_card(card, _socket_pos(card.slot), _slot_h)
	var cursor := _origin.x
	for item in App.run.stash:
		var kept: ItemState = item
		_add_card(kept, Vector2(cursor, _stash_y), STASH_H)
		cursor += float(kept.size) * _slot_w + _gap
	queue_redraw()


func show_upgrade_tip() -> void:
	if _cards.is_empty():
		return
	ItemTip.upgrade_preview = true
	ItemTip.show_item(_cards[0].item, _cards[0].get_global_rect())


func pose_stash() -> void:
	if _cards.is_empty():
		return
	var card := _cards[0]
	_begin(card)
	_preview_stash(true)
	if _stash_mark != null:
		_ghost.global_position = _stash_mark.global_position + Vector2(6, 6)
	_ghost.z_index = 30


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


func _add_card(item: ItemState, at: Vector2, tall: float) -> void:
	var card := CardView.new()
	card.setup(item, "hero", _slot_w, tall, _gap)
	card.position = at
	if upgrade_mode != "" and item.tier >= 3:
		card.modulate = Color(0.42, 0.42, 0.44, 0.85)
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


func clear_preview() -> void:
	_hover_slot = -1
	if _fit != null:
		_fit.queue_free()
		_fit = null


func drop_target(global_pos: Vector2) -> Dictionary:
	if sell_bin != null and sell_bin.get_global_rect().has_point(global_pos):
		return {"zone": "sell", "slot": -1}
	var local: Vector2 = get_global_transform().affine_inverse() * global_pos
	if local.y >= _stash_y - 10.0 and local.y <= _stash_y + STASH_H + 16.0:
		return {"zone": "stash", "slot": -1}
	var slot := _slot_at(local)
	if slot >= 0:
		return {"zone": "board", "slot": slot}
	return {"zone": "", "slot": -1}


func show_offer_fit(size: int, global_pos: Vector2, fits: bool) -> void:
	var target := drop_target(global_pos)
	_hover_slot = int(target["slot"]) if str(target["zone"]) == "board" else -1
	_hover_ok = fits and _hover_slot >= 0
	if _fit != null:
		_fit.queue_free()
		_fit = null
	if _hover_slot >= 0:
		_fit = ColorRect.new()
		_fit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fit.z_index = 18
		_fit.position = _socket_pos(_hover_slot)
		_fit.size = Vector2(float(size) * _slot_w + float(maxi(size - 1, 0)) * _gap, _slot_h)
		_fit.color = Color(0.25, 0.72, 0.32, 0.5) if fits else Color(0.75, 0.18, 0.14, 0.5)
		add_child(_fit)


func _socket_pos(index: int) -> Vector2:
	return Vector2(_origin.x + float(index) * (_slot_w + _gap), _origin.y)


func _slot_at(local: Vector2) -> int:
	if local.y < _origin.y or local.y > _origin.y + _slot_h:
		return -1
	var along := local.x - _origin.x
	var pitch := _slot_w + _gap
	if along < 0.0:
		return -1
	var index := int(along / pitch)
	if index < 0 or index >= MAX_SLOTS:
		return -1
	var within := along - float(index) * pitch
	if within > _slot_w:
		return -1
	return index


func _on_card_input(event: InputEvent, card: CardView) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_confirm_discard(card)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if upgrade_mode != "" and card.item.tier >= 3:
				if _status != null:
					_status.text = "Diamond cannot be raised."
				return
			_press = event.global_position
			_begin(card)
		else:
			_finish(event.global_position)


func _begin(card: CardView) -> void:
	_dragging = true
	_drag_uid = card.item.uid
	_selected = card.item.uid
	_grab = get_global_mouse_position() - card.global_position
	ItemTip.hide_item()
	_ghost = CardView.new()
	_ghost.setup(card.item, "hero", _slot_w, _slot_h, _gap)
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.modulate = Color(1, 1, 1, 0.9)
	_ghost.z_index = 40
	add_child(_ghost)
	_ghost.global_position = get_global_mouse_position() - _grab


func _process(_delta: float) -> void:
	_process_sell_preview()
	if not _dragging or _ghost == null:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _ghost.visible:
		return
	var mouse := get_global_mouse_position()
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_ghost.global_position = mouse - _grab
		var local := get_local_mouse_position()
		var over_stash := local.y >= _stash_y - 10.0 and local.y <= _stash_y + STASH_H + 16.0
		_hover_slot = -1 if over_stash else _slot_at(local)
		_hover_ok = _hover_slot >= 0 and App.run.can_place(_drag_uid, _hover_slot) == ""
		_preview_stash(over_stash)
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
		if upgrade_mode != "":
			_try_upgrade(uid)
		else:
			_selected = uid
			if _status != null:
				_status.text = "Selected. Click a socket, or drag."
		queue_redraw()
		return
	var err := ""
	if discard_bin != null and discard_bin.get_global_rect().has_point(at):
		err = App.run.discard(uid)
	elif sell_enabled and sell_bin != null and sell_bin.get_global_rect().has_point(at):
		err = App.run.sell(uid)
	elif local.y >= _stash_y - 8.0 and local.y <= _stash_y + STASH_H + 8.0:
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
	var bin := sell_bin
	var pit := discard_bin
	var mode := upgrade_mode
	var tall := _card_h
	var wide := _board_w
	sell_enabled = selling
	sell_bin = bin
	discard_bin = pit
	upgrade_mode = mode
	ItemTip.upgrade_preview = mode != ""
	build(status, tall, wide)


func _draw() -> void:
	var open := App.run.board_slots()
	_wood(Rect2(Vector2(2, 28), Vector2(_board_w - 4, _slot_h + 40)))
	_wood(Rect2(Vector2(2, _stash_y - 32), Vector2(_board_w - 4, STASH_H + 44)))
	_ink(Vector2(18, 46), "Slots  %d / %d" % [App.run.filled_slots(), open], 22, 280)
	for index in MAX_SLOTS:
		var socket := Rect2(_socket_pos(index), Vector2(_slot_w, _slot_h))
		var locked := index >= open
		draw_rect(socket, Color(0.03, 0.02, 0.015, 0.72 if not locked else 0.45))
		draw_rect(socket, Color(0.45, 0.32, 0.18, 0.9), false, 2.0)
		if locked:
			_lock(socket.get_center())
			_ink(socket.position + Vector2(0, socket.size.y * 0.62), "Lv %d" % _unlock(index), 16, socket.size.x)
	for item in App.run.board:
		var card: ItemState = item
		if card.size <= 1:
			continue
		var span := Rect2(_socket_pos(card.slot), Vector2(card.size * _slot_w + float(card.size - 1) * _gap, _slot_h))
		draw_rect(span.grow(3), Color(0.86, 0.68, 0.36, 0.95), false, 2.0)
	var wells := App.run.stash_slots()
	for index in wells:
		var well := Rect2(Vector2(_origin.x + float(index) * (_slot_w + _gap), _stash_y), Vector2(_slot_w, STASH_H))
		draw_rect(well, Color(0.03, 0.02, 0.015, 0.55))
		draw_rect(well, Color(0.45, 0.32, 0.18, 0.75), false, 2.0)
	_ink(Vector2(18, _stash_y - 8), "Stash  %d / %d" % [App.run.stash_used(), wells], 20, 280)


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
	_fit.size = Vector2(float(span) * _slot_w + float(span - 1) * _gap, _slot_h)
	_fit.color = Color(0.25, 0.72, 0.32, 0.5) if _hover_ok else Color(0.75, 0.18, 0.14, 0.5)
	add_child(_fit)


func _footprint() -> int:
	var item := App.run._find(_drag_uid)
	return item.size if item != null else 1


func _preview_stash(over: bool) -> void:
	if _stash_mark != null:
		_stash_mark.queue_free()
		_stash_mark = null
	var x := _origin.x
	for item in App.run.stash:
		var card: ItemState = item
		if card.uid == _drag_uid:
			continue
		var view := _card_for(card.uid)
		if view != null:
			var target := Vector2(x, _stash_y)
			view.position = view.position.lerp(target, 0.4)
		x += float(card.size) * _slot_w + _gap
	if not over:
		return
	var err := App.run.can_stash(_drag_uid)
	_stash_mark = ColorRect.new()
	_stash_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stash_mark.position = Vector2(x, _stash_y)
	var piece := App.run._find(_drag_uid)
	var span := piece.size if piece != null else 1
	_stash_mark.size = Vector2(float(span) * _slot_w + float(maxi(span - 1, 0)) * _gap, STASH_H)
	_stash_mark.color = Color(0.25, 0.72, 0.32, 0.45) if err == "" else Color(0.75, 0.18, 0.14, 0.5)
	add_child(_stash_mark)
	if err != "" and _status != null:
		_status.text = err


func _card_for(uid: int) -> CardView:
	for card in _cards:
		if card.item != null and card.item.uid == uid:
			return card
	return null


func _try_upgrade(uid: int) -> void:
	var item := App.run._find(uid)
	if item == null or item.tier >= 3:
		if _status != null:
			_status.text = "Diamond cannot be raised."
		return
	var err := ""
	if upgrade_mode == "fuse":
		err = App.run.fuse_one(uid)
	else:
		err = App.run.hone(uid)
	if _status != null:
		_status.text = "Raised." if err == "" else err
	if err == "" and App.run.phase != "board" and App.run.phase != "upgrade":
		App.follow_phase()
		return
	_rebuild()


func _confirm_discard(card: CardView) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.dialog_text = "Discard %s? It is gone, and pays nothing." % card.item.card_name
	dialog.confirmed.connect(func() -> void:
		App.run.discard(card.item.uid)
		_rebuild()
	)
	add_child(dialog)
	dialog.popup_centered()


func _wood(rect: Rect2) -> void:
	draw_rect(rect, Color(0.09, 0.055, 0.04, 0.92))
	draw_rect(rect, Color(0.72, 0.52, 0.26), false, 3.0)
	draw_rect(rect.grow(-6), Color(0.4, 0.28, 0.16, 0.8), false, 1.0)
	for corner in [rect.position, rect.position + Vector2(rect.size.x, 0), rect.position + Vector2(0, rect.size.y), rect.end]:
		draw_circle(corner, 4.0, Color(0.86, 0.68, 0.36))


func _ink(at: Vector2, text: String, size: int, width: float) -> void:
	var font := GrimUI.title_font()
	draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, width, size, Color(0, 0, 0, 0.85))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, GrimUI.CREAM)


func _lock(center: Vector2) -> void:
	draw_arc(center + Vector2(0, -8), 7, PI, TAU, 10, GrimUI.CREAM, 2.0, true)
	draw_rect(Rect2(center + Vector2(-8, -2), Vector2(16, 14)), GrimUI.CREAM)


func _process_sell_preview() -> void:
	if sell_bin == null or not sell_bin.has_method("set_preview"):
		return
	var show := 0
	if _dragging and sell_bin.get_global_rect().has_point(get_global_mouse_position()):
		var item := App.run._find(_drag_uid)
		if item != null:
			show = maxi(1, item.price / 2)
	sell_bin.set_preview(show)


func _unlock(index: int) -> int:
	for row in Catalog.rules["levels"]:
		if int(row["slots"]) > index:
			return int(row["level"])
	return 7
