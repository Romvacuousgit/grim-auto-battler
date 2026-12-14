class_name CombatSim
extends RefCounted
## Fixed 20 Hz combat. Time, charges, and durations are integers.
## deal_damage rejects a dead source and a non-positive amount before
## hit points or shield change.

const DT_MS := 50
const DT_US := 50000
const CD_FLOOR_US := 1000000
const HASTE_CAP_US := 8000000
const SLOW_CAP_US := 8000000
const FREEZE_CAP_US := 4000000
const TRIGGER_LOCK_US := 250000
const MAX_TRIGGERS := 8
const MAX_DEPTH := 3
const OVERTIME_WARN_MS := 20000
const OVERTIME_START_MS := 30000
const HARD_CAP_MS := 60000


static func start(seed_value: int, hero: Fighter, enemy: Fighter) -> Dictionary:
	var rng := RngStream.new()
	rng.set_seed(seed_value if seed_value != 0 else 1)
	var state := {
		"seed": seed_value if seed_value != 0 else 1,
		"time_ms": 0,
		"result": "ongoing",
		"warned": false,
		"triggers": 0,
		"rng": rng,
		"hero": hero,
		"enemy": enemy,
		"log": [],
	}
	_open_fight(state)
	return state


static func step(state: Dictionary) -> Array:
	if str(state["result"]) != "ongoing":
		return []
	var events: Array = []
	state["triggers"] = 0
	state["time_ms"] = int(state["time_ms"]) + DT_MS
	var time_ms := int(state["time_ms"])
	_overtime(state, events)
	if str(state["result"]) == "ongoing":
		_burn_ticks(state, events)
	if str(state["result"]) == "ongoing":
		_decay_controls(state)
		_charge_and_fire(state, events)
	_finish_if_needed(state, events)
	var log: Array = state["log"]
	log.append_array(events)
	return events


static func force_victory(state: Dictionary) -> Array:
	if str(state["result"]) != "ongoing":
		return []
	var events: Array = []
	var enemy: Fighter = state["enemy"]
	if enemy.alive:
		enemy.alive = false
		enemy.hp = 0
		events.append({"type": "death", "time_ms": int(state["time_ms"]), "actor": enemy.id, "cause": "rite"})
	state["result"] = "victory"
	events.append({"type": "end", "time_ms": int(state["time_ms"]), "result": "victory"})
	var log: Array = state["log"]
	log.append_array(events)
	return events


static func run_until_end(state: Dictionary, limit: int = 2000) -> void:
	var guard := 0
	while str(state["result"]) == "ongoing" and guard < limit:
		step(state)
		guard += 1


static func deal_damage(state: Dictionary, source: Fighter, target: Fighter, amount: int, cause: String) -> Dictionary:
	var rejected := {"ok": false, "amount": 0, "hp_loss": 0, "absorbed": 0}
	if target == null:
		return rejected
	if amount <= 0 or not target.alive:
		return rejected
	if cause != "overtime" and (source == null or not source.alive):
		return rejected
	var hp_loss := amount
	var absorbed := 0
	if cause == "burn":
		while hp_loss > 0 and target.shield > 0:
			target.shield -= 1
			absorbed += 1
			hp_loss -= 2
		if hp_loss < 0:
			hp_loss = 0
	elif cause != "overtime":
		absorbed = mini(target.shield, hp_loss)
		target.shield -= absorbed
		hp_loss -= absorbed
	target.hp -= hp_loss
	var killed := false
	if target.hp <= 0:
		target.hp = 0
		target.alive = false
		target.shield = 0
		killed = true
	if killed:
		_maybe_half(state, target)
	return {"ok": true, "amount": amount, "hp_loss": hp_loss, "absorbed": absorbed, "killed": killed, "hp_after": target.hp, "shield_after": target.shield}


static func to_dict(state: Dictionary) -> Dictionary:
	var rng: RngStream = state["rng"]
	return {
		"seed": int(state["seed"]),
		"time_ms": int(state["time_ms"]),
		"result": str(state["result"]),
		"warned": bool(state["warned"]),
		"rng": rng.to_dict(),
		"hero": (state["hero"] as Fighter).to_dict(),
		"enemy": (state["enemy"] as Fighter).to_dict(),
		"log": (state["log"] as Array).duplicate(true),
	}


static func from_dict(data: Dictionary) -> Dictionary:
	var rng := RngStream.from_dict(data.get("rng", {}))
	return {
		"seed": int(data.get("seed", 1)),
		"time_ms": int(data.get("time_ms", 0)),
		"result": str(data.get("result", "ongoing")),
		"warned": bool(data.get("warned", false)),
		"triggers": 0,
		"rng": rng,
		"hero": Fighter.from_dict(data["hero"]),
		"enemy": Fighter.from_dict(data["enemy"]),
		"log": (data.get("log", []) as Array).duplicate(true),
	}


static func _open_fight(state: Dictionary) -> void:
	for fighter in [state["hero"], state["enemy"]]:
		var body: Fighter = fighter
		body.shield = 0
		body.burn = 0
		body.burn_clock_ms = 0
		body.half_fired = false
		var spell_boost := _passive_sum(body, "spell_rate")
		for item in body.items:
			var card: ItemState = item
			card.charge_us = 0
			card.haste_us = 0
			card.slow_us = 0
			card.freeze_us = 0
			if card.is_spell and card.cd_us > 0 and body.side == "hero":
				card.charge_us = card.cd_us / 4
		for passive in body.extra_passives:
			var op := str(passive["op"])
			if op == "start_shield":
				body.shield += int(passive["n"])
			elif op == "start_haste_all":
				for item in body.items:
					var card: ItemState = item
					if card.cd_us > 0:
						card.haste_us = mini(HASTE_CAP_US, int(passive["n"]) * 1000000)
		for item in body.items:
			var card: ItemState = item
			for passive in card.passives:
				if str(passive["op"]) == "start_shield":
					body.shield += int(passive["n"])
		if spell_boost > 0:
			pass
	for fighter in [state["hero"], state["enemy"]]:
		var body: Fighter = fighter
		for passive in body.extra_passives:
			if str(passive["op"]) == "start_burn":
				for other in [state["hero"], state["enemy"]]:
					var foe: Fighter = other
					if foe.id != body.id and foe.alive:
						foe.burn += int(passive["n"])
						foe.burn_source = body.id


static func _overtime(state: Dictionary, events: Array) -> void:
	var time_ms := int(state["time_ms"])
	if time_ms >= OVERTIME_WARN_MS and not bool(state["warned"]):
		state["warned"] = true
		events.append({"type": "warning", "time_ms": time_ms, "text": "The light thins."})
	if time_ms < OVERTIME_START_MS or time_ms % 500 != 0:
		return
	var seconds_past := (time_ms - OVERTIME_START_MS) / 1000
	var amount := 2 + 2 * (seconds_past / 2)
	for fighter in [state["hero"], state["enemy"]]:
		var body: Fighter = fighter
		if not body.alive:
			continue
		var dealt: Dictionary = deal_damage(state, null, body, amount, "overtime")
		if dealt["ok"]:
			events.append(_hit_event(state, "", body.id, dealt, "overtime", ""))
			if dealt["killed"]:
				events.append({"type": "death", "time_ms": time_ms, "actor": body.id, "cause": "overtime"})
	_finish_if_needed(state, events)


static func _burn_ticks(state: Dictionary, events: Array) -> void:
	for fighter in [state["hero"], state["enemy"]]:
		var body: Fighter = fighter
		if body.burn <= 0 or not body.alive:
			continue
		body.burn_clock_ms += DT_MS
		if body.burn_clock_ms < 1000:
			continue
		body.burn_clock_ms -= 1000
		var source := _by_id(state, body.burn_source)
		if source == null or not source.alive:
			body.burn = 0
			body.burn_source = ""
			continue
		var dealt: Dictionary = deal_damage(state, source, body, body.burn, "burn")
		if dealt["ok"]:
			events.append(_hit_event(state, source.id, body.id, dealt, "burn", ""))
			if dealt["killed"]:
				events.append({"type": "death", "time_ms": int(state["time_ms"]), "actor": body.id, "cause": "burn"})
		body.burn = maxi(0, body.burn - 1)
		if body.burn == 0:
			body.burn_source = ""
	_finish_if_needed(state, events)


static func _decay_controls(state: Dictionary) -> void:
	for fighter in [state["hero"], state["enemy"]]:
		var body: Fighter = fighter
		for item in body.items:
			var card: ItemState = item
			if card.haste_us > 0:
				card.haste_us = maxi(0, card.haste_us - DT_US)
			if card.slow_us > 0:
				card.slow_us = maxi(0, card.slow_us - DT_US)
			if card.freeze_us > 0:
				card.freeze_us = maxi(0, card.freeze_us - DT_US)


static func _charge_and_fire(state: Dictionary, events: Array) -> void:
	for fighter in [state["hero"], state["enemy"]]:
		var body: Fighter = fighter
		if not body.alive or str(state["result"]) != "ongoing":
			continue
		var ordered: Array = _sorted(body)
		for item in ordered:
			var card: ItemState = item
			if not body.alive or card.cd_us <= 0:
				continue
			card.charge_us += _gain(body, card)
			var fires := 0
			var threshold := maxi(CD_FLOOR_US, card.cd_us)
			while card.charge_us >= threshold and fires < 3 and body.alive and str(state["result"]) == "ongoing":
				card.charge_us -= threshold
				fires += 1
				_use(state, body, card, 0, events)
				threshold = maxi(CD_FLOOR_US, card.cd_us)


static func _gain(body: Fighter, card: ItemState) -> int:
	if card.cd_us <= 0 or card.freeze_us > 0:
		return 0
	var num := 100
	var den := 100
	if card.haste_us > 0:
		num *= 2
	if card.slow_us > 0:
		den *= 2
	if card.is_spell:
		num = num * _spell_rate(body, card) / 100
	return (DT_US * num) / den


static func _spell_rate(body: Fighter, card: ItemState) -> int:
	var best := 100
	for item in body.items:
		var other: ItemState = item
		if other.uid == card.uid:
			continue
		for passive in other.passives:
			if str(passive["op"]) == "spell_rate":
				best = maxi(best, int(passive["pct"]))
	return best


static func _use(state: Dictionary, body: Fighter, card: ItemState, depth: int, events: Array) -> void:
	if depth > MAX_DEPTH or not body.alive:
		return
	if depth > 0:
		if int(state["triggers"]) >= MAX_TRIGGERS:
			return
		state["triggers"] = int(state["triggers"]) + 1
		if int(state["time_ms"]) * 1000 - card.last_trigger_us < TRIGGER_LOCK_US:
			return
		card.last_trigger_us = int(state["time_ms"]) * 1000
	events.append({
		"type": "cast",
		"time_ms": int(state["time_ms"]),
		"actor": body.id,
		"item_uid": card.uid,
		"card_id": card.card_id,
		"card_name": card.card_name,
		"depth": depth,
	})
	for effect in card.effects:
		if not body.alive or str(state["result"]) != "ongoing":
			return
		_apply_effect(state, body, card, effect, depth, events)
	_apply_enchant(state, body, card, events)
	_on_neighbor_used(state, body, card, depth, events)


static func _apply_effect(state: Dictionary, body: Fighter, card: ItemState, effect: Dictionary, depth: int, events: Array) -> void:
	var op := str(effect["op"])
	var foe := _opponent(state, body)
	match op:
		"damage":
			_hit(state, body, foe, int(effect["n"]), "skill", card, events)
		"burn":
			if foe != null and foe.alive and int(effect["n"]) > 0 and body.alive:
				foe.burn += int(effect["n"])
				foe.burn_source = body.id
				events.append({"type": "status", "time_ms": int(state["time_ms"]), "actor": body.id, "target": foe.id, "status": "burn", "amount": int(effect["n"]), "card_id": card.card_id})
				_on_burn(state, body, card, events)
		"shield":
			if body.alive and int(effect["n"]) > 0:
				body.shield += int(effect["n"])
				events.append({"type": "shield", "time_ms": int(state["time_ms"]), "actor": body.id, "target": body.id, "amount": int(effect["n"]), "shield_after": body.shield, "card_id": card.card_id})
		"heal":
			if body.alive and int(effect["n"]) > 0:
				body.hp = mini(body.max_hp, body.hp + int(effect["n"]))
				events.append({"type": "heal", "time_ms": int(state["time_ms"]), "actor": body.id, "amount": int(effect["n"]), "hp_after": body.hp, "card_id": card.card_id})
		"slow":
			_control(state, foe, card, "slow", int(effect["n"]), int(effect["ms"]) * 1000, false, events)
		"freeze":
			var froze := _control(state, foe, card, "freeze", int(effect["n"]), int(effect["ms"]) * 1000, false, events)
			if froze:
				_on_freeze(state, body, card, events)
		"haste":
			_control(state, body, card, "haste", int(effect["n"]), int(effect["ms"]) * 1000, true, events)
		"charge_adj":
			for other in _adjacent(body, card):
				_add_charge(other, int(effect["ms"]) * 1000)
		"use_right":
			var right := _right_of(body, card)
			if right != null and right.cd_us > 0:
				_use(state, body, right, depth + 1, events)
		"burn_mult":
			if foe != null and int(effect["n"]) > 0:
				_hit(state, body, foe, foe.burn * int(effect["n"]), "skill", card, events)


static func _hit(state: Dictionary, source: Fighter, target: Fighter, amount: int, cause: String, card: ItemState, events: Array) -> void:
	if target == null:
		return
	var dealt: Dictionary = deal_damage(state, source, target, amount, cause)
	if not dealt["ok"]:
		return
	events.append(_hit_event(state, source.id if source != null else "", target.id, dealt, cause, card.card_id if card != null else ""))
	if dealt.get("killed", false):
		events.append({"type": "death", "time_ms": int(state["time_ms"]), "actor": target.id, "cause": cause})
		_finish_if_needed(state, events)


static func _control(state: Dictionary, body: Fighter, source_card: ItemState, kind: String, count: int, duration_us: int, skip_source: bool, events: Array) -> bool:
	if body == null or count <= 0 or duration_us <= 0 or not body.alive:
		return false
	var chosen := _pick_cards(state, body, source_card if skip_source else null, kind, count)
	if chosen.is_empty():
		return false
	var cap := HASTE_CAP_US if kind == "haste" else (FREEZE_CAP_US if kind == "freeze" else SLOW_CAP_US)
	for item in chosen:
		var card: ItemState = item
		if kind == "haste":
			card.haste_us = mini(cap, card.haste_us + duration_us)
		elif kind == "slow":
			card.slow_us = mini(cap, card.slow_us + duration_us)
		else:
			card.freeze_us = mini(cap, card.freeze_us + duration_us)
		events.append({"type": "status", "time_ms": int(state["time_ms"]), "actor": source_card.card_id if source_card != null else "", "target": body.id, "status": kind, "item_uid": card.uid, "card_id": card.card_id, "ms": duration_us / 1000})
	return true


static func _pick_cards(state: Dictionary, body: Fighter, skip: ItemState, kind: String, count: int) -> Array:
	var fresh: Array = []
	var stale: Array = []
	for item in _sorted(body):
		var card: ItemState = item
		if card.cd_us <= 0:
			continue
		if skip != null and card.uid == skip.uid:
			continue
		var already := false
		if kind == "haste":
			already = card.haste_us > 0
		elif kind == "slow":
			already = card.slow_us > 0
		else:
			already = card.freeze_us > 0
		if already:
			stale.append(card)
		else:
			fresh.append(card)
	var pool: Array = fresh.duplicate()
	pool.append_array(stale)
	var rng: RngStream = state["rng"]
	var picked: Array = []
	var guard := pool.size()
	while picked.size() < count and not pool.is_empty() and guard >= 0:
		guard -= 1
		var index := rng.next_index(pool.size())
		picked.append(pool[index])
		pool.remove_at(index)
	return picked


static func _apply_enchant(state: Dictionary, body: Fighter, card: ItemState, events: Array) -> void:
	if card.enchant == "":
		return
	var spec: Dictionary = Catalog.enchantment(card.enchant)
	if spec.is_empty() or not body.alive:
		return
	var op := str(spec.get("op", ""))
	var foe := _opponent(state, body)
	match op:
		"burn":
			if foe != null and foe.alive and int(spec.get("n", 0)) > 0:
				foe.burn += int(spec["n"])
				foe.burn_source = body.id
				events.append({"type": "status", "time_ms": int(state["time_ms"]), "actor": body.id, "target": foe.id, "status": "burn", "amount": int(spec["n"]), "card_id": card.card_id})
		"shield":
			if int(spec.get("n", 0)) > 0:
				body.shield += int(spec["n"])
				events.append({"type": "shield", "time_ms": int(state["time_ms"]), "actor": body.id, "target": body.id, "amount": int(spec["n"]), "shield_after": body.shield, "card_id": card.card_id})
		"slow":
			_control(state, foe, card, "slow", int(spec.get("n", 1)), int(spec.get("ms", 1000)) * 1000, false, events)


static func _on_burn(state: Dictionary, body: Fighter, source_card: ItemState, events: Array) -> void:
	for item in body.items:
		var card: ItemState = item
		for passive in card.passives:
			if str(passive["op"]) != "on_burn_charge":
				continue
			if not _can_trigger(state, card):
				continue
			for other in _adjacent(body, card):
				if other.tags.has("Fire"):
					_add_charge(other, int(passive["ms"]) * 1000)
			events.append({"type": "trigger", "time_ms": int(state["time_ms"]), "card_id": card.card_id, "op": "on_burn_charge"})


static func _on_freeze(state: Dictionary, body: Fighter, source_card: ItemState, events: Array) -> void:
	for item in body.items:
		var card: ItemState = item
		for passive in card.passives:
			if str(passive["op"]) != "on_freeze_damage":
				continue
			if not _can_trigger(state, card):
				continue
			var foe := _opponent(state, body)
			_hit(state, body, foe, int(passive["n"]), "skill", card, events)


static func _on_neighbor_used(state: Dictionary, body: Fighter, used: ItemState, depth: int, events: Array) -> void:
	for item in body.items:
		var card: ItemState = item
		if card.uid == used.uid or not _adjacent_items(card, used):
			continue
		for passive in card.passives:
			if str(passive["op"]) != "on_use_charge_adj":
				continue
			if not _can_trigger(state, card):
				continue
			for other in _adjacent(body, card):
				if other.uid != used.uid:
					_add_charge(other, int(passive["ms"]) * 1000)


static func _can_trigger(state: Dictionary, card: ItemState) -> bool:
	if int(state["triggers"]) >= MAX_TRIGGERS:
		return false
	var now := int(state["time_ms"]) * 1000
	if now - card.last_trigger_us < TRIGGER_LOCK_US:
		return false
	state["triggers"] = int(state["triggers"]) + 1
	card.last_trigger_us = now
	return true


static func _maybe_half(state: Dictionary, body: Fighter) -> void:
	if body.half_fired or body.hp > body.max_hp / 2:
		return
	var wants := false
	for passive in body.extra_passives:
		if str(passive.get("op", "")) == "half_unchained":
			wants = true
	if not wants:
		return
	body.half_fired = true
	if body.alive:
		body.shield += 20
	for item in body.items:
		var card: ItemState = item
		if card.cd_us > 0:
			card.haste_us = mini(HASTE_CAP_US, card.haste_us + 5000000)


static func _add_charge(card: ItemState, amount_us: int) -> void:
	if card == null or card.cd_us <= 0 or amount_us <= 0:
		return
	var cap := maxi(CD_FLOOR_US, card.cd_us)
	card.charge_us = mini(cap, card.charge_us + amount_us)


static func _finish_if_needed(state: Dictionary, events: Array) -> void:
	if str(state["result"]) != "ongoing":
		return
	var hero: Fighter = state["hero"]
	var enemy: Fighter = state["enemy"]
	var ended := ""
	if not hero.alive:
		ended = "defeat"
	elif not enemy.alive:
		ended = "victory"
	elif int(state["time_ms"]) >= HARD_CAP_MS:
		ended = "defeat"
	if ended == "":
		return
	state["result"] = ended
	events.append({"type": "end", "time_ms": int(state["time_ms"]), "result": ended})


static func _hit_event(state: Dictionary, actor: String, target: String, dealt: Dictionary, cause: String, card_id: String) -> Dictionary:
	return {
		"type": "damage",
		"time_ms": int(state["time_ms"]),
		"actor": actor,
		"target": target,
		"amount": int(dealt["amount"]),
		"hp_loss": int(dealt["hp_loss"]),
		"absorbed": int(dealt["absorbed"]),
		"hp_after": int(dealt.get("hp_after", 0)),
		"shield_after": int(dealt.get("shield_after", 0)),
		"cause": cause,
		"card_id": card_id,
	}


static func _opponent(state: Dictionary, body: Fighter) -> Fighter:
	if body.side == "hero":
		return state["enemy"]
	return state["hero"]


static func _by_id(state: Dictionary, fighter_id: String) -> Fighter:
	var hero: Fighter = state["hero"]
	var enemy: Fighter = state["enemy"]
	if hero.id == fighter_id:
		return hero
	if enemy.id == fighter_id:
		return enemy
	return null


static func _sorted(body: Fighter) -> Array:
	var rows: Array = body.items.duplicate()
	rows.sort_custom(func(a: ItemState, b: ItemState) -> bool:
		if a.slot == b.slot:
			return a.uid < b.uid
		return a.slot < b.slot
	)
	return rows


static func _adjacent(body: Fighter, card: ItemState) -> Array:
	var found: Array = []
	for item in body.items:
		var other: ItemState = item
		if other.uid != card.uid and _adjacent_items(card, other):
			found.append(other)
	return found


static func _adjacent_items(a: ItemState, b: ItemState) -> bool:
	if a.slot < 0 or b.slot < 0:
		return false
	return a.slot + a.size == b.slot or b.slot + b.size == a.slot


static func _right_of(body: Fighter, card: ItemState) -> ItemState:
	var best: ItemState = null
	for item in body.items:
		var other: ItemState = item
		if other.slot > card.slot and (best == null or other.slot < best.slot):
			if card.slot + card.size == other.slot:
				best = other
	return best


static func _passive_sum(body: Fighter, op: String) -> int:
	var total := 0
	for item in body.items:
		var card: ItemState = item
		for passive in card.passives:
			if str(passive["op"]) == op:
				total += int(passive["n"])
	return total
