extends GutTest


func test_seed_one_matches_the_locked_sequence() -> void:
	var rng := RngStream.new()
	rng.set_seed(1)
	assert_eq(rng.next_u32(), 219361687, "first draw after the warmup mix")
	assert_eq(rng.next_u32(), 1676255754)


func test_same_seed_replays_the_same_draws() -> void:
	var left := RngStream.new()
	var right := RngStream.new()
	left.set_seed(404)
	right.set_seed(404)
	var draws_left: Array = []
	var draws_right: Array = []
	for _i in 12:
		draws_left.append(left.next_index(5))
		draws_right.append(right.next_index(5))
	assert_eq(draws_left, draws_right)


func test_stream_state_roundtrip() -> void:
	var rng := RngStream.new()
	rng.set_seed(99)
	rng.next_u32()
	rng.next_u32()
	var restored := RngStream.from_dict(rng.to_dict())
	assert_eq(restored.next_u32(), rng.next_u32())
