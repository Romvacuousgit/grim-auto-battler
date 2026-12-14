extends GutTest


func test_same_seed_replays_a_fight() -> void:
	var left := JSON.stringify(_log(11))
	var right := JSON.stringify(_log(11))
	assert_eq(left, right)


func test_snapshot_resume_matches() -> void:
	var full := _state(9)
	for _i in 40:
		CombatSim.step(full)
	var paused := _state(9)
	for _i in 15:
		CombatSim.step(paused)
	var resumed := CombatSim.from_dict(CombatSim.to_dict(paused))
	for _i in 25:
		CombatSim.step(resumed)
		CombatSim.step(paused)
	assert_eq(JSON.stringify(CombatSim.to_dict(resumed)), JSON.stringify(CombatSim.to_dict(full)))


func test_different_seeds_can_diverge() -> void:
	var left := JSON.stringify(_slow_log(1))
	var right := JSON.stringify(_slow_log(2))
	assert_ne(left, right)


func _slow_log(seed_value: int) -> Array:
	var hero := Fighter.new()
	hero.id = "hero"
	hero.side = "hero"
	hero.max_hp = 90
	hero.hp = 90
	hero.alive = true
	hero.items = [Catalog.make_item("rime_shard", "bronze", 0, 1)]
	var foe := Catalog.make_enemy("N1 Marsh Rats", 10)
	var state := CombatSim.start(seed_value, hero, foe)
	CombatSim.run_until_end(state)
	return state["log"]


func test_opening_rat_is_beaten_by_ember_bolt() -> void:
	var state := _state(4)
	CombatSim.run_until_end(state)
	assert_eq(str(state["result"]), "victory")
	assert_gt((state["hero"] as Fighter).hp, 0)


func _state(seed_value: int) -> Dictionary:
	var hero := Fighter.new()
	hero.id = "hero"
	hero.fighter_name = "Mage"
	hero.side = "hero"
	hero.max_hp = 90
	hero.hp = 90
	hero.alive = true
	var bolt := Catalog.make_item("ember_bolt", "bronze", 0, 1)
	hero.items = [bolt]
	var foe := Catalog.make_enemy("N0 Threshold Rat", 10)
	return CombatSim.start(seed_value, hero, foe)


func _log(seed_value: int) -> Array:
	var state := _state(seed_value)
	CombatSim.run_until_end(state)
	return state["log"]
