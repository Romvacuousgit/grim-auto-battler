class_name Catalog
extends RefCounted
## Loads items, enemies, and rules from JSON. Combat only sees integers.

static var items: Dictionary = {}
static var enemy_items: Dictionary = {}
static var enemies: Dictionary = {}
static var rules: Dictionary = {}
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
	ready = true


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
		_:
			return 0


static func tier_name(index: int) -> String:
	match clampi(index, 0, 2):
		1:
			return "silver"
		2:
			return "gold"
		_:
			return "bronze"


static func make_item(item_id: String, tier_name: String, slot: int, uid: int) -> ItemState:
	ensure()
	var row: Dictionary = {}
	var scale := 1.0
	if items.has(item_id):
		row = items[item_id]
	else:
		row = enemy_items[item_id]
		var scales: Array = row.get("tier_scale", [1.0, 1.0, 1.0])
		scale = float(scales[tier_index(tier_name)])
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
	item.effects = _effects(row.get("effects", []), tier, scale)
	item.passives = _passives(row.get("passives", []), tier)
	item.rule = _rule(item)
	item.icon = _icon(item)
	item.price = _price(row, item.tier_name, item.size, tier)
	return item


static func make_enemy(enemy_id: String, uid_start: int) -> Fighter:
	ensure()
	var row: Dictionary = enemies[enemy_id]
	var body := Fighter.new()
	body.id = "enemy"
	body.fighter_name = enemy_id
	body.side = "enemy"
	body.max_hp = int(row["hp"])
	body.hp = body.max_hp
	body.alive = true
	body.archetype = _archetype(enemy_id)
	body.extra_passives = _passives(row.get("passives", []), 0)
	var uid := uid_start
	for entry in row.get("board", []):
		uid += 1
		body.items.append(make_item(str(entry["item"]), str(entry.get("tier", "bronze")), int(entry["slot"]), uid))
	return body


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


static func _effects(rows: Array, tier: int, scale: float) -> Array:
	var out: Array = []
	for entry in rows:
		if not (entry is Array) or entry.is_empty():
			continue
		var op := str(entry[0])
		var parsed := {"op": op, "n": 0, "ms": 0}
		if op in ["slow", "freeze", "haste"]:
			parsed["n"] = _scaled(_pick(entry[1], tier) if entry.size() > 1 else 1, scale)
			var seconds = _pick(entry[2], tier) if entry.size() > 2 else 0
			parsed["ms"] = _ms(seconds)
		elif op == "charge_adj":
			parsed["ms"] = _ms(_pick(entry[1], tier) if entry.size() > 1 else 0)
		elif op == "use_right":
			pass
		elif entry.size() > 1:
			parsed["n"] = _scaled(_pick(entry[1], tier), scale)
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
	var base := 12 * size
	if tier == 1:
		return base * 2
	if tier >= 2:
		return base * 4
	return base


static func _scaled(raw, scale: float) -> int:
	return int(round(float(_as_int(raw)) * scale))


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
