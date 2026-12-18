extends RefCounted

const SUPPLIES_SCRIPT_PATH := "res://ark/systems/supplies/supplies_service.gd"


func run_suite(_tree: SceneTree) -> Dictionary:
	if not ResourceLoader.exists(SUPPLIES_SCRIPT_PATH):
		return {"passed": 0, "failed": 1, "errors": ["Missing %s" % SUPPLIES_SCRIPT_PATH]}
	var SuppliesScript := load(SUPPLIES_SCRIPT_PATH) as GDScript
	if SuppliesScript == null:
		return {"passed": 0, "failed": 1, "errors": ["Failed to load %s" % SUPPLIES_SCRIPT_PATH]}

	var p := 0
	var f := 0
	var errs: Array[String] = []

	if int(SuppliesScript.call("get_pack_price", 1)) == 250 and int(SuppliesScript.call("get_pack_price", 3)) == 750:
		p += 1
	else:
		f += 1
		errs.append("Supplies pack prices must be 250 (x1) and 750 (x3)")

	var st := SaveService.default_data(1700000000)
	st["coins"] = 1200
	var start_link := int((st["boosters"] as Dictionary).get("link", 0))
	var start_hammer := int((st["boosters"] as Dictionary).get("hammer", 0))

	# x1 pack purchase deducts 250 and grants +1
	var r1: Dictionary = SuppliesScript.call("buy_pack", st, "link", 1)
	if bool(r1.get("ok", false)) and int(st["coins"]) == 950 and int(st["boosters"]["link"]) == start_link + 1:
		p += 1
	else:
		f += 1
		errs.append("Supplies x1 should cost 250 and add +1 charge, got %s" % str(r1))

	# x3 pack purchase deducts 750 and grants +3
	var r3: Dictionary = SuppliesScript.call("buy_pack", st, "hammer", 3)
	if bool(r3.get("ok", false)) and int(st["coins"]) == 200 and int(st["boosters"]["hammer"]) == start_hammer + 3:
		p += 1
	else:
		f += 1
		errs.append("Supplies x3 should cost 750 and add +3 charges, got %s" % str(r3))

	# Insufficient coins (< 250) leaves state untouched
	var fail_r: Dictionary = SuppliesScript.call("buy_pack", st, "compass", 1)
	var before_compass := int(st["boosters"]["compass"])
	if not bool(fail_r.get("ok", false)) and str(fail_r.get("reason", "")) == "insufficient_coins" and int(st["coins"]) == 200 and int(st["boosters"]["compass"]) == before_compass:
		p += 1
	else:
		f += 1
		errs.append("Insufficient coins must reject purchase cleanly without mutating state")

	# No real-money / IAP entries in catalog
	var catalog: Array[Dictionary] = SuppliesScript.call("get_catalog")
	var coins_only := catalog.size() == 4
	for item in catalog:
		if int(item.get("price_single", 0)) != 250 or int(item.get("price_triple", 0)) != 750 or item.has("iap_sku"):
			coins_only = false
	if coins_only:
		p += 1
	else:
		f += 1
		errs.append("Supplies catalog must be 4 coins-only helpers at 250/750")

	return {"passed": p, "failed": f, "errors": errs}
