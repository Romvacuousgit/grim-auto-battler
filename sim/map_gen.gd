class_name MapGen
extends RefCounted
## Act map. Geometry is a small set of woven layouts; node types, enemies,
## and special rooms are seeded. Counts and spacing follow data/rules.json.

const LAYOUTS: Array = [
	{
		1: [1, 3, 5], 2: [1, 2, 3, 4, 5], 3: [1, 2, 4, 5], 4: [2, 3, 4],
		5: [1, 3, 5], 6: [2, 3, 4], 7: [3], 8: [2, 3, 4], 9: [1, 2, 3, 4, 5],
		10: [2, 3, 4, 5], 11: [2, 3, 4], 12: [2, 3, 4], 13: [3],
	},
	{
		1: [2, 3, 4], 2: [1, 2, 3, 4, 5], 3: [2, 3, 4, 5], 4: [2, 3, 4],
		5: [2, 3, 4], 6: [2, 3, 4], 7: [3], 8: [2, 3, 4], 9: [2, 3, 4],
		10: [1, 2, 3, 4], 11: [2, 3, 4], 12: [2, 3, 4], 13: [3],
	},
	{
		1: [1, 2, 4, 5], 2: [1, 2, 3, 4, 5], 3: [2, 3, 4], 4: [1, 3, 5],
		5: [2, 3, 4], 6: [2, 3, 4], 7: [3], 8: [2, 3, 4], 9: [2, 3, 4, 5],
		10: [2, 3, 4], 11: [2, 3, 4], 12: [2, 3, 4], 13: [3],
	},
]


static func generate(seed_value: int, act: int = 1) -> Dictionary:
	Catalog.ensure()
	var rules: Dictionary = Catalog.rules["map"]
	var rng := RngStream.new()
	rng.set_seed(_mix(seed_value, act))
	var layout: Dictionary = LAYOUTS[rng.next_index(LAYOUTS.size())]
	var full_rest := rng.next_index(2) == 0
	var nodes := {}
	for row in layout.keys():
		for col in layout[row]:
			var id := "r%d_c%d" % [int(row), int(col)]
			nodes[id] = {
				"id": id, "row": int(row), "col": int(col),
				"type": "fight", "enemy_id": "", "special": "", "links": [],
			}
	_link(nodes)
	_assign(nodes, rng, rules, full_rest, seed_value, act)
	return {"act": act, "seed": seed_value, "full_rest_row": full_rest, "nodes": nodes}


static func problems(map: Dictionary) -> PackedStringArray:
	Catalog.ensure()
	var rules: Dictionary = Catalog.rules["map"]
	var nodes: Dictionary = map["nodes"]
	var out: PackedStringArray = []
	var trainer := 0
	var shops := 0
	var elites := 0
	var specials := 0
	var mysteries := 0
	var rests := 0
	var row12_rest := false
	for id in nodes.keys():
		var node: Dictionary = nodes[id]
		var row := int(node["row"])
		var kind := str(node["type"])
		if kind == "trainer":
			trainer += 1
			if row != int(rules["trainer_row"]):
				out.append("trainer off midpoint")
		if kind == "shop":
			shops += 1
		if kind == "elite":
			elites += 1
			if row < 5 or row > 11:
				out.append("elite row")
		if kind == "special":
			specials += 1
		if kind == "mystery":
			mysteries += 1
		if kind == "rest":
			if bool(map["full_rest_row"]) and row == 12:
				row12_rest = true
			else:
				rests += 1
			if row < 5:
				out.append("early rest")
		if row <= 4 and (kind == "rest" or kind == "elite"):
			out.append("early restricted")
		if row == 1 and kind != "fight":
			out.append("row1")
		if row == int(rules["boss_row"]) and kind != "boss":
			out.append("boss")
	if row12_rest:
		rests += 1
	if trainer != 1:
		out.append("trainer count %d" % trainer)
	if rests < int(rules["rest_min"]) or rests > int(rules["rest_max"]):
		out.append("rests %d" % rests)
	if shops < int(rules["shop_min"]) or shops > int(rules["shop_max"]):
		out.append("shops %d" % shops)
	if elites != int(rules["elite_count"]):
		out.append("elites %d" % elites)
	var special_target := int(rules["special_count"])
	if int(map["seed"]) % 1000 == 0:
		special_target -= 1
	if specials != special_target:
		out.append("specials %d" % specials)
	if mysteries != int(rules["mystery_count"]):
		out.append("mysteries %d" % mysteries)
	if not _reachable(nodes):
		out.append("unreachable")
	if _has_back_to_back(nodes):
		out.append("back to back")
	return out


static func _link(nodes: Dictionary) -> void:
	var by_row := {}
	for id in nodes.keys():
		var row := int(nodes[id]["row"])
		if not by_row.has(row):
			by_row[row] = []
		by_row[row].append(id)
	var max_row := 1
	for id in nodes.keys():
		max_row = maxi(max_row, int(nodes[id]["row"]))
	for row in range(1, max_row):
		if not by_row.has(row) or not by_row.has(row + 1):
			continue
		var here: Array = by_row[row]
		var nxt: Array = by_row[row + 1]
		for id in here:
			var node: Dictionary = nodes[id]
			var near: Array = []
			for other_id in nxt:
				if absi(int(nodes[other_id]["col"]) - int(node["col"])) <= 1:
					near.append(other_id)
			near.sort_custom(func(a: String, b: String) -> bool:
				var da := absi(int(nodes[a]["col"]) - int(node["col"]))
				var db := absi(int(nodes[b]["col"]) - int(node["col"]))
				return da < db
			)
			var take := mini(2, near.size())
			for index in take:
				node["links"].append(near[index])
		for other_id in nxt:
			var covered := false
			for id in here:
				if (nodes[id]["links"] as Array).has(other_id):
					covered = true
			if covered:
				continue
			var best := ""
			var best_d := 99
			for id in here:
				var dist := absi(int(nodes[id]["col"]) - int(nodes[other_id]["col"]))
				if dist < best_d:
					best_d = dist
					best = id
			if best != "" and best_d <= 1:
				(nodes[best]["links"] as Array).append(other_id)


static func _assign(nodes: Dictionary, rng: RngStream, rules: Dictionary, full_rest: bool, seed_value: int, act: int) -> void:
	for id in nodes.keys():
		var node: Dictionary = nodes[id]
		var row := int(node["row"])
		if row == 1:
			node["type"] = "fight"
			node["enemy_id"] = _enemy(rng, true)
		elif row == int(rules["trainer_row"]):
			node["type"] = "trainer"
		elif row == int(rules["boss_row"]):
			node["type"] = "boss"
			node["enemy_id"] = str(Catalog.rules["boss_enemy"])
		elif full_rest and row == 12:
			node["type"] = "rest"
	var rest_target := int(rules["rest_min"]) + rng.next_index(int(rules["rest_max"]) - int(rules["rest_min"]) + 1)
	var extra_rests := rest_target - (1 if full_rest else 0)
	var rest_rows: Array = [5, 6, 8, 9, 10]
	if not full_rest:
		rest_rows.append(12)
		rest_rows.append(11)
	_place(nodes, rng, "rest", extra_rests, rest_rows)
	var shop_target := int(rules["shop_min"]) + rng.next_index(int(rules["shop_max"]) - int(rules["shop_min"]) + 1)
	_place(nodes, rng, "shop", shop_target, [2, 4, 6, 8, 10, 12])
	_place(nodes, rng, "elite", int(rules["elite_count"]), [5, 6, 8, 9, 10, 11])
	var special_target := int(rules["special_count"])
	if seed_value % 1000 == 0:
		special_target -= 1
	_place(nodes, rng, "special", special_target, [3, 4, 5, 6, 8, 9, 10, 11])
	_place(nodes, rng, "mystery", int(rules["mystery_count"]), [2, 3, 4, 5, 6, 8, 9, 10, 11])
	var kinds: Array = Catalog.rules["special_kinds"]
	var easy: Array = Catalog.rules["easy_enemies"]
	var hard: Array = Catalog.rules["hard_enemies"]
	var elite: Array = Catalog.rules["elite_enemies"]
	for id in nodes.keys():
		var node: Dictionary = nodes[id]
		if str(node["type"]) == "special":
			node["special"] = str(kinds[rng.next_index(kinds.size())])
		elif str(node["type"]) == "elite":
			node["enemy_id"] = str(elite[rng.next_index(elite.size())])
		elif str(node["type"]) == "fight":
			var pool: Array = easy if int(node["row"]) <= int(rules["easy_rows"]) else hard
			if str(node["enemy_id"]) == "":
				node["enemy_id"] = str(pool[rng.next_index(pool.size())])
	_stamp_fights(nodes, seed_value, act)


static func _stamp_fights(nodes: Dictionary, seed_value: int, act: int) -> void:
	for id in nodes.keys():
		var node: Dictionary = nodes[id]
		var kind := str(node["type"])
		if kind != "fight" and kind != "elite" and kind != "boss":
			continue
		if kind == "boss":
			var echo := EchoStore.load_echo(act)
			if echo.is_empty():
				var guardian := Catalog.make_enemy(str(Catalog.rules["boss_enemy"]), 1, null, int(node["row"]), act)
				_store_fight(node, guardian, false)
			else:
				node["enemy_id"] = "echo"
				node["spectral"] = true
				node["fight_name"] = str(echo.get("display_name", "Your Echo"))
				node["fight_hp"] = int(echo.get("hp", echo.get("max_hp", 1)))
				node["portrait"] = "wraith"
				var pieces: Array = []
				var preview: Array = []
				for row in echo.get("board", []):
					var made := Catalog.make_item(str(row["item"]), str(row["tier"]), int(row["slot"]), 1)
					pieces.append({"item": made.card_id, "tier": made.tier_name, "slot": int(row["slot"])})
					preview.append({"name": made.card_name, "tier": made.tier_name})
				node["pieces"] = pieces
				node["preview_items"] = preview
			continue
		var roll := RngStream.new()
		roll.set_seed(seed_value * 1000 + int(node["row"]) * 17 + int(node["col"]))
		var foe := Catalog.make_enemy(str(node["enemy_id"]), 1, roll, int(node["row"]), act)
		_store_fight(node, foe, false)


static func _store_fight(node: Dictionary, foe: Fighter, spectral: bool) -> void:
	node["fight_name"] = foe.fighter_name
	node["fight_hp"] = foe.max_hp
	node["spectral"] = spectral
	var pieces: Array = []
	var preview: Array = []
	for item in foe.items:
		var card: ItemState = item
		pieces.append({"item": card.card_id, "tier": card.tier_name, "slot": card.slot})
		preview.append({"name": card.card_name, "tier": card.tier_name})
	node["pieces"] = pieces
	node["preview_items"] = preview


static func _place(nodes: Dictionary, rng: RngStream, kind: String, count: int, rows: Array) -> void:
	var ids: Array = []
	for id in nodes.keys():
		var node: Dictionary = nodes[id]
		if str(node["type"]) == "fight" and rows.has(int(node["row"])):
			ids.append(id)
	var placed := 0
	var guard := 0
	while placed < count and guard < 500 and not ids.is_empty():
		guard += 1
		var index := rng.next_index(ids.size())
		var id: String = ids[index]
		ids.remove_at(index)
		if kind != "mystery" and _row_blocked(nodes, id, kind):
			continue
		if kind != "mystery" and _sibling_blocked(nodes, id, kind):
			continue
		nodes[id]["type"] = kind
		placed += 1


static func _row_blocked(nodes: Dictionary, id: String, kind: String) -> bool:
	var row := int(nodes[id]["row"])
	for other_id in nodes.keys():
		if str(nodes[other_id]["type"]) != kind:
			continue
		if absi(int(nodes[other_id]["row"]) - row) == 1:
			return true
	return false


static func _sibling_blocked(nodes: Dictionary, id: String, kind: String) -> bool:
	var parents: Array = []
	for other_id in nodes.keys():
		if (nodes[other_id]["links"] as Array).has(id):
			parents.append(other_id)
	for parent_id in parents:
		for child_id in nodes[parent_id]["links"]:
			if child_id != id and str(nodes[child_id]["type"]) == kind:
				return true
	return false


static func _enemy(rng: RngStream, easy: bool) -> String:
	var pool: Array = Catalog.rules["easy_enemies"] if easy else Catalog.rules["hard_enemies"]
	return str(pool[rng.next_index(pool.size())])


static func _reachable(nodes: Dictionary) -> bool:
	var starts: Array = []
	for id in nodes.keys():
		if int(nodes[id]["row"]) == 1:
			starts.append(id)
	var seen := {}
	var queue: Array = starts.duplicate()
	while not queue.is_empty():
		var id: String = queue.pop_front()
		if seen.has(id):
			continue
		seen[id] = true
		for nxt in nodes[id]["links"]:
			queue.append(nxt)
	if seen.size() != nodes.size():
		return false
	for id in seen.keys():
		if str(nodes[id]["type"]) == "boss":
			return true
	return false


static func _has_back_to_back(nodes: Dictionary) -> bool:
	var banned := ["shop", "rest", "elite", "special", "trainer"]
	for id in nodes.keys():
		var kind := str(nodes[id]["type"])
		if not banned.has(kind):
			continue
		for nxt in nodes[id]["links"]:
			if str(nodes[nxt]["type"]) == kind:
				return true
	return false


static func _mix(seed_value: int, act: int) -> int:
	var mixed := (seed_value + act * 0x9E3779B1) & 0xFFFFFFFF
	return mixed if mixed != 0 else 1
