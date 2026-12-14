extends Node
## Esc and F9 must work while the tree is paused.

signal escape_pressed
signal debug_pressed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		escape_pressed.emit()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_F9:
		debug_pressed.emit()
		get_viewport().set_input_as_handled()
