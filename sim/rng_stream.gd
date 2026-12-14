class_name RngStream
extends RefCounted
## Deterministic 32-bit LCG. Not Godot's RandomNumberGenerator, so replays
## stay stable across engine updates. No scene-tree or rendering types.

var state: int = 1


func set_seed(seed_value: int) -> void:
	var mixed := seed_value & 0xFFFFFFFF
	if mixed == 0:
		mixed = 0x6D2B79F5
	state = (mixed ^ 0xA5A5A5A5) & 0xFFFFFFFF
	for _i in 4:
		next_u32()


func next_u32() -> int:
	state = (1664525 * state + 1013904223) & 0xFFFFFFFF
	return state


func next_index(count: int) -> int:
	if count <= 1:
		return 0
	return next_u32() % count


func to_dict() -> Dictionary:
	return {"state": state}


static func from_dict(data: Dictionary) -> RngStream:
	var rng := RngStream.new()
	rng.state = int(data.get("state", 1)) & 0xFFFFFFFF
	if rng.state == 0:
		rng.state = 1
	return rng
