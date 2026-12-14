class_name ItemState
extends RefCounted
## One card on a board or in the stash. Charges are integer microseconds.

var uid: int = 0
var card_id: String = ""
var card_name: String = ""
var tier: int = 0
var tier_name: String = "bronze"
var size: int = 1
var slot: int = -1
var tags: Array = []
var is_spell: bool = false
var cls: String = ""
var rarity: String = "Common"
var flavor: String = ""
var rule: String = ""
var icon: String = "bolt"
var badge: String = ""
var price: int = 0
var enchant: String = ""
var starter_only: bool = false
var cd_us: int = 0
var charge_us: int = 0
var haste_us: int = 0
var slow_us: int = 0
var freeze_us: int = 0
var effects: Array = []
var passives: Array = []
var last_trigger_us: int = -1000000000


func occupies() -> Array:
	var slots: Array = []
	if slot < 0:
		return slots
	for index in size:
		slots.append(slot + index)
	return slots


func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"card_id": card_id,
		"tier": tier_name,
		"slot": slot,
		"enchant": enchant,
		"charge_us": charge_us,
		"haste_us": haste_us,
		"slow_us": slow_us,
		"freeze_us": freeze_us,
		"last_trigger_us": last_trigger_us,
	}


func duplicate_state() -> ItemState:
	return from_dict(to_dict())


static func from_dict(data: Dictionary) -> ItemState:
	var item := Catalog.make_item(str(data["card_id"]), str(data.get("tier", "bronze")), int(data.get("slot", -1)), int(data.get("uid", 0)))
	item.enchant = str(data.get("enchant", ""))
	item.charge_us = int(data.get("charge_us", 0))
	item.haste_us = int(data.get("haste_us", 0))
	item.slow_us = int(data.get("slow_us", 0))
	item.freeze_us = int(data.get("freeze_us", 0))
	item.last_trigger_us = int(data.get("last_trigger_us", -1000000000))
	return item
