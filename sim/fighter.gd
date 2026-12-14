class_name Fighter
extends RefCounted

var id: String = ""
var fighter_name: String = ""
var side: String = "hero"
var hp: int = 1
var max_hp: int = 1
var shield: int = 0
var burn: int = 0
var burn_clock_ms: int = 0
var burn_source: String = ""
var alive: bool = true
var archetype: String = "skeleton"
var items: Array = []
var extra_passives: Array = []
var half_fired: bool = false


func to_dict() -> Dictionary:
	var rows: Array = []
	for item in items:
		rows.append(item.to_dict())
	return {
		"id": id,
		"name": fighter_name,
		"side": side,
		"hp": hp,
		"max_hp": max_hp,
		"shield": shield,
		"burn": burn,
		"burn_clock_ms": burn_clock_ms,
		"burn_source": burn_source,
		"alive": alive,
		"archetype": archetype,
		"items": rows,
		"extra_passives": extra_passives.duplicate(true),
		"half_fired": half_fired,
	}


static func from_dict(data: Dictionary) -> Fighter:
	var fighter := Fighter.new()
	fighter.id = str(data.get("id", ""))
	fighter.fighter_name = str(data.get("name", fighter.id))
	fighter.side = str(data.get("side", "hero"))
	fighter.hp = int(data.get("hp", 1))
	fighter.max_hp = int(data.get("max_hp", fighter.hp))
	fighter.shield = int(data.get("shield", 0))
	fighter.burn = int(data.get("burn", 0))
	fighter.burn_clock_ms = int(data.get("burn_clock_ms", 0))
	fighter.burn_source = str(data.get("burn_source", ""))
	fighter.alive = bool(data.get("alive", fighter.hp > 0))
	fighter.archetype = str(data.get("archetype", "skeleton"))
	fighter.half_fired = bool(data.get("half_fired", false))
	fighter.extra_passives = (data.get("extra_passives", []) as Array).duplicate(true)
	fighter.items = []
	for row in data.get("items", []):
		fighter.items.append(ItemState.from_dict(row))
	return fighter
