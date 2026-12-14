extends GutTest


func test_starter_offer_uses_the_config_count() -> void:
	var run := RunState.new_run(3)
	assert_eq(run.offers.size(), Catalog.offer_count())
	assert_eq(Catalog.offer_count(), int(Catalog.rules["starter_offer_count"]))
	var pool: Array = Catalog.starter_ids()
	assert_eq(pool.size(), 8)
	for entry in run.offers:
		assert_true(pool.has(str(entry["item_id"])))
		assert_true(["bronze", "silver", "gold", "diamond"].has(str(entry["tier"])))


func test_level_curve_opens_board_slots() -> void:
	var run := RunState.new_run(1)
	assert_eq(run.level(), 1)
	assert_eq(run.board_slots(), 5)
	assert_eq(run.stash_slots(), 10)
	run.xp = 30
	assert_eq(run.level(), 2)
	assert_eq(run.board_slots(), 6)
	run.xp = 250
	assert_eq(run.level(), 6)
	assert_eq(run.board_slots(), 10)
	run.xp = 330
	assert_eq(run.level(), 7)
	assert_eq(run.board_slots(), 10)
	assert_eq(run.stash_slots(), 10)


func test_map_rules_hold_for_many_seeds() -> void:
	for seed_value in range(1, 81):
		var map := MapGen.generate(seed_value, 1)
		var issues := MapGen.problems(map)
		assert_eq(issues.size(), 0, "seed %d %s" % [seed_value, " ".join(issues)])
		var again := MapGen.generate(seed_value, 1)
		assert_eq(JSON.stringify(map), JSON.stringify(again))


func test_ghost_snapshot_shape() -> void:
	var run := RunState.new_run(8)
	run.choose_starter(str(run.offers[0]["item_id"]))
	var snap: Dictionary = run.player_snapshot()
	assert_eq(int(snap["version"]), 1)
	assert_eq(str(snap["sim_version"]), "1")
	assert_true(snap.has("board"))
	var ghost: Dictionary = run.ghost_for_run()
	assert_eq(str(ghost["sim_version"]), "1")
	assert_gt((ghost["board"] as Array).size(), 0)
	var again: Dictionary = run.ghost_for_run()
	assert_eq(JSON.stringify(ghost), JSON.stringify(again))
