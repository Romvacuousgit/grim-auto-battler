extends GutTest


func test_place_moves_a_fitting_item_out_of_the_stash() -> void:
	var run := _run_with_bolt()
	var extra := Catalog.make_item("rime_shard", "bronze", -1, 2)
	run.stash.append(extra)
	assert_eq(run.place(2, 1), "")
	assert_eq(extra.slot, 1)
	assert_eq(run.stash.size(), 0)
	assert_eq(run.filled_slots(), 2)


func test_overlap_refuses_and_leaves_the_item_where_it_was() -> void:
	var run := _run_with_bolt()
	var fan := Catalog.make_item("cinder_fan", "bronze", -1, 2)
	run.stash.append(fan)
	var before_board := run.board.size()
	assert_eq(run.can_place(2, 0), "That space is taken.")
	assert_eq(run.place(2, 0), "That space is taken.")
	assert_eq(fan.slot, -1)
	assert_eq(run.stash.size(), 1)
	assert_eq(run.board.size(), before_board)
	assert_eq((run.board[0] as ItemState).slot, 0)


func test_overhang_snaps_back() -> void:
	var run := _run_with_bolt()
	var fan := Catalog.make_item("cinder_fan", "silver", -1, 2)
	run.stash.append(fan)
	assert_eq(run.place(2, run.board_slots() - 1), "It hangs off the edge of the board.")
	assert_eq(fan.slot, -1)
	assert_true(run.stash.has(fan))


func test_board_and_stash_round_trip() -> void:
	var run := _run_with_bolt()
	var bolt: ItemState = run.board[0]
	assert_eq(run.to_stash(bolt.uid), "")
	assert_eq(bolt.slot, -1)
	assert_eq(run.board.size(), 0)
	assert_eq(run.place(bolt.uid, 2), "")
	assert_eq(bolt.slot, 2)
	assert_eq(run.stash.size(), 0)


func test_sell_pays_half_and_removes_the_item() -> void:
	var run := _run_with_bolt()
	var bolt: ItemState = run.board[0]
	var gold := run.gold
	assert_eq(run.sell(bolt.uid), "")
	assert_eq(run.board.size(), 0)
	assert_eq(run.gold, gold + maxi(1, bolt.price / 2))
	assert_ne(run.sell(bolt.uid), "")


func _run_with_bolt() -> RunState:
	var run := RunState.new_run(4)
	var bolt := Catalog.make_item("ember_bolt", "bronze", 0, 1)
	run.board.append(bolt)
	return run
