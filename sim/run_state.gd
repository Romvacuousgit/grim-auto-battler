class_name RunState
extends RefCounted
## One act. Board, stash, map, gold, and XP live here. Combat is a separate
## dictionary produced by begin_fight().

var seed: int = 1
var act: int = 1
var hp: int = 90
var max_hp: int = 90
var gold: int = 50
var xp: int = 0
var phase: String = "starter"
var board: Array = []
var stash: Array = []
var offers: Array = []
var offer_note: String = ""
var picks_left: int = 0
var node_id: String = ""
var map: Dictionary = {}
var shop: Array = []
var shop_reroll: int = 8
var pending_enemy: String = ""
var last_gold_gain: int = 0
var pending_act_clear: bool = false
var skills: Array = []
var skill_offers: Array = []
var skill_next: String = "map"
var shop_skills: Array = []
var return_phase: String = "map"
var mystery_bias: Dictionary = {}
var rng: RngStream
var _uid: int = 1


func _init() -> void:
	rng = RngStream.new()


static func new_run(seed_value: int) -> RunState:
	Catalog.ensure()
	var run := RunState.new()
	run.seed = seed_value if seed_value != 0 else 1
	run.rng.set_seed(run.seed)
	run.gold = int(Catalog.rules["start_gold"])
	run.hp = int(Catalog.rules["hero_hp"])
	run.max_hp = run.hp
	run.map = MapGen.generate(run.seed, 1)
	run.offers = run._draw_starters()
	run.phase = "starter"
	run.shop_reroll = int(Catalog.rules["shop"]["reroll_base"])
	return run


func level() -> int:
	return int(Catalog.level_for_xp(xp)["level"])


func board_slots() -> int:
	return int(Catalog.level_for_xp(xp)["slots"])


func stash_slots() -> int:
	return int(Catalog.level_for_xp(xp)["stash"])


func choose_starter(item_id: String) -> String:
	if phase != "starter":
		return "The choice is already made."
	if not _has_offer(item_id):
		return "That item was not offered."
	var tier_name := "bronze"
	for entry in offers:
		if entry is Dictionary and str(entry.get("item_id", "")) == item_id:
			tier_name = str(entry.get("tier", "bronze"))
	var item := Catalog.make_item(item_id, tier_name, 0, _next_uid())
	board.append(item)
	pending_enemy = str(Catalog.rules["opening_enemy"])
	phase = "opening"
	return ""


func begin_fight() -> Dictionary:
	_recompute_max_hp()
	var hero := _hero_fighter()
	var enemy := _enemy_from_node()
	if enemy == null:
		enemy = Catalog.make_enemy(pending_enemy if pending_enemy != "" else str(Catalog.rules["opening_enemy"]), 1000, null, _node_row(), act)
	var fight_seed := _mix(seed, pending_enemy + str(node_id) + str(act))
	return CombatSim.start(fight_seed, hero, enemy)


func is_echo_fight() -> bool:
	if _current_kind() != "boss" or node_id == "":
		return false
	return bool(map["nodes"][node_id].get("spectral", false))


func _enemy_from_node() -> Fighter:
	if node_id == "" or not map.get("nodes", {}).has(node_id):
		return null
	var node: Dictionary = map["nodes"][node_id]
	if not node.has("pieces"):
		return null
	var body := Fighter.new()
	body.id = "enemy"
	body.fighter_name = str(node.get("fight_name", "Enemy"))
	body.side = "enemy"
	body.max_hp = int(node.get("fight_hp", 1))
	body.hp = body.max_hp
	body.archetype = "wraith" if bool(node.get("spectral", false)) else "skeleton"
	var uid := 1000
	for piece in node["pieces"]:
		uid += 1
		body.items.append(Catalog.make_item(str(piece["item"]), str(piece["tier"]), int(piece["slot"]), uid))
	return body


func has_echo() -> bool:
	return not EchoStore.load_echo(act).is_empty()


func note_victory() -> void:
	var kind := _current_kind()
	var before := gold
	pending_act_clear = kind == "boss"
	if phase == "opening" or kind == "opening":
		gold += int(Catalog.rules["gold"]["opening"])
		_add_xp(int(Catalog.rules["xp"]["opening"]))
	elif kind == "easy" or (kind == "fight" and _node_row() <= 3):
		gold += _gold_span("easy")
		_add_xp(int(Catalog.rules["xp"]["easy"]))
	elif kind == "elite":
		gold += _gold_span("elite")
		_add_xp(int(Catalog.rules["xp"]["elite"]))
	elif kind == "boss":
		gold += int(Catalog.rules["gold"]["boss"])
		_add_xp(int(Catalog.rules["xp"]["boss"]))
	else:
		gold += _gold_span("hard")
		_add_xp(int(Catalog.rules["xp"]["hard"]))
	gold += _win_gold_bonus()
	last_gold_gain = gold - before
	_recompute_max_hp()
	hp = max_hp
	picks_left = 1
	offers = _reward_offers(1)
	offer_note = "One thing from the road. Drag it home, or leave it."
	if kind == "elite":
		skill_offers = _roll_skill_ids(int(Catalog.rules["shop"]["skill_count"]))
		skill_next = "reward"
		phase = "skill_pick"
	else:
		phase = "reward"


func note_defeat() -> void:
	if _current_kind() == "pvp" or phase == "pvp_fight":
		var loss := maxi(1, max_hp * int(Catalog.rules["pvp"]["loss_hp_percent"]) / 100)
		hp = maxi(0, hp - loss)
		_add_xp(int(Catalog.rules["xp"]["pvp"]))
		phase = "defeat" if hp <= 0 else "victory"
		return
	phase = "defeat"


func take_offer(item_id: String) -> String:
	if phase != "reward" and phase != "special":
		return "Nothing is offered."
	if not _has_offer(item_id):
		return "That is not one of the three."
	var tier := _tier_for_offer(item_id)
	var err := _give(item_id, tier)
	if err != "":
		return err
	offers = []
	picks_left = 0
	_finish_reward()
	return ""


func skip_offer() -> void:
	if phase != "reward":
		return
	offers = []
	picks_left = 0
	_finish_reward()


func take_offer_onto(item_id: String, slot: int) -> String:
	if phase != "reward":
		return "Nothing is offered."
	if not _has_offer(item_id):
		return "That is not one of the three."
	var tier := _tier_for_offer(item_id)
	var item := Catalog.make_item(item_id, tier, slot, _next_uid())
	if slot < 0:
		if stash.size() >= stash_slots():
			return "Doesn't fit"
		item.slot = -1
		stash.append(item)
	else:
		if slot + item.size > board_slots() or _overlaps_board(slot, item.size, -1):
			return "Doesn't fit"
		item.slot = slot
		board.append(item)
	_recompute_max_hp()
	offers = []
	picks_left = 0
	_finish_reward()
	return ""


func buy_problem(index: int, slot: int) -> String:
	if index < 0 or index >= shop.size():
		return "Empty shelf."
	var row: Dictionary = shop[index]
	if gold < int(row["price"]):
		return "Not enough gold"
	var item := Catalog.make_item(str(row["item_id"]), str(row["tier"]), 0, 0)
	if slot < 0:
		if stash.size() >= stash_slots():
			return "Doesn't fit"
	elif slot + item.size > board_slots() or _overlaps_board(slot, item.size, -1):
		return "Doesn't fit"
	return ""


func buy_onto(index: int, slot: int) -> String:
	var problem := buy_problem(index, slot)
	if problem != "":
		return problem
	var row: Dictionary = shop[index]
	var item := Catalog.make_item(str(row["item_id"]), str(row["tier"]), slot, _next_uid())
	if slot < 0:
		item.slot = -1
		stash.append(item)
	else:
		item.slot = slot
		board.append(item)
	gold -= int(row["price"])
	shop.remove_at(index)
	_recompute_max_hp()
	return ""


func reachable() -> Array:
	if node_id == "":
		return _row_ids(1)
	return (map["nodes"][node_id]["links"] as Array).duplicate()


func enter(id: String) -> String:
	if not reachable().has(id):
		return "That road is closed."
	node_id = id
	var node: Dictionary = map["nodes"][id]
	var kind := str(node["type"])
	match kind:
		"fight":
			pending_enemy = str(node["enemy_id"])
			phase = "prep"
		"elite", "boss":
			pending_enemy = str(node["enemy_id"])
			phase = "prep"
		"pvp":
			pending_enemy = "ghost"
			phase = "prep"
		"shop":
			_roll_shop()
			if shop_skills.is_empty():
				shop_skills = _roll_skill_shelf()
			phase = "shop"
		"rest":
			skill_offers = _roll_skill_ids(int(Catalog.rules["shop"]["skill_count"]))
			skill_next = "map"
			phase = "skill_pick"
		"trainer":
			phase = "upgrade"
		"special":
			phase = "special"
		"mystery":
			_roll_mystery()
		_:
			phase = "map"
	return ""


func confirm_prep() -> void:
	phase = "pvp_fight" if str(map["nodes"][node_id]["type"]) == "pvp" else "fight"


func open_board() -> void:
	return_phase = phase
	phase = "board"


func close_board() -> void:
	phase = return_phase if return_phase != "" else "map"


func can_place(uid: int, slot: int) -> String:
	var item := _find(uid)
	if item == null:
		return "No such item."
	if slot < 0:
		return "That is not a slot."
	if slot + item.size > board_slots():
		return "It hangs off the edge of the board."
	for other in board:
		var card: ItemState = other
		if card.uid == uid:
			continue
		if _overlaps(slot, item.size, card.slot, card.size):
			return "That space is taken."
	return ""


func place(uid: int, slot: int) -> String:
	var err := can_place(uid, slot)
	if err != "":
		return err
	var item := _find(uid)
	_detach(uid)
	item.slot = slot
	board.append(item)
	_recompute_max_hp()
	return ""


func filled_slots() -> int:
	var used := 0
	for item in board:
		var card: ItemState = item
		used += card.size
	return used


func sell(uid: int) -> String:
	var item := _find(uid)
	if item == null:
		return "No such item."
	var gain := maxi(1, item.price / 2)
	_detach(uid)
	gold += gain
	_recompute_max_hp()
	return ""


func to_stash(uid: int) -> String:
	var err := can_stash(uid)
	if err != "":
		return err
	var item := _find(uid)
	_detach(uid)
	item.slot = -1
	stash.append(item)
	_recompute_max_hp()
	return ""


func fuse_one(uid: int) -> String:
	var item := _find(uid)
	if item == null:
		return "No such item."
	if item.tier >= 3:
		return "It is already diamond."
	var partner: ItemState = null
	for other in board:
		var card: ItemState = other
		if card.uid != uid and card.card_id == item.card_id and card.tier == item.tier:
			partner = card
	if partner == null:
		for other in stash:
			var card: ItemState = other
			if card.uid != uid and card.card_id == item.card_id and card.tier == item.tier:
				partner = card
	if partner == null:
		return "No matching pair."
	var slot := item.slot if item.slot >= 0 else partner.slot
	var id := item.card_id
	var tier := Catalog.tier_name(item.tier + 1)
	_detach(item.uid)
	_detach(partner.uid)
	var fused := Catalog.make_item(id, tier, -1, _next_uid())
	stash.append(fused)
	if slot >= 0:
		place(fused.uid, slot)
	return ""


func fuse_pair() -> String:
	var pair: Array = _find_fuse_pair()
	if pair.is_empty():
		return "No matching pair to fuse."
	var a: ItemState = pair[0]
	var b: ItemState = pair[1]
	var slot := a.slot if a.slot >= 0 else b.slot
	var id := a.card_id
	var tier := Catalog.tier_name(a.tier + 1)
	_detach(a.uid)
	_detach(b.uid)
	var fused := Catalog.make_item(id, tier, -1, _next_uid())
	fused.enchant = a.enchant if a.enchant == b.enchant else ""
	stash.append(fused)
	if slot >= 0:
		place(fused.uid, slot)
	return ""


func rest_heal() -> void:
	hp = mini(max_hp, hp + maxi(1, max_hp * int(Catalog.rules["rest_heal_percent"]) / 100))
	phase = "map"


func temper(uid: int) -> String:
	return _upgrade(uid)


func hone(uid: int) -> String:
	var err := _upgrade(uid)
	if err == "":
		phase = "map"
	return err


func mend() -> void:
	hp = mini(max_hp, hp + maxi(1, max_hp * int(Catalog.rules["trainer"]["mend_percent"]) / 100))
	phase = "map"


func inscribe_cost() -> int:
	var trainer: Dictionary = Catalog.rules["trainer"]
	return int(trainer["inscribe_base"]) + int(trainer["inscribe_per_level"]) * level()


func inscribe(uid: int, enchant_id: String) -> String:
	if gold < inscribe_cost():
		return "Not enough gold."
	var item := _find(uid)
	if item == null:
		return "No such item."
	gold -= inscribe_cost()
	item.enchant = enchant_id
	phase = "map"
	return ""


func buy(index: int) -> String:
	if index < 0 or index >= shop.size():
		return "Empty shelf."
	var row: Dictionary = shop[index]
	var price := int(row["price"])
	if gold < price:
		return "Not enough gold."
	if stash.size() >= stash_slots() and not _board_has_room(Catalog.make_item(str(row["item_id"]), str(row["tier"]), 0, 0).size):
		return "No room on the board or in the stash."
	gold -= price
	var err := _give(str(row["item_id"]), str(row["tier"]))
	shop.remove_at(index)
	return err


func reroll_shop() -> String:
	if gold < shop_reroll:
		return "Not enough gold."
	gold -= shop_reroll
	shop_reroll += int(Catalog.rules["shop"]["reroll_step"])
	_roll_shop()
	return ""


func leave_node() -> void:
	shop_skills = []
	phase = "map"


func learn_skill(skill_id: String) -> String:
	if not skill_offers.has(skill_id):
		return "That skill was not offered."
	if skills.has(skill_id):
		return "Already known."
	skills.append(skill_id)
	skill_offers = []
	if skill_next == "reward" and offers.size() > 0:
		phase = "reward"
	else:
		offers = []
		picks_left = 0
		phase = "map"
	_recompute_max_hp()
	hp = max_hp
	return ""


func buy_skill(index: int) -> String:
	if index < 0 or index >= shop_skills.size():
		return "Empty shelf."
	var row: Dictionary = shop_skills[index]
	if gold < int(row["price"]):
		return "Not enough gold"
	if skills.has(str(row["id"])):
		return "Already known."
	gold -= int(row["price"])
	skills.append(str(row["id"]))
	shop_skills.remove_at(index)
	_recompute_max_hp()
	hp = max_hp
	return ""


func discard(uid: int) -> String:
	var item := _find(uid)
	if item == null:
		return "No such item."
	_detach(uid)
	_recompute_max_hp()
	return ""


func stash_used(ignore_uid: int = -1) -> int:
	var used := 0
	for item in stash:
		var card: ItemState = item
		if card.uid == ignore_uid:
			continue
		used += card.size
	return used


func can_stash(uid: int) -> String:
	var item := _find(uid)
	if item == null:
		return "No such item."
	var already := false
	for kept in stash:
		if (kept as ItemState).uid == uid:
			already = true
	var extra := 0 if already else item.size
	if stash_used(uid if already else -1) + extra > stash_slots():
		return "Stash full"
	return ""


func special_tithe(xp_choice: bool) -> void:
	if xp_choice:
		_add_xp(int(Catalog.rules["xp"]["tithe"]))
	else:
		gold += int(Catalog.rules["gold"]["tithe"])
	phase = "map"


func special_cache_take(item_id: String) -> String:
	var err := _give(item_id, "silver")
	if err == "":
		phase = "map"
	return err


func special_toll(uid: int) -> String:
	var cost := int(Catalog.rules["gold"]["toll"])
	if gold < cost:
		return "Not enough gold."
	gold -= cost
	var err := _upgrade(uid)
	if err == "":
		phase = "map"
	else:
		gold += cost
	return err


func _finish_reward() -> void:
	if pending_act_clear:
		pending_act_clear = false
		EchoStore.save_echo(act, echo_snapshot())
		var acts := int(Catalog.rules.get("acts", 2))
		if act < acts:
			act += 1
			map = MapGen.generate(seed, act)
			node_id = ""
			phase = "map"
			return
		phase = "victory"
		return
	phase = "map"


func echo_snapshot() -> Dictionary:
	var snap := player_snapshot()
	var stamp := Time.get_datetime_string_from_system(true).split("T")[0]
	snap["won_at"] = stamp
	snap["display_name"] = "Echo of %s" % stamp
	snap["source"] = "local"
	return snap


func player_snapshot() -> Dictionary:
	var rows: Array = []
	for item in board:
		var card: ItemState = item
		rows.append({"item": card.card_id, "tier": card.tier_name, "slot": card.slot, "enchant": card.enchant})
	var packed: Array = []
	for item in stash:
		var card: ItemState = item
		packed.append({"item": card.card_id, "tier": card.tier_name})
	return {
		"version": 1, "player_tag": "local", "class": "mage", "act": act,
		"hero_level": level(), "slots": board_slots(), "hp": hp, "max_hp": max_hp,
		"board": rows, "stash": packed, "skills": skills.duplicate(), "sim_version": "1",
	}


func ghost_for_run() -> Dictionary:
	var archetypes: Array = Catalog.rules["ghost_archetypes"]
	var picked: Dictionary = archetypes[_mix(seed, "ghost%d" % level()) % archetypes.size()]
	var slots := board_slots()
	var budget := int(Catalog.rules["pvp"]["budget_base"]) + int(Catalog.rules["pvp"]["budget_per_act"]) * act + int(Catalog.rules["pvp"]["budget_per_level"]) * (level() - 1)
	var rows: Array = []
	var cursor := 0
	var silver_used := level() < 3
	for item_id in picked["items"]:
		var probe := Catalog.make_item(str(item_id), "bronze", cursor, 0)
		if cursor + probe.size > slots:
			break
		var tier := "bronze"
		if not silver_used and level() >= 3 and budget >= probe.price * 2:
			tier = "silver"
			silver_used = true
		var priced := Catalog.make_item(str(item_id), tier, cursor, 0)
		if priced.price > budget:
			break
		budget -= priced.price
		rows.append({"item": str(item_id), "tier": tier, "slot": cursor, "enchant": ""})
		cursor += priced.size
	var ghost_hp := int(Catalog.rules["pvp"]["hp_base"]) + int(Catalog.rules["pvp"]["hp_per_act"]) * (act - 1) + int(Catalog.rules["pvp"]["hp_per_level"]) * (level() - 1)
	return {
		"version": 1, "player_tag": str(picked["id"]), "class": "mage", "act": act,
		"hero_level": level(), "slots": slots, "hp": ghost_hp, "max_hp": ghost_hp,
		"name": str(picked["name"]), "board": rows, "stash": [], "sim_version": "1",
	}


func _echo_fighter() -> Fighter:
	var snap := EchoStore.load_echo(act)
	if snap.is_empty():
		var guardian := Catalog.make_enemy(str(Catalog.rules["boss_enemy"]), 2000, null, _node_row(), act)
		guardian.fighter_name = "Ashen Gaoler"
		return guardian
	return _fighter_from_snapshot(snap)


func _fighter_from_snapshot(snap: Dictionary) -> Fighter:
	var body := Fighter.new()
	body.id = "enemy"
	body.fighter_name = str(snap.get("display_name", snap.get("name", "Your Echo")))
	body.side = "enemy"
	body.max_hp = int(snap["max_hp"])
	body.hp = mini(int(snap.get("hp", snap["max_hp"])), body.max_hp)
	body.archetype = "wraith"
	var uid := 2000
	for row in snap.get("board", []):
		uid += 1
		var item := Catalog.make_item(str(row["item"]), str(row["tier"]), int(row["slot"]), uid)
		item.enchant = str(row.get("enchant", ""))
		body.items.append(item)
	return body


func _ghost_fighter() -> Fighter:
	var snap := ghost_for_run()
	var body := Fighter.new()
	body.id = "enemy"
	body.fighter_name = str(snap["name"])
	body.side = "enemy"
	body.max_hp = int(snap["max_hp"])
	body.hp = body.max_hp
	body.archetype = "wraith"
	var uid := 2000
	for row in snap["board"]:
		uid += 1
		var item := Catalog.make_item(str(row["item"]), str(row["tier"]), int(row["slot"]), uid)
		item.enchant = str(row.get("enchant", ""))
		body.items.append(item)
	return body


func _hero_fighter() -> Fighter:
	var body := Fighter.new()
	body.id = "hero"
	body.fighter_name = "Mage"
	body.side = "hero"
	body.max_hp = max_hp
	body.hp = mini(hp, max_hp)
	body.archetype = "occultist"
	for item in board:
		body.items.append((item as ItemState).duplicate_state())
	Catalog.apply_skills(body, skills)
	return body


func _draw_starters() -> Array:
	var pool: Array = Catalog.starter_ids()
	var count := Catalog.offer_count()
	var ids: Array = []
	var guard := 0
	while ids.size() < count and guard < 40:
		guard += 1
		var id: String = pool[rng.next_index(pool.size())]
		if not ids.has(id):
			ids.append(id)
	var picked: Array = []
	for id in ids:
		picked.append({"item_id": id, "tier": Catalog.roll_tier(rng, 1)})
	return picked


func _reward_offers(count: int, floor_tier: String = "") -> Array:
	var pool: Array = []
	for item_id in Catalog.items.keys():
		if Catalog.rules["starter_only"].has(item_id):
			continue
		pool.append(item_id)
	pool.sort()
	var picked: Array = []
	var guard := 0
	while picked.size() < count and guard < 80:
		guard += 1
		var id: String = pool[rng.next_index(pool.size())]
		var already := false
		for row in picked:
			if str(row["item_id"]) == id:
				already = true
		if already:
			continue
		var tier_name := Catalog.roll_tier(rng, _node_row())
		if floor_tier != "":
			tier_name = Catalog.higher_tier(tier_name, floor_tier)
		picked.append({"item_id": id, "tier": tier_name})
	return picked


func _tier_for_offer(item_id: String) -> String:
	for entry in offers:
		if entry is Dictionary and str(entry.get("item_id", "")) == item_id:
			return str(entry.get("tier", "bronze"))
	return "bronze"


func _has_offer(item_id: String) -> bool:
	for entry in offers:
		if entry is Dictionary and str(entry.get("item_id", "")) == item_id:
			return true
		if entry is String and entry == item_id:
			return true
	return false


func _roll_shop() -> void:
	shop = []
	var mage: Array = []
	var neutral: Array = []
	for item_id in Catalog.items.keys():
		if Catalog.rules["starter_only"].has(item_id):
			continue
		var pool := str(Catalog.items[item_id].get("pool", ""))
		if pool == "mage":
			mage.append(item_id)
		elif pool == "neutral":
			neutral.append(item_id)
	mage.sort()
	neutral.sort()
	var rows: Array = []
	for _i in int(Catalog.rules["shop"]["mage"]):
		rows.append(mage[rng.next_index(mage.size())])
	for _i in int(Catalog.rules["shop"]["neutral"]):
		rows.append(neutral[rng.next_index(neutral.size())])
	var discount := rng.next_index(rows.size())
	for index in rows.size():
		var tier := Catalog.roll_tier(rng, _node_row())
		var item := Catalog.make_item(str(rows[index]), tier, 0, 0)
		var price := item.price
		if index == discount:
			price = maxi(1, price / 2)
		shop.append({"item_id": str(rows[index]), "tier": tier, "price": price, "name": item.card_name, "rule": item.rule, "icon": item.icon, "size": item.size})


func _roll_skill_ids(count: int) -> Array:
	var pool: Array = []
	for skill_id in Catalog.skill_ids():
		if not skills.has(skill_id):
			pool.append(skill_id)
	var picked: Array = []
	var guard := 0
	while picked.size() < count and picked.size() < pool.size() and guard < 40:
		guard += 1
		var id: String = pool[rng.next_index(pool.size())]
		if not picked.has(id):
			picked.append(id)
	return picked


func _roll_skill_shelf() -> Array:
	var shelf: Array = []
	for skill_id in _roll_skill_ids(int(Catalog.rules["shop"]["skill_count"])):
		var row := Catalog.skill_row(str(skill_id))
		shelf.append({
			"id": str(skill_id),
			"price": int(row.get("price", 20)),
			"name": str(row.get("name", skill_id)),
			"text": str(row.get("text", "")),
			"rarity": str(row.get("rarity", "common")),
			"icon": str(row.get("icon", "bolt")),
		})
	return shelf


func _roll_mystery() -> void:
	var weights := {"event": 85, "fight": 10, "shop": 3, "special": 2}
	for key in weights.keys():
		weights[key] = int(weights[key]) + int(mystery_bias.get(key, 0))
	var total := 0
	for key in weights.keys():
		total += int(weights[key])
	var roll := rng.next_index(total)
	var choice := "event"
	var cursor := 0
	for key in ["event", "fight", "shop", "special"]:
		cursor += int(weights[key])
		if roll < cursor:
			choice = key
			break
	for key in weights.keys():
		if key == choice:
			mystery_bias[key] = 0
		else:
			mystery_bias[key] = int(mystery_bias.get(key, 0)) + (85 if key == "event" else (10 if key == "fight" else (3 if key == "shop" else 2)))
	if choice == "fight":
		pending_enemy = str(Catalog.rules["hard_enemies"][rng.next_index(3)])
		phase = "prep"
	elif choice == "shop":
		_roll_shop()
		phase = "shop"
	elif choice == "special":
		var kinds: Array = Catalog.rules["special_kinds"]
		map["nodes"][node_id]["special"] = str(kinds[rng.next_index(kinds.size())])
		phase = "special"
	else:
		phase = "mystery"


func _give(item_id: String, tier: String) -> String:
	var item := Catalog.make_item(item_id, tier, -1, _next_uid())
	if not _board_has_room(item.size) and stash.size() >= stash_slots():
		return "No room on the board or in the stash."
	item.slot = -1
	stash.append(item)
	for slot in range(maxi(0, board_slots() - item.size + 1)):
		if place(item.uid, slot) == "":
			return ""
	return ""


func _board_has_room(size: int) -> bool:
	for slot in range(board_slots() - size + 1):
		var free := true
		for other in board:
			var card: ItemState = other
			if _overlaps(slot, size, card.slot, card.size):
				free = false
		if free:
			return true
	return false


func _upgrade(uid: int) -> String:
	var item := _find(uid)
	if item == null:
		return "No such item."
	if item.tier >= 3:
		return "It is already diamond."
	var slot := item.slot
	var upgraded := Catalog.make_item(item.card_id, Catalog.tier_name(item.tier + 1), slot, item.uid)
	upgraded.enchant = item.enchant
	_detach(uid)
	if slot >= 0:
		board.append(upgraded)
	else:
		stash.append(upgraded)
	return ""


func _find_fuse_pair() -> Array:
	var all: Array = []
	all.append_array(board)
	all.append_array(stash)
	for i in all.size():
		for j in range(i + 1, all.size()):
			var a: ItemState = all[i]
			var b: ItemState = all[j]
			if a.card_id == b.card_id and a.tier == b.tier and a.tier < 3:
				return [a, b]
	return []


func _win_gold_bonus() -> int:
	var total := 0
	for item in board:
		var card: ItemState = item
		for passive in card.passives:
			if str(passive["op"]) == "win_gold":
				total += int(passive["n"])
	return total


func _recompute_max_hp() -> void:
	var bonus := 0
	for item in board:
		var card: ItemState = item
		for passive in card.passives:
			if str(passive["op"]) == "max_hp":
				bonus += int(passive["n"])
	var base := int(Catalog.rules["hero_hp"])
	max_hp = base + bonus + Catalog.skill_max_hp(skills)
	hp = mini(hp, max_hp)


func _add_xp(amount: int) -> void:
	xp += amount


func _gold_span(key: String) -> int:
	var span: Array = Catalog.rules["gold"][key]
	var lo := int(span[0])
	var hi := int(span[1])
	return lo + rng.next_index(hi - lo + 1)


func _current_kind() -> String:
	if phase == "opening" or pending_enemy == str(Catalog.rules["opening_enemy"]) and node_id == "":
		return "opening"
	if node_id == "" or not map.get("nodes", {}).has(node_id):
		return phase
	var kind := str(map["nodes"][node_id]["type"])
	if kind == "fight" and _node_row() <= 3:
		return "easy"
	return kind


func _node_row() -> int:
	if node_id == "":
		return 0
	return int(map["nodes"][node_id]["row"])


func _row_ids(row: int) -> Array:
	var ids: Array = []
	for id in map["nodes"].keys():
		if int(map["nodes"][id]["row"]) == row:
			ids.append(id)
	ids.sort()
	return ids


func _find(uid: int) -> ItemState:
	for item in board:
		if (item as ItemState).uid == uid:
			return item
	for item in stash:
		if (item as ItemState).uid == uid:
			return item
	return null


func _find_board(uid: int) -> ItemState:
	for item in board:
		if (item as ItemState).uid == uid:
			return item
	return null


func _detach(uid: int) -> void:
	var next_board: Array = []
	for item in board:
		if (item as ItemState).uid != uid:
			next_board.append(item)
	board = next_board
	var next_stash: Array = []
	for item in stash:
		if (item as ItemState).uid != uid:
			next_stash.append(item)
	stash = next_stash


func _overlaps_board(slot: int, size: int, ignore_uid: int) -> bool:
	for other in board:
		var card: ItemState = other
		if card.uid == ignore_uid:
			continue
		if _overlaps(slot, size, card.slot, card.size):
			return true
	return false


func _overlaps(slot_a: int, size_a: int, slot_b: int, size_b: int) -> bool:
	return slot_a < slot_b + size_b and slot_b < slot_a + size_a


func _next_uid() -> int:
	_uid += 1
	return _uid


func _mix(seed_value: int, salt: String) -> int:
	var mixed := seed_value & 0xFFFFFFFF
	for index in salt.length():
		mixed = (mixed * 16777619 + salt.unicode_at(index)) & 0xFFFFFFFF
	return mixed if mixed != 0 else 1
