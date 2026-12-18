class_name SuppliesService
extends RefCounted

## Phase 9 Ark Supplies coins-only helper store (spec §6.8).
## Strictly x1 (250 coins) and x3 (750 coins) packs — zero real-money IAPs.

const PACK_PRICE_SINGLE := 250
const PACK_PRICE_TRIPLE := 750

const ITEMS := [
	{
		"booster": "link",
		"title": "Kin Thread",
		"subtitle": "Completes or links a matching group.",
		"icon": "res://assets/textures/ui_hud/ui_booster_link.png",
	},
	{
		"booster": "lightbulb",
		"title": "Lantern",
		"subtitle": "Reveals and highlights a smart match.",
		"icon": "res://assets/textures/ui_hud/ui_booster_hint.png",
	},
	{
		"booster": "compass",
		"title": "Compass",
		"subtitle": "Unifies scattered matches cleanly.",
		"icon": "res://assets/textures/ui_hud/ui_booster_shuffle.png",
	},
	{
		"booster": "hammer",
		"title": "Mallet",
		"subtitle": "Clears an eligible word or obstacle.",
		"icon": "res://assets/textures/ui_hud/ui_booster_hammer.png",
	},
]


static func get_pack_price(pack_size: int) -> int:
	if pack_size == 1:
		return EconomyService.get_booster_price()
	if pack_size == 3:
		return EconomyService.get_booster_price() * 3
	return 0


static func get_catalog() -> Array[Dictionary]:
	var single_p := get_pack_price(1)
	var triple_p := get_pack_price(3)
	var out: Array[Dictionary] = []
	for item in ITEMS:
		var d := (item as Dictionary).duplicate(true)
		d["price_single"] = single_p
		d["price_triple"] = triple_p
		out.append(d)
	return out


static func buy_pack(state: Dictionary, booster_key: String, pack_size: int) -> Dictionary:
	if not (booster_key in SaveService.BOOSTER_KEYS):
		return {"ok": false, "reason": "invalid_booster"}
	var price := get_pack_price(pack_size)
	if price <= 0:
		return {"ok": false, "reason": "invalid_pack"}
	if int(state.get("coins", 0)) < price:
		return {"ok": false, "reason": "insufficient_coins", "price": price}
	if not EconomyService.spend(state, price):
		return {"ok": false, "reason": "insufficient_coins", "price": price}

	if not (state.get("boosters") is Dictionary):
		state["boosters"] = {}
	var boosters: Dictionary = state["boosters"]
	boosters[booster_key] = maxi(int(boosters.get(booster_key, 0)), 0) + pack_size
	state["boosters"] = boosters

	return {
		"ok": true,
		"booster": booster_key,
		"pack_size": pack_size,
		"price": price,
		"new_charges": int(boosters[booster_key]),
		"coins": int(state.get("coins", 0)),
	}
