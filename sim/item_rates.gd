class_name ItemRates
extends RefCounted
## Per-second figures for the build summary. Cooldown of 0 contributes nothing.


static func damage_per_second(item: ItemState) -> float:
	return _per_second(item, ["damage", "burn", "burn_mult"])


static func shield_per_second(item: ItemState) -> float:
	return _per_second(item, ["shield"])


static func _per_second(item: ItemState, ops: Array) -> float:
	if item == null or item.cd_us <= 0:
		return 0.0
	var amount := 0
	for effect in item.effects:
		if ops.has(str(effect["op"])):
			amount += int(effect["n"])
	return float(amount) / (float(item.cd_us) / 1000000.0)
