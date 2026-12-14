extends GutTest


func test_dead_actor_never_deals_damage() -> void:
	var hero := _body("hero", "hero", 0, 40, 1.0)
	hero.alive = false
	var foe := _body("enemy", "enemy", 20, 0, 5.0)
	var state := CombatSim.start(1, hero, foe)
	for _i in 30:
		CombatSim.step(state)
	assert_eq((state["enemy"] as Fighter).hp, 20)
	assert_eq(_damage(state).size(), 0)


func test_zero_damage_item_never_deals_damage() -> void:
	var hero := _body("hero", "hero", 30, 0, 1.0)
	var foe := _body("enemy", "enemy", 18, 0, 1.0)
	var state := CombatSim.start(2, hero, foe)
	for _i in 40:
		CombatSim.step(state)
	assert_eq((state["hero"] as Fighter).hp, 30)
	assert_eq((state["enemy"] as Fighter).hp, 18)
	assert_eq(_damage(state).size(), 0)


func test_positive_damage_still_lands() -> void:
	var hero := _body("hero", "hero", 40, 0, 9.0)
	var foe := _body("enemy", "enemy", 20, 4, 1.0)
	var state := CombatSim.start(3, hero, foe)
	for _i in 20:
		CombatSim.step(state)
	assert_eq((state["hero"] as Fighter).hp, 36)
	assert_gt(_damage(state).size(), 0)


func test_shield_absorbs_before_life() -> void:
	var hero := _body("hero", "hero", 20, 0, 9.0)
	var foe := _body("enemy", "enemy", 20, 8, 1.0)
	var state := CombatSim.start(4, hero, foe)
	hero.shield = 5
	for _i in 20:
		CombatSim.step(state)
	assert_eq(hero.shield, 0)
	assert_eq(hero.hp, 17)


func test_burn_from_a_dead_source_does_not_tick() -> void:
	var hero := _body("hero", "hero", 0, 0, 9.0)
	hero.alive = false
	var foe := _body("enemy", "enemy", 22, 0, 9.0)
	foe.burn = 6
	foe.burn_source = "hero"
	var state := CombatSim.start(5, hero, foe)
	for _i in 25:
		CombatSim.step(state)
	assert_eq(foe.hp, 22)
	assert_eq(foe.burn, 0)


func _body(id: String, side: String, hp: int, damage: int, cd: float) -> Fighter:
	var body := Fighter.new()
	body.id = id
	body.fighter_name = id
	body.side = side
	body.hp = hp
	body.max_hp = maxi(hp, 1)
	body.alive = hp > 0
	var item := ItemState.new()
	item.uid = 1 if side == "hero" else 2
	item.card_id = "poke"
	item.card_name = "Poke"
	item.slot = 0
	item.size = 1
	item.cd_us = int(cd * 1000000.0)
	item.effects = [{"op": "damage", "n": damage, "ms": 0}]
	body.items = [item]
	return body


func _damage(state: Dictionary) -> Array:
	var found: Array = []
	for event in state["log"]:
		if event.get("type") == "damage":
			found.append(event)
	return found
