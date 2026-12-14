class_name Catalog
extends RefCounted
## Loads items, enemies, and rules from JSON. Combat only sees integers.

static var items: Dictionary = {}
static var enemy_items: Dictionary = {}
static var enemies: Dictionary = {}
static var rules: Dictionary = {}
static var skills: Dictionary = {}
static var ready: bool = false


static func ensure() -> void:
	if ready:
		return
	var item_doc: Dictionary = _read("res://data/items.json")
	for row in item_doc["items"]:
		items[str(row["id"])] = row
	var foe_doc: Dictionary = _read("res://data/enemies.json")
	for row in foe_doc["enemy_items"]:
		enemy_items[str(row["id"])] = row
	for row in foe_doc["enemies"]:
		enemies[str(row["id"])] = row
	rules = _read("res://data/rules.json")
	var skill_doc: Dictionary = _read("res://data/skills.json")
	for row in skill_doc["skills"]:
		skills[str(row["id"])] = row
	ready = true


static func skill_ids() -> Array:
	ensure()
	var ids: Array = skills.keys()
	ids.sort()
	return ids


static func skill_row(skill_id: String) -> Dictionary:
	ensure()
	return skills.get(skill_id, {})


static func apply_skills(body: Fighter, ids: Array) -> void:
	for skill_id in ids:
		var row := skill_row(str(skill_id))
		for effect in row.get("effects", []):
			_apply_skill_effect(body, effect)


static func skill_max_hp(ids: Array) -> int:
	var total := 0
	for skill_id in ids:
		for effect in skill_row(str(skill_id)).get("effects", []):
			if str(effect.get("op", "")) == "max_hp":
				total += int(effect["n"])
	return total


static func _apply_skill_effect(body: Fighter, effect: Dictionary) -> void:
	var op := str(effect.get("op", ""))
	var n := int(effect.get("n", 0))
	match op:
		"damage_add", "burn_add", "shield_add":
			var which := op.trim_suffix("_add")
			for item in body.items:
				var card: ItemState = item
				for parsed in card.effects:
					if str(parsed["op"]) == which:
						parsed["n"] = int(parsed["n"]) + n
		"cooldown_cut_ms":
			for item in body.items:
				var card: ItemState = item
				if card.cd_us > 0:
					card.cd_us = maxi(1000000, card.cd_us - n * 1000)
		"leftmost_burn":
			_add_edge_effect(body, true, {"op": "burn", "n": n, "ms": 0})
		"leftmost_slow":
			_add_edge_effect(body, true, {"op": "slow", "n": n, "ms": int(effect.get("ms", 2000))})
		"rightmost_freeze":
			_add_edge_effect(body, false, {"op": "freeze", "n": n, "ms": int(effect.get("ms", 2000))})
		"rightmost_shield":
			_add_edge_effect(body, false, {"op": "shield", "n": n, "ms": 0})
		"adjacent_damage":
			_adjacent_damage(body, n)
		"start_burn", "start_shield":
			body.extra_passives.append({"op": op, "n": n, "ms": 0})
		"start_haste_s":
			body.extra_passives.append({"op": "start_haste_all", "n": n, "ms": 0})
		_:
			pass


static func _edge_item(body: Fighter, left: bool) -> ItemState:
	var chosen: ItemState = null
	for item in body.items:
		var card: ItemState = item
		if chosen == null:
			chosen = card
		elif left and card.slot < chosen.slot:
			chosen = card
		elif not left and card.slot > chosen.slot:
			chosen = card
	return chosen


static func _add_edge_effect(body: Fighter, left: bool, effect: Dictionary) -> void:
	var card := _edge_item(body, left)
	if card != null:
		card.effects.append(effect)


static func _adjacent_damage(body: Fighter, n: int) -> void:
	var left := _edge_item(body, true)
	if left == null:
		return
	var end := left.slot + left.size
	for item in body.items:
		var card: ItemState = item
		if card.uid == left.uid:
			continue
		if card.slot + card.size == left.slot or card.slot == end:
			for parsed in card.effects:
				if str(parsed["op"]) == "damage":
					parsed["n"] = int(parsed["n"]) + n


static func offer_count() -> int:
	ensure()
	return int(rules["starter_offer_count"])


static func starter_ids() -> Array:
	ensure()
	var ids: Array = []
	for item_id in items.keys():
		if bool(items[item_id].get("starter", false)):
			ids.append(item_id)
	ids.sort()
	return ids


static func tier_index(tier_name: String) -> int:
	match tier_name:
		"silver":
			return 1
		"gold":
			return 2
		"diamond":
			return 3
		_:
			return 0


static func tier_name(index: int) -> String:
	match clampi(index, 0, 3):
		1:
			return "silver"
		2:
			return "gold"
		3:
			return "diamond"
		_:
			return "bronze"


static func tier_multiplier(tier: int) -> float:
	ensure()
	var table: Array = rules.get("tier_multipliers", [1.0, 1.67, 2.67, 4.0])
	return float(table[clampi(tier, 0, table.size() - 1)])


static func pretty_name(enemy_id: String) -> String:
	var parts := enemy_id.split(" ", false)
	if parts.size() >= 2 and _is_road_code(str(parts[0])):
		return " ".join(parts.slice(1))
	return enemy_id


static func _is_road_code(token: String) -> bool:
	if token.is_empty() or token.length() > 3:
		return false
	for index in token.length():
		var ch := token.unicode_at(index)
		var digit := ch >= 48 and ch <= 57
		var upper := ch >= 65 and ch <= 90
		if not digit and not upper:
			return false
	return true


static func higher_tier(a: String, b: String) -> String:
	return tier_name(maxi(tier_index(a), tier_index(b)))


## Deterministic tier from the odds in data/rules.json. `row` 0 is the opening fight.
static func roll_tier(rng: RngStream, row: int) -> String:
	ensure()
	var odds_root: Dictionary = rules["tier_odds"]
	var late_row := int(rules.get("tier_odds_late_row", 8))
	var odds: Array = odds_root["late"] if row >= late_row else odds_root["early"]
	var roll := rng.next_index(100)
	var cursor := 0
	for index in odds.size():
		cursor += int(odds[index])
		if roll < cursor:
			return tier_name(index)
	return "bronze"


static func make_item(item_id: String, tier_name: String, slot: int, uid: int) -> ItemState:
	ensure()
	var row: Dictionary = {}
	if items.has(item_id):
		row = items[item_id]
	else:
		row = enemy_items[item_id]
	var tier := tier_index(tier_name)
	var item := ItemState.new()
	item.uid = uid
	item.card_id = item_id
	item.card_name = str(row.get("name", item_id))
	item.tier = tier
	item.tier_name = tier_name(tier)
	item.size = maxi(1, _as_int(row.get("size", 1)))
	item.slot = slot
	item.tags = row.get("tags", [])
	item.is_spell = item.tags.has("Spell")
	item.cls = str(row.get("pool", "enemy"))
	item.rarity = str(row.get("rarity", "common"))
	item.flavor = str(row.get("flavor", ""))
	var only: Array = rules.get("starter_only", [])
	item.starter_only = only.has(item_id)
	var cd_raw = row.get("cooldown_s", row.get("cd", null))
	if cd_raw == null:
		item.cd_us = 0
	else:
		item.cd_us = _us(_pick(cd_raw, tier))
	item.effects = _effects(row.get("effects", []), tier)
	item.passives = _passives(row.get("passives", []), tier)
	item.rule = _rule(item)
	item.icon = _icon(item)
	item.badge = _badge(item)
	item.price = _price(row, item.tier_name, item.size, tier)
	return item


static func act_scale(act: int) -> float:
	ensure()
	var table: Array = rules.get("act_enemy_scale", [1.0])
	return float(table[clampi(act - 1, 0, table.size() - 1)])


static func make_enemy(enemy_id: String, uid_start: int, rng: RngStream = null, map_row: int = 0, act: int = 1) -> Fighter:
	ensure()
	var row: Dictionary = enemies[enemy_id]
	var body := Fighter.new()
	body.id = "enemy"
	body.fighter_name = pretty_name(enemy_id)
	body.side = "enemy"
	var scale := act_scale(act)
	body.max_hp = int(round(float(row["hp"]) * scale))
	body.hp = body.max_hp
	body.alive = true
	body.archetype = _archetype(enemy_id)
	body.extra_passives = _passives(row.get("passives", []), 0)
	var uid := uid_start
	for entry in row.get("board", []):
		uid += 1
		var tier_name := str(entry.get("tier", "bronze"))
		if rng != null:
			tier_name = higher_tier(tier_name, roll_tier(rng, map_row))
		var piece := make_item(str(entry["item"]), tier_name, int(entry["slot"]), uid)
		if scale > 1.001:
			_scale_effects(piece, scale)
		body.items.append(piece)
	return body


static func _scale_effects(item: ItemState, scale: float) -> void:
	for effect in item.effects:
		if str(effect["op"]) in ["damage", "burn", "shield", "heal"]:
			effect["n"] = int(round(float(effect["n"]) * scale))


static func level_for_xp(total_xp: int) -> Dictionary:
	ensure()
	var chosen: Dictionary = rules["levels"][0]
	for row in rules["levels"]:
		if total_xp >= int(row["xp_total"]):
			chosen = row
	return chosen


static func enchantment(enchant_id: String) -> Dictionary:
	ensure()
	for row in rules["enchantments"]:
		if str(row["id"]) == enchant_id:
			return row
	return {}


static func _archetype(enemy_id: String) -> String:
	if enemy_id.find("Rat") >= 0 or enemy_id.find("Hound") >= 0 or enemy_id.find("Thrall") >= 0:
		return "zombie"
	if enemy_id.find("Gaoler") >= 0:
		return "skeleton"
	return "skeleton"


static func _effects(rows: Array, tier: int) -> Array:
	var out: Array = []
	for entry in rows:
		if not (entry is Array) or entry.is_empty():
			continue
		var op := str(entry[0])
		var parsed := {"op": op, "n": 0, "ms": 0}
		if op in ["slow", "freeze", "haste"]:
			parsed["n"] = value_at(entry[1], tier) if entry.size() > 1 else 1
			if entry.size() > 2 and entry[2] is Array:
				parsed["ms"] = _ms(float(value_at(entry[2], tier)))
			elif entry.size() > 2:
				parsed["ms"] = _ms(entry[2])
		elif op == "charge_adj":
			parsed["ms"] = _ms(float(value_at(entry[1], tier)) if entry.size() > 1 else 0.0)
		elif op == "use_right":
			pass
		elif entry.size() > 1:
			parsed["n"] = value_at(entry[1], tier)
		out.append(parsed)
	return out


static func _passives(rows: Array, tier: int) -> Array:
	var out: Array = []
	for entry in rows:
		if not (entry is Array) or entry.is_empty():
			continue
		var op := str(entry[0])
		var parsed := {"op": op, "n": 0, "ms": 0, "pct": 100}
		if entry.size() > 1 and entry[1] != null:
			var raw = _pick(entry[1], tier)
			if op == "spell_rate":
				parsed["pct"] = _as_int(float(raw) * 100.0)
			elif op in ["on_burn_charge", "on_use_charge_adj"]:
				parsed["ms"] = _ms(raw)
			else:
				parsed["n"] = _as_int(raw)
		out.append(parsed)
	return out


static func _rule(item: ItemState) -> String:
	var bits: PackedStringArray = []
	for effect in item.effects:
		match str(effect["op"]):
			"damage":
				bits.append("%d damage" % int(effect["n"]))
			"burn":
				bits.append("Burn %d" % int(effect["n"]))
			"shield":
				bits.append("Shield %d" % int(effect["n"]))
			"heal":
				bits.append("Heal %d" % int(effect["n"]))
			"slow":
				bits.append("Slow %d" % int(effect["n"]))
			"freeze":
				bits.append("Freeze %d" % int(effect["n"]))
			"haste":
				bits.append("Haste %d" % int(effect["n"]))
			"charge_adj":
				bits.append("Charge neighbors")
			"use_right":
				bits.append("Use the item on the right")
			"burn_mult":
				bits.append("Damage = Burn x%d" % int(effect["n"]))
	for passive in item.passives:
		match str(passive["op"]):
			"start_shield":
				bits.append("Fight start: Shield %d" % int(passive["n"]))
			"max_hp":
				bits.append("+%d max life" % int(passive["n"]))
			"win_gold":
				bits.append("+%d gold on a win" % int(passive["n"]))
			"spell_rate":
				bits.append("Other spells quicken")
			"on_burn_charge":
				bits.append("Burn charges adjacent Fire")
			"on_freeze_damage":
				bits.append("A freeze strikes for %d" % int(passive["n"]))
	if bits.is_empty():
		return item.card_name
	return ", ".join(bits)


static func _icon(item: ItemState) -> String:
	if item.tags.has("Fire"):
		return "burn"
	if item.tags.has("Frost"):
		return "frost"
	if item.tags.has("Ward"):
		return "ward"
	for effect in item.effects:
		var op := str(effect["op"])
		if op == "damage" or op == "burn_mult":
			return "bolt"
		if op == "shield":
			return "ward"
		if op == "burn":
			return "burn"
	return "strike"


static func _price(row: Dictionary, tier_name: String, size: int, tier: int) -> int:
	if row.has("price"):
		var table: Dictionary = row["price"]
		if table.has(tier_name):
			return int(table[tier_name])
		if tier_name == "diamond" and table.has("gold"):
			return int(table["gold"]) * 2
	var base := 12 * size
	return int(round(float(base) * tier_multiplier(tier)))


## Bronze is the base. Later tiers use the authored array when it has that index,
## otherwise the last authored value scaled by the tier multipliers in rules.
static func value_at(raw, tier: int) -> int:
	if raw is Array:
		if raw.is_empty():
			return 0
		if tier < raw.size():
			return _as_int(raw[tier])
		var last := _as_int(raw[raw.size() - 1])
		var last_m := tier_multiplier(raw.size() - 1)
		var want := tier_multiplier(tier)
		if last_m <= 0.001:
			return last
		return int(round(float(last) * want / last_m))
	return int(round(float(_as_int(raw)) * tier_multiplier(tier)))


static func _badge(item: ItemState) -> String:
	for effect in item.effects:
		var op := str(effect["op"])
		if op in ["damage", "shield", "burn", "heal", "burn_mult"]:
			return str(int(effect["n"]))
	return ""


static func _pick(raw, tier: int):
	if raw is Array:
		if raw.is_empty():
			return 0
		return raw[clampi(tier, 0, raw.size() - 1)]
	return raw


static func _as_int(value) -> int:
	if value == null:
		return 0
	if value is bool:
		return 1 if value else 0
	return int(round(float(value)))


static func _ms(value) -> int:
	return _as_int(float(value) * 1000.0)


static func _us(value) -> int:
	return _as_int(float(value) * 1000000.0)


static func _read(path: String):
	return JSON.parse_string(FileAccess.get_file_as_string(path))
