extends Node3D
## Quiet lane. Idle loops, fog drifts. Combat code swaps the fighters.

var _fog: Array = []


func _ready() -> void:
	for ap in find_children("*", "AnimationPlayer", true, false):
		var player := ap as AnimationPlayer
		for clip_name in ["Idle", "Walk", "Run"]:
			if player.has_animation(clip_name):
				player.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
		if player.has_animation("Idle"):
			player.play("Idle")
	for node_name in ["FogFar", "FogMid", "FogNear"]:
		var fog := get_node_or_null("Backdrop/" + node_name)
		if fog != null:
			_fog.append(fog)


func _process(delta: float) -> void:
	var index := 0
	for fog in _fog:
		index += 1
		var mesh := fog as Node3D
		mesh.position.x = sin(Time.get_ticks_msec() / 1000.0 * (0.05 + float(index) * 0.02) + float(index)) * (0.35 + float(index) * 0.15)
