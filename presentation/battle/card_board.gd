class_name CardBoard
extends Control
## A Bazaar-style row. Cards occupy 1 to 3 slots. Empty sockets stay visible.

var _cards: Dictionary = {}
var _bar: VitalBar
var _name: Label
var _numbers: Label
var _status: Label
var _slots: int = 7
var _slot_origin_y: float = 56.0


func build(entity: Fighter, side: String, forced_slots: int = -1, items_only: bool = false) -> void:
	for child in get_children():
		child.queue_free()
	_cards.clear()
	_numbers = null
	_bar = null
	if forced_slots > 0:
		_slots = forced_slots
	elif side == "enemy":
		var used := 0
		for item in entity.items:
			var piece: ItemState = item
			used = maxi(used, piece.slot + piece.size)
		_slots = maxi(used, 1)
	else:
		_slots = App.run.board_slots() if App.run != null else 5
	var slots_width := _slots * CardView.SLOT_W + float(maxi(_slots - 1, 0)) * CardView.GAP
	var width := slots_width if items_only else maxf(slots_width, 420.0)
	_slot_origin_y = 0.0 if items_only else 56.0
	custom_minimum_size = Vector2(width, _slot_origin_y + CardView.SLOT_H + 16.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if not items_only:
		_name = GrimUI.label(entity.fighter_name, 22, GrimUI.title_font(), GrimUI.BONE)
		_name.position = Vector2(0, 0)
		add_child(_name)
		_numbers = GrimUI.label("", 16, GrimUI.strong_font(), GrimUI.BONE_DIM)
		_numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_numbers.position = Vector2(width - 160, 4)
		_numbers.size = Vector2(160, 24)
		add_child(_numbers)
		_bar = VitalBar.new()
		_bar.position = Vector2(0, 30)
		_bar.size = Vector2(width, 12)
		add_child(_bar)

	_status = GrimUI.label("", 14, GrimUI.strong_font(), GrimUI.FROST)
	_status.position = Vector2(0, _slot_origin_y + CardView.SLOT_H)
	_status.size = Vector2(width, 16)
	add_child(_status)

	for item in entity.items:
		var card := CardView.new()
		var piece: ItemState = item
		card.setup(piece, side)
		card.skill_id = str(piece.uid)
		card.position = Vector2(float(piece.slot) * (CardView.SLOT_W + CardView.GAP), _slot_origin_y)
		add_child(card)
		_cards[str(piece.uid)] = card
	refresh(entity)
	queue_redraw()


func refresh(entity: Fighter) -> void:
	if _numbers != null and _bar != null:
		_numbers.text = "%d / %d" % [entity.hp, entity.max_hp]
		_bar.set_values(entity.hp, entity.max_hp, entity.shield)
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


func _draw() -> void:
	for index in _slots:
		var x := float(index) * (CardView.SLOT_W + CardView.GAP)
		var rect := Rect2(Vector2(x, _slot_origin_y), Vector2(CardView.SLOT_W, CardView.SLOT_H))
		draw_rect(rect, GrimUI.SLOT, false, 1.0)


class VitalBar extends Control:
	var _hp := 1
	var _max_hp := 1
	var _shield := 0

	func set_values(hp: int, max_hp: int, shield: int) -> void:
		_hp = hp
		_max_hp = maxi(1, max_hp)
		_shield = shield
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.04, 0.95))
		var life := clampf(float(_hp) / float(_max_hp), 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * life, size.y)), GrimUI.HP)
		if _shield > 0:
			var guard := clampf(float(_shield) / float(_max_hp), 0.0, 1.0)
			draw_rect(Rect2(Vector2(0, size.y - 3), Vector2(size.x * guard, 3)), GrimUI.SHIELD)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.46, 0.36, 0.9), false, 1.0)
