extends GutTest


func before_each() -> void:
	EchoStore.directory = "user://test_echoes"
	EchoStore.clear_act(1)
	EchoStore.clear_act(2)


func test_walking_to_the_end_node_opens_act_two() -> void:
	var run := RunState.new_run(3)
	var saw_boss := false
	var guard := 0
	while run.phase != "victory" and run.act == 1 and guard < 80:
		guard += 1
		if run.phase == "starter":
			run.choose_starter(str(run.offers[0]["item_id"]))
		elif run.phase == "opening" or run.phase == "fight":
			if run.node_id != "" and str(run.map["nodes"][run.node_id]["type"]) == "boss":
				saw_boss = true
			var state := run.begin_fight()
			assert_true(state.has("enemy"))
			run.note_victory()
		elif run.phase == "prep":
			run.confirm_prep()
		elif run.phase == "reward":
			run.skip_offer()
		elif run.phase == "map":
			var next: Array = run.reachable()
			assert_gt(next.size(), 0)
			assert_eq(run.enter(str(next[0])), "")
		elif run.phase == "shop":
			run.leave_node()
		elif run.phase == "rest":
			run.rest_heal()
		elif run.phase == "trainer":
			run.mend()
		else:
			run.phase = "map"
	assert_true(saw_boss)
	assert_eq(run.act, 2)
	assert_eq(run.phase, "map")
	assert_false(EchoStore.load_echo(1).is_empty())


func test_missing_echo_falls_back_to_the_gaoler() -> void:
	var run := _at_boss(5)
	var state := run.begin_fight()
	var enemy: Fighter = state["enemy"]
	assert_eq(enemy.fighter_name, "Ashen Gaoler")


func test_saved_echo_is_the_next_boss() -> void:
	var run := _at_boss(6)
	var snap := run.echo_snapshot()
	snap["display_name"] = "Your Echo"
	snap["skills"] = ["grave_edge"]
	EchoStore.save_echo(1, snap)
	var loaded := EchoStore.load_echo(1)
	assert_eq(str(loaded["display_name"]), "Your Echo")
	assert_true(loaded.has("skills"))
	run.map = MapGen.generate(6, 1)
	for id in run.map["nodes"].keys():
		if str(run.map["nodes"][id]["type"]) == "boss":
			run.node_id = str(id)
	var state := run.begin_fight()
	var enemy: Fighter = state["enemy"]
	assert_eq(enemy.fighter_name, "Your Echo")
	assert_gt(enemy.items.size(), 0)


func test_act_two_map_uses_the_same_rules() -> void:
	var map := MapGen.generate(9, 2)
	assert_eq(int(map["act"]), 2)
	assert_eq(MapGen.problems(map).size(), 0)
	var bosses := 0
	for id in map["nodes"].keys():
		var node: Dictionary = map["nodes"][id]
		assert_ne(str(node["type"]), "pvp")
		if int(node["row"]) == 13:
			bosses += 1
			assert_eq(str(node["type"]), "boss")
	assert_eq(bosses, 1)
	var early := Catalog.make_enemy("N0 Threshold Rat", 1, null, 0, 1)
	var later := Catalog.make_enemy("N0 Threshold Rat", 1, null, 0, 2)
	assert_gt(later.max_hp, early.max_hp)


func test_buy_onto_checks_gold_and_fit() -> void:
	var run := RunState.new_run(2)
	run._roll_shop()
	run.gold = 0
	assert_eq(run.buy_onto(0, 0), "Not enough gold")
	assert_eq(run.shop.size(), 6)
	run.gold = 500
	var row: Dictionary = run.shop[0]
	var probe := Catalog.make_item(str(row["item_id"]), str(row["tier"]), 0, 1)
	for index in run.board_slots():
		var filler := Catalog.make_item("ember_bolt", "bronze", index, 10 + index)
		if index + filler.size <= run.board_slots():
			run.board.append(filler)
	assert_eq(run.buy_onto(0, 0), "Doesn't fit")
	run.board.clear()
	var before := run.gold
	assert_eq(run.buy_onto(0, 0), "")
	assert_eq((run.board[0] as ItemState).slot, 0)
	assert_eq((run.board[0] as ItemState).card_id, probe.card_id)
	assert_eq(run.gold, before - int(row["price"]))
	assert_eq(run.buy_onto(0, -1), "")
	assert_eq(run.stash.size(), 1)


func _at_boss(seed_value: int) -> RunState:
	var run := RunState.new_run(seed_value)
	run.choose_starter(str(run.offers[0]["item_id"]))
	for id in run.map["nodes"].keys():
		var node: Dictionary = run.map["nodes"][id]
		if str(node["type"]) == "boss":
			run.node_id = str(id)
			break
	run.phase = "fight"
	run.pending_enemy = str(Catalog.rules["boss_enemy"])
	return run
