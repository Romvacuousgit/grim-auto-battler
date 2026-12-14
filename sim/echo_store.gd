class_name EchoStore
extends RefCounted
## Local echo of a winning board, one file per act. The same dictionary
## is what a later online season would upload and download.

static var directory := "user://echoes"


static func save_echo(act: int, snap: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var file := FileAccess.open(path_for(act), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(snap))


static func load_echo(act: int) -> Dictionary:
	if not FileAccess.file_exists(path_for(act)):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path_for(act)))
	if parsed is Dictionary:
		return parsed
	return {}


static func clear_act(act: int) -> void:
	if FileAccess.file_exists(path_for(act)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path_for(act)))


static func path_for(act: int) -> String:
	return "%s/act_%d.json" % [directory, act]
