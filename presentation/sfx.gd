extends Node

func play(path: String) -> void:
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = load(path)
	player.finished.connect(player.queue_free)
	player.play()


func click() -> void:
	play("res://assets/audio/sfx/ui/click_01.ogg")
