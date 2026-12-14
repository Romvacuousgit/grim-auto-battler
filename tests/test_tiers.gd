extends GutTest


func test_same_seed_rolls_the_same_tiers() -> void:
	var first := _rolls(11, 1, 24)
	var second := _rolls(11, 1, 24)
	assert_eq(first, second)
	var later := _rolls(11, 9, 24)
	assert_ne(first, later)


func test_early_odds_stay_near_the_table() -> void:
	var counts := {"bronze": 0, "silver": 0, "gold": 0, "diamond": 0}
	var total := 4000
	var rng := RngStream.new()
	rng.set_seed(11)
	for _i in total:
		var tier := Catalog.roll_tier(rng, 1)
		counts[tier] = int(counts[tier]) + 1
	assert_almost_eq(float(counts["bronze"]) / float(total), 0.70, 0.04)
	assert_almost_eq(float(counts["silver"]) / float(total), 0.22, 0.04)
	assert_almost_eq(float(counts["gold"]) / float(total), 0.07, 0.03)
	assert_almost_eq(float(counts["diamond"]) / float(total), 0.01, 0.015)


func test_late_odds_favour_higher_tiers() -> void:
	var counts := {"bronze": 0, "silver": 0, "gold": 0, "diamond": 0}
	var total := 4000
	var rng := RngStream.new()
	rng.set_seed(11)
	for _i in total:
		var tier := Catalog.roll_tier(rng, int(Catalog.rules["tier_odds_late_row"]))
		counts[tier] = int(counts[tier]) + 1
	assert_almost_eq(float(counts["bronze"]) / float(total), 0.45, 0.04)
	assert_almost_eq(float(counts["diamond"]) / float(total), 0.06, 0.025)
	assert_gt(int(counts["gold"]), int(counts["diamond"]))


func test_tier_multipliers_scale_ember_bolt() -> void:
	assert_eq(_damage("bronze"), 6)
	assert_eq(_damage("silver"), 10)
	assert_eq(_damage("gold"), 16)
	assert_eq(_damage("diamond"), 24)
	var diamond := Catalog.make_item("ember_bolt", "diamond", 0, 1)
	assert_eq(diamond.price, 96)
	assert_eq(diamond.badge, "24")


func test_enemy_numbers_use_the_same_multipliers() -> void:
	var silver := Catalog.make_item("threshold_gnaw", "silver", 0, 1)
	var bronze := Catalog.make_item("threshold_gnaw", "bronze", 0, 1)
	assert_eq(_first_damage(bronze), 2)
	assert_eq(_first_damage(silver), int(round(2.0 * 1.67)))


func test_diamond_is_the_fusion_cap() -> void:
	var run := RunState.new_run(1)
	var left := Catalog.make_item("ember_bolt", "diamond", 0, 1)
	var right := Catalog.make_item("ember_bolt", "diamond", 1, 2)
	run.board = [left, right]
	assert_eq(run.fuse_pair(), "No matching pair to fuse.")
	var gold_a := Catalog.make_item("ember_bolt", "gold", 0, 3)
	var gold_b := Catalog.make_item("ember_bolt", "gold", 1, 4)
	run.board = [gold_a, gold_b]
	assert_eq(run.fuse_pair(), "")
	assert_eq((run.board[0] as ItemState).tier_name, "diamond")
	assert_eq(_first_damage(run.board[0]), 24)


func _rolls(seed_value: int, row: int, count: int) -> Array:
	var rng := RngStream.new()
	rng.set_seed(seed_value)
	var out: Array = []
	for _i in count:
		out.append(Catalog.roll_tier(rng, row))
	return out


func _damage(tier_name: String) -> int:
	return _first_damage(Catalog.make_item("ember_bolt", tier_name, 0, 1))


func _first_damage(item: ItemState) -> int:
	for effect in item.effects:
		if str(effect["op"]) == "damage":
			return int(effect["n"])
	return -1
