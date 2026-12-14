extends GutTest


func test_damage_skill_raises_ember_bolt() -> void:
	var run := RunState.new_run(1)
	run.board.append(Catalog.make_item("ember_bolt", "bronze", 0, 1))
	run.skills = ["grave_edge"]
	var hero := run._hero_fighter()
	var damage := 0
	for effect in (hero.items[0] as ItemState).effects:
		if str(effect["op"]) == "damage":
			damage = int(effect["n"])
	assert_eq(damage, 8)


func test_opening_pyre_burns_at_the_start() -> void:
	var run := RunState.new_run(1)
	run.choose_starter(str(run.offers[0]["item_id"]))
	run.skills = ["opening_pyre"]
	var state := run.begin_fight()
	var enemy: Fighter = state["enemy"]
	assert_eq(enemy.burn, 10)


func test_skill_adds_max_life() -> void:
	var run := RunState.new_run(1)
	run.skills = ["barrow_vitality"]
	run._recompute_max_hp()
	assert_eq(run.max_hp, int(Catalog.rules["hero_hp"]) + 20)


func test_hp_resets_after_a_win() -> void:
	var run := RunState.new_run(1)
	run.choose_starter(str(run.offers[0]["item_id"]))
	run.hp = 11
	run.note_victory()
	assert_eq(run.hp, run.max_hp)


func test_stash_packs_and_rejects_overflow() -> void:
	var run := RunState.new_run(1)
	var wide := Catalog.make_item("cinder_fan", "bronze", 0, 1)
	var bolt := Catalog.make_item("ember_bolt", "bronze", 1, 2)
	run.board = [wide, bolt]
	assert_eq(run.stash_slots(), 10)
	assert_eq(run.to_stash(1), "")
	assert_eq(run.to_stash(2), "")
	assert_eq((run.stash[0] as ItemState).card_id, "cinder_fan")
	assert_eq((run.stash[1] as ItemState).card_id, "ember_bolt")
	assert_eq(run.stash_used(), 3)
	var filler := Catalog.make_item("pilgrims_staff", "bronze", -1, 3)
	run.stash.append(filler)
	var extra := Catalog.make_item("cinder_fan", "bronze", 0, 4)
	run.board = [extra]
	assert_eq(run.stash_used(), 6)
	# pilgrims_staff is size 3, used 6, one more size 3 would be 9. Fill to the brim.
	run.stash.append(Catalog.make_item("pilgrims_staff", "bronze", -1, 5))
	assert_eq(run.stash_used(), 9)
	assert_eq(run.to_stash(4), "Stash full")
	assert_eq(run.board.size(), 1)


func test_discard_removes_without_gold() -> void:
	var run := RunState.new_run(1)
	var bolt := Catalog.make_item("ember_bolt", "bronze", 0, 1)
	run.board = [bolt]
	var gold := run.gold
	assert_eq(run.discard(1), "")
	assert_eq(run.board.size(), 0)
	assert_eq(run.gold, gold)


func test_shop_reroll_keeps_the_skill_shelf() -> void:
	var run := RunState.new_run(2)
	run.node_id = ""
	run._roll_shop()
	run.shop_skills = run._roll_skill_shelf()
	var before := JSON.stringify(run.shop_skills)
	run.gold = 100
	assert_eq(run.reroll_shop(), "")
	assert_eq(JSON.stringify(run.shop_skills), before)
	assert_gt(run.shop.size(), 0)
