class_name LevelSession
extends RefCounted

## Phase 6 session adapter over locked BoardController, MergeRuleEngine,
## GameManager, EconomyService, DifficultyService, and MapCatalog.
## Exposes clean typed state and signals for ArkGameplayHUD, PauseSheet,
## results flows, and Phase 7/8 systems.

signal state_updated(snapshot: Dictionary)
signal moves_changed(moves: int, delta: int)
signal group_completed(completed: int, total: int, title: String)
signal merge_feedback(accepted: bool, reason: String)
signal rescue_updated(info: Dictionary)
signal out_of_moves_triggered(info: Dictionary)
signal level_completed(summary: Dictionary)
signal level_lost(info: Dictionary)
signal paused_changed(paused: bool)

signal combo_updated(multiplier: int, coins_added: int, total_bonus_coins: int)
signal special_bubble_spawned(kind: String)
signal special_bubble_used(kind: String, result: Dictionary)
signal name_it_offered(real_title: String, choices: Array)
signal name_it_resolved(correct: bool, coins_added: int)

const BOOSTER_DISPLAY_NAMES := {
	"link": "Kin Thread",
	"lightbulb": "Lantern",
	"compass": "Compass",
	"hammer": "Mallet",
}

var level_index: int = 0
var level_num: int = 1
var tier: String = "easy"
var realm: String = "ocean"
var territory_id: String = ""
var territory_name: String = ""
var territory_mascot_id: String = MascotCatalog.DEFAULT_MASCOT_ID

var moves: int = 0
var initial_moves: int = 0
var moves_used: int = 0
var moves_from_revive: int = 0
var revive_buy_count: int = 0

var groups_completed: int = 0
var groups_total: int = 1
var groups_remaining: int = 1

var rescue_active: bool = false
var rescue_mascot_id: String = MascotCatalog.DEFAULT_MASCOT_ID
var rescue_mascot_name: String = "Pip"
var rescue_remaining: int = 0
var rescue_required: int = 0
var next_friend_in_levels: int = 0
var next_friend_name: String = ""

var combo_multiplier: int = 1
var combo_bonus_coins: int = 0
var name_it_hits: int = 0
var special_bubble_kind: String = ""
var completed_categories: Array[String] = []
var fair_winds_streak: int = 0
var fair_winds_pre_equipped: Dictionary = {}

var combo_system: ComboSystem = ComboSystem.new()
var special_system: SpecialBubbleSystem = SpecialBubbleSystem.new("ocean")

var is_paused: bool = false
var is_ended: bool = false
var hammer_targeting: bool = false

var _bc: BoardController = null
var _gm: Node = null
var _last_moves: int = -1
var _juice_wired: bool = false
var _active_name_it_title: String = ""
var _active_name_it_choices: Array[String] = []
var _active_name_it_token: int = 0
var _companion_perk_meta: Dictionary = {"free_lantern_used": false}
var _applied_companion_start: Dictionary = {}


func bind(bc: BoardController, gm: Node) -> void:
	unbind()
	_bc = bc
	_gm = gm
	if _bc != null:
		_bc.board_changed.connect(_on_board_changed)
		_bc.merge_succeeded.connect(_on_merge_succeeded)
		_bc.merge_rejected.connect(_on_merge_rejected)
		_bc.category_popped.connect(_on_category_popped)
		_bc.rescue_countdown_stepped.connect(_on_rescue_stepped)
		_bc.animal_rescued.connect(_on_animal_rescued)
		_bc.hammer_targeting_changed.connect(_on_hammer_targeting_changed)
	if _gm != null:
		if _gm.has_signal("coins_changed"):
			_gm.connect("coins_changed", Callable(self, "_on_economy_updated"))
		if _gm.has_signal("boosters_changed"):
			_gm.connect("boosters_changed", Callable(self, "_on_economy_updated"))


func unbind() -> void:
	if _juice_wired:
		if combo_system != null and combo_system.combo_changed.is_connected(_on_combo_changed):
			combo_system.combo_changed.disconnect(_on_combo_changed)
		if special_system != null and special_system.special_spawned.is_connected(_on_special_spawned):
			special_system.special_spawned.disconnect(_on_special_spawned)
		if special_system != null and special_system.special_consumed.is_connected(_on_special_consumed):
			special_system.special_consumed.disconnect(_on_special_consumed)
		_juice_wired = false
	if _bc != null and is_instance_valid(_bc):
		if _bc.board_changed.is_connected(_on_board_changed):
			_bc.board_changed.disconnect(_on_board_changed)
		if _bc.merge_succeeded.is_connected(_on_merge_succeeded):
			_bc.merge_succeeded.disconnect(_on_merge_succeeded)
		if _bc.merge_rejected.is_connected(_on_merge_rejected):
			_bc.merge_rejected.disconnect(_on_merge_rejected)
		if _bc.category_popped.is_connected(_on_category_popped):
			_bc.category_popped.disconnect(_on_category_popped)
		if _bc.rescue_countdown_stepped.is_connected(_on_rescue_stepped):
			_bc.rescue_countdown_stepped.disconnect(_on_rescue_stepped)
		if _bc.animal_rescued.is_connected(_on_animal_rescued):
			_bc.animal_rescued.disconnect(_on_animal_rescued)
		if _bc.hammer_targeting_changed.is_connected(_on_hammer_targeting_changed):
			_bc.hammer_targeting_changed.disconnect(_on_hammer_targeting_changed)
	if _gm != null and is_instance_valid(_gm):
		if _gm.is_connected("coins_changed", Callable(self, "_on_economy_updated")):
			_gm.disconnect("coins_changed", Callable(self, "_on_economy_updated"))
		if _gm.is_connected("boosters_changed", Callable(self, "_on_economy_updated")):
			_gm.disconnect("boosters_changed", Callable(self, "_on_economy_updated"))
	_bc = null
	_gm = null


func start_session(lvl_idx: int, restored_meta: Dictionary = {}) -> void:
	level_index = maxi(lvl_idx, 0)
	level_num = level_index + 1
	tier = DifficultyService.get_tier(level_num)
	var terr := MapCatalog.get_territory_for_level(level_num)
	territory_id = str(terr.get("id", ThemeCatalog.DEFAULT_THEME_ID))
	territory_name = str(terr.get("name", ""))
	realm = str(terr.get("kingdom", "ocean"))
	territory_mascot_id = str(terr.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))

	revive_buy_count = 0
	moves_from_revive = 0
	combo_multiplier = 1
	combo_bonus_coins = 0
	name_it_hits = 0
	special_bubble_kind = ""
	completed_categories.clear()
	fair_winds_pre_equipped.clear()
	is_paused = false
	is_ended = false
	hammer_targeting = false
	_last_moves = -1
	_active_name_it_title = ""
	_active_name_it_choices.clear()
	_companion_perk_meta = {"free_lantern_used": false}
	_applied_companion_start.clear()

	_ensure_juice_signals()
	combo_system.reset()
	special_system.set_realm(realm)
	special_system.reset()

	_refresh_next_friend_info()
	if not restored_meta.is_empty():
		restore_session_meta(restored_meta)
	else:
		var pre_list := FairWindsSystem.select_pre_equipped_boosters(fair_winds_streak, level_num * 31 + fair_winds_streak)
		for bk in pre_list:
			fair_winds_pre_equipped[bk] = true

	if _bc != null and not _bc.board.is_empty():
		sync_from_board(_bc.board)
	else:
		state_updated.emit(get_snapshot())


static func _mascot_display_name(mid: String) -> String:
	if mid == "mascot_ocean_octopus":
		return "Pip"
	var m := MascotCatalog.get_mascot(mid)
	return str(m.get("name", "Friend"))


func _refresh_next_friend_info() -> void:
	var roster: Array = []
	if _gm != null:
		var st_var: Variant = _gm.get("state")
		if st_var is Dictionary:
			var st := st_var as Dictionary
			if st.get("roster") is Array:
				roster = st["roster"] as Array
			var fw: Variant = st.get("fair_winds", {})
			if fw is Dictionary:
				fair_winds_streak = maxi(int((fw as Dictionary).get("streak", 0)), 0)

	next_friend_in_levels = 0
	next_friend_name = _mascot_display_name(territory_mascot_id)
	for terr in MapCatalog.get_chronological_territories():
		var sl := int(terr.get("start_level", 1))
		var mid := str(terr.get("mascot_id", ""))
		if sl > level_num and (mid == "" or not roster.has(mid)):
			next_friend_in_levels = sl - level_num
			next_friend_name = _mascot_display_name(mid)
			break


func sync_from_board(board: Dictionary) -> void:
	if board.is_empty():
		return
	var next_moves := maxi(int(board.get("moves", 0)), 0)
	initial_moves = maxi(int(board.get("initial_moves", next_moves)), 1)
	moves_used = maxi(int(board.get("moves_used", 0)), 0)
	moves_from_revive = maxi(moves_from_revive, int(board.get("moves_from_revive", 0)))
	var delta := 0 if _last_moves < 0 else (next_moves - _last_moves)
	moves = next_moves
	if _last_moves != next_moves:
		_last_moves = next_moves
		moves_changed.emit(moves, delta)

	groups_total = maxi(int(board.get("goal", 1)), 1)
	groups_completed = clampi(int(board.get("displayed_pops", board.get("cleared", 0))), 0, groups_total)
	var logical_cleared := clampi(int(board.get("cleared", 0)), 0, groups_total)
	groups_remaining = maxi(groups_total - logical_cleared, 0)

	_sync_rescue_from_board(board)
	state_updated.emit(get_snapshot())


func _sync_rescue_from_board(board: Dictionary) -> void:
	var rescue_dict: Variant = board.get("rescue", {})
	rescue_active = false
	if rescue_dict is Dictionary and bool((rescue_dict as Dictionary).get("enabled", false)):
		var targets: Variant = (rescue_dict as Dictionary).get("targets", [])
		if targets is Array and not (targets as Array).is_empty():
			rescue_active = true
			var chosen: Dictionary = (targets as Array)[0] as Dictionary
			for raw_t in (targets as Array):
				var td: Dictionary = raw_t as Dictionary
				var t_rem := int(td.get("remaining", td.get("remaining_count", 0)))
				if not bool(td.get("rescued", false)) and t_rem > 0:
					chosen = td
					break
			var mid := str(chosen.get("mascot_id", ""))
			if mid == "":
				var theme_dict := ThemeCatalog.get_theme(str(_gm.call("get_selected_theme")) if _gm != null else territory_id)
				mid = MascotCatalog.get_rescue_mascot_id_for_theme(theme_dict)
			rescue_mascot_id = mid
			var raw_mname := str(chosen.get("mascot_name", ""))
			rescue_mascot_name = raw_mname if raw_mname != "" else _mascot_display_name(mid)
			rescue_required = maxi(int(chosen.get("required", chosen.get("required_count", 1))), 1)
			rescue_remaining = maxi(int(chosen.get("remaining", chosen.get("remaining_count", 0))), 0)
			if bool(chosen.get("rescued", false)):
				rescue_remaining = 0
			return

	rescue_mascot_id = territory_mascot_id
	rescue_mascot_name = _mascot_display_name(territory_mascot_id)
	rescue_required = 0
	rescue_remaining = 0


func get_snapshot() -> Dictionary:
	var boosters := {"link": 0, "lightbulb": 0, "compass": 0, "hammer": 0}
	var unlocked := {"link": false, "lightbulb": false, "compass": false, "hammer": false}
	var coins := 0
	var hearts := 5
	if _gm != null:
		coins = int(_gm.call("get_coins"))
		hearts = int(_gm.call("get_hearts"))
		for k in ["link", "lightbulb", "compass", "hammer"]:
			boosters[k] = int(_gm.call("get_booster_charges", k))
			unlocked[k] = bool(_gm.call("is_booster_unlocked", k))
	return {
		"level_index": level_index,
		"level_num": level_num,
		"tier": tier,
		"tier_marker": DifficultyService.get_tier_marker(tier),
		"realm": realm,
		"territory_id": territory_id,
		"territory_name": territory_name,
		"territory_mascot_id": territory_mascot_id,
		"moves": moves,
		"initial_moves": initial_moves,
		"moves_used": moves_used,
		"moves_from_revive": moves_from_revive,
		"revive_buy_count": revive_buy_count,
		"groups_completed": groups_completed,
		"groups_total": groups_total,
		"groups_remaining": groups_remaining,
		"rescue_active": rescue_active,
		"rescue_mascot_id": rescue_mascot_id,
		"rescue_mascot_name": rescue_mascot_name,
		"rescue_remaining": rescue_remaining,
		"rescue_required": rescue_required,
		"next_friend_in_levels": next_friend_in_levels,
		"next_friend_name": next_friend_name,
		"combo_multiplier": combo_multiplier,
		"combo_bonus_coins": combo_bonus_coins,
		"combo_best_multiplier": combo_system.best_multiplier,
		"special_bubble_kind": special_bubble_kind,
		"special_bubble_meta": SpecialBubbleSystem.get_special_meta(special_bubble_kind),
		"fair_winds_streak": fair_winds_streak,
		"fair_winds_pre_equipped": fair_winds_pre_equipped.duplicate(),
		"companion": _active_companion_dict(),
		"free_lantern_available": has_free_companion_lantern(),
		"name_it_offer": {
			"token": _active_name_it_token,
			"title": _active_name_it_title,
			"choices": _active_name_it_choices.duplicate(),
		},
		"is_paused": is_paused,
		"is_ended": is_ended,
		"hammer_targeting": hammer_targeting,
		"coins": coins,
		"hearts": hearts,
		"boosters": boosters,
		"unlocked_boosters": unlocked,
	}


func get_continue_price() -> int:
	return EconomyService.continue_price(revive_buy_count)


func can_buy_continue() -> bool:
	return get_continue_price() > 0


func build_out_of_moves_info(today_override: String = "") -> Dictionary:
	var rem := maxi(groups_remaining, 1)
	if _bc != null and not _bc.board.is_empty():
		rem = maxi(int(_bc.board.get("goal", 1)) - int(_bc.board.get("cleared", 0)), 1)
	var price := get_continue_price()
	var coins := int(_gm.call("get_coins")) if _gm != null else 0
	var sw_avail := is_second_wind_available(today_override)
	return {
		"level_num": level_num,
		"realm": realm,
		"groups_remaining": rem,
		"buy_count": revive_buy_count,
		"continue_price": price,
		"can_buy_continue": price > 0,
		"can_afford_continue": price > 0 and coins >= price,
		"coins": coins,
		"second_wind_available": sw_avail,
	}


func purchase_continue() -> Dictionary:
	var price := get_continue_price()
	if price <= 0 or _gm == null or _bc == null:
		return {"ok": false, "reason": "unavailable"}
	if not bool(_gm.call("spend_coins", price)):
		return {"ok": false, "reason": "insufficient_coins", "price": price}
	revive_buy_count += 1
	moves_from_revive += 5
	is_ended = false
	_bc.revive_with_moves(5)
	sync_from_board(_bc.board)
	return {"ok": true, "price": price, "moves_added": 5}


func _local_date_str(today_override: String = "") -> String:
	if today_override != "":
		return today_override
	return Time.get_date_string_from_system(false)


func is_second_wind_available(today_override: String = "") -> bool:
	if _gm == null:
		return true
	var st_var: Variant = _gm.get("state")
	if not (st_var is Dictionary):
		return true
	var saved_date := str((st_var as Dictionary).get("second_wind_date", ""))
	return saved_date != _local_date_str(today_override)


func use_second_wind(today_override: String = "") -> Dictionary:
	if not is_second_wind_available(today_override) or _bc == null:
		return {"ok": false, "reason": "already_used"}
	var today := _local_date_str(today_override)
	if _gm != null:
		var st_var: Variant = _gm.get("state")
		if st_var is Dictionary:
			(st_var as Dictionary)["second_wind_date"] = today
		_gm.call("flush_save")
	moves_from_revive += 5
	is_ended = false
	_bc.revive_with_moves(5)
	sync_from_board(_bc.board)
	return {"ok": true, "moves_added": 5, "date": today}


func _active_companion_dict() -> Dictionary:
	if _gm == null:
		return {}
	var st_var: Variant = _gm.get("state")
	if not (st_var is Dictionary):
		return {}
	return CompanionService.get_active_companion_meta(st_var as Dictionary)


func compute_win_summary(win_res: Dictionary, win_metrics: Dictionary) -> Dictionary:
	var stars := clampi(int(win_metrics.get("stars", win_res.get("stars", 3))), 1, 3)
	var leftover := maxi(int(win_metrics.get("moves_remaining", 0)), 0)
	var comp := _active_companion_dict()
	var breakdown := EconomyService.level_reward(stars, tier, leftover, combo_bonus_coins, name_it_hits, comp)
	var rescue_bonus := maxi(int(win_res.get("rescue_bonus_coins", 0)), 0)
	var econ_total := int(breakdown.get("total", 0))
	var grand_total := econ_total + rescue_bonus

	var mascot_id := rescue_mascot_id if rescue_active else territory_mascot_id
	var mascot_name: String = rescue_mascot_name if rescue_active else _mascot_display_name(territory_mascot_id)
	var fw_streak := 0
	if _gm != null:
		var st_var: Variant = _gm.get("state")
		if st_var is Dictionary:
			var fw: Variant = (st_var as Dictionary).get("fair_winds", {})
			if fw is Dictionary:
				fw_streak = maxi(int((fw as Dictionary).get("streak", 0)), 0)

	return {
		"level_index": level_index,
		"level_num": level_num,
		"realm": realm,
		"territory_id": territory_id,
		"territory_name": territory_name,
		"tier": tier,
		"stars": stars,
		"prev_best_stars": int(win_res.get("prev_best_stars", 0)),
		"best_stars": int(win_res.get("best_stars", stars)),
		"was_replay": bool(win_res.get("was_replay", false)),
		"leftover_moves": leftover,
		"rescue_active": rescue_active,
		"rescue_bonus_coins": rescue_bonus,
		"mascot_id": mascot_id,
		"mascot_name": mascot_name,
		"coin_breakdown": breakdown,
		"economy_total": econ_total,
		"total_coins": grand_total,
		"fair_winds_streak": fw_streak,
		"unlocked_booster": win_res.get("unlocked_booster", {}),
		"unlocked_theme": win_res.get("unlocked_theme", {}),
		"completed_categories": completed_categories.duplicate(),
	}


func trigger_out_of_moves() -> Dictionary:
	is_ended = true
	var info := build_out_of_moves_info()
	out_of_moves_triggered.emit(info)
	return info


func notify_level_won(summary: Dictionary) -> void:
	is_ended = true
	level_completed.emit(summary)


func notify_level_lost() -> void:
	is_ended = true
	level_lost.emit({"level_num": level_num, "realm": realm})


func pause() -> void:
	if is_paused:
		return
	is_paused = true
	if _bc != null:
		_bc.lock_input(true)
	if _gm != null and _bc != null and not _bc.board.is_empty():
		if str(_bc.board.get("status", "")) == "playing":
			var snap := _bc.export_board_snapshot()
			snap["ark_session_meta"] = export_session_meta()
			_gm.call("save_in_progress_board", snap)
	paused_changed.emit(true)
	state_updated.emit(get_snapshot())


func resume() -> void:
	if not is_paused:
		return
	is_paused = false
	if _bc != null and not is_ended:
		_bc.lock_input(false)
	paused_changed.emit(false)
	state_updated.emit(get_snapshot())


func export_session_meta() -> Dictionary:
	return {
		"revive_buy_count": revive_buy_count,
		"moves_from_revive": moves_from_revive,
		"combo_bonus_coins": combo_bonus_coins,
		"combo_state": combo_system.export_state(),
		"name_it_hits": name_it_hits,
		"completed_categories": completed_categories.duplicate(),
		"fair_winds_pre_equipped": fair_winds_pre_equipped.duplicate(),
		"companion_perk_meta": _companion_perk_meta.duplicate(),
	}


func restore_session_meta(meta: Dictionary) -> void:
	if meta.is_empty():
		return
	revive_buy_count = maxi(int(meta.get("revive_buy_count", 0)), 0)
	moves_from_revive = maxi(int(meta.get("moves_from_revive", 0)), 0)
	combo_bonus_coins = maxi(int(meta.get("combo_bonus_coins", 0)), 0)
	if meta.get("combo_state") is Dictionary:
		combo_system.restore_state(meta["combo_state"] as Dictionary)
		combo_bonus_coins = combo_system.bonus_coins
	name_it_hits = maxi(int(meta.get("name_it_hits", 0)), 0)
	if meta.get("completed_categories") is Array:
		completed_categories.clear()
		for c in (meta["completed_categories"] as Array):
			completed_categories.append(str(c))
	if meta.get("fair_winds_pre_equipped") is Dictionary:
		fair_winds_pre_equipped = (meta["fair_winds_pre_equipped"] as Dictionary).duplicate()
	if meta.get("companion_perk_meta") is Dictionary:
		_companion_perk_meta = (meta["companion_perk_meta"] as Dictionary).duplicate()


func _ensure_juice_signals() -> void:
	if _juice_wired:
		return
	_juice_wired = true
	combo_system.combo_changed.connect(_on_combo_changed)
	special_system.special_spawned.connect(_on_special_spawned)
	special_system.special_consumed.connect(_on_special_consumed)


func _on_combo_changed(mult: int, added: int, total_c: int) -> void:
	combo_multiplier = mult
	combo_bonus_coins = total_c
	combo_updated.emit(mult, added, total_c)
	state_updated.emit(get_snapshot())


func _on_special_spawned(kind: String) -> void:
	special_bubble_kind = kind
	special_bubble_spawned.emit(kind)
	state_updated.emit(get_snapshot())


func _on_special_consumed(_kind: String) -> void:
	special_bubble_kind = ""
	state_updated.emit(get_snapshot())


func tick_combo() -> void:
	if is_paused or is_ended:
		return
	combo_system.tick()


func has_fair_winds_booster(kind: String) -> bool:
	return bool(fair_winds_pre_equipped.get(kind, false))


func consume_fair_winds_booster(kind: String) -> bool:
	if not has_fair_winds_booster(kind):
		return false
	fair_winds_pre_equipped.erase(kind)
	state_updated.emit(get_snapshot())
	return true


func apply_companion_start_perks() -> Dictionary:
	if _gm == null or _bc == null or _bc.board.is_empty():
		return {}
	var st_var: Variant = _gm.get("state")
	if not (st_var is Dictionary):
		return {}
	var res := CompanionService.apply_start_perks(st_var as Dictionary, _bc.board)
	_applied_companion_start = res
	if bool(res.get("applied", false)):
		var touched: Array[int] = []
		if int(res.get("revealed_id", -1)) >= 0:
			touched.append(int(res["revealed_id"]))
		if int(res.get("cracked_id", -1)) >= 0:
			touched.append(int(res["cracked_id"]))
		_bc.sync_external_board_mutation(_bc.board, touched)
		sync_from_board(_bc.board)
	return res


func has_free_companion_lantern() -> bool:
	if _gm == null:
		return false
	var st_var: Variant = _gm.get("state")
	if not (st_var is Dictionary):
		return false
	return CompanionService.can_use_free_lantern(st_var as Dictionary, _companion_perk_meta)


func consume_free_companion_lantern() -> bool:
	if _gm == null:
		return false
	var st_var: Variant = _gm.get("state")
	if not (st_var is Dictionary):
		return false
	var ok := CompanionService.consume_free_lantern(st_var as Dictionary, _companion_perk_meta)
	if ok:
		state_updated.emit(get_snapshot())
	return ok


func use_special_bubble() -> Dictionary:
	if is_paused or is_ended or special_bubble_kind == "" or _bc == null:
		return {"applied": false, "reason": "unavailable"}
	var kind := special_bubble_kind
	var preview := SpecialBubbleSystem.apply_to_board(_bc.board, kind)
	if not bool(preview.get("applied", false)):
		return preview

	var eff := str(preview.get("effect", kind))
	if eff == "pearl_pulse":
		var ok := await _bc.execute_booster_compass()
		if not ok:
			return {"applied": false, "reason": "compass_failed"}
	else:
		var touched: Array[int] = []
		for cid in preview.get("changed_ids", []):
			touched.append(int(cid))
		_bc.sync_external_board_mutation(preview["board"] as Dictionary, touched)

	special_system.consume_held()
	special_bubble_kind = ""
	special_bubble_used.emit(kind, preview)
	sync_from_board(_bc.board)
	return preview


func _on_board_changed(board: Dictionary) -> void:
	sync_from_board(board)


func _on_merge_succeeded(_keep_id: int, _drop_id: int) -> void:
	var res := combo_system.on_merge_succeeded()
	combo_multiplier = int(res.get("multiplier", 1))
	combo_bonus_coins = int(res.get("total_bonus_coins", combo_bonus_coins))
	if combo_multiplier >= 2 and DisplayServer.get_name() != "headless":
		var st_loop := Engine.get_main_loop() as SceneTree
		var afx: Node = st_loop.root.get_node_or_null("AudioFx") if st_loop != null else null
		if afx != null:
			afx.call("play_combo_step", combo_multiplier)
		var hap: Node = st_loop.root.get_node_or_null("HapticsService") if st_loop != null else null
		if hap != null:
			hap.call("success" if combo_multiplier >= 4 else "light")
	merge_feedback.emit(true, "merged")


func _on_merge_rejected(reason: String) -> void:
	combo_system.on_merge_rejected()
	special_system.on_merge_rejected()
	merge_feedback.emit(false, reason)


func on_external_category_completed(title: String) -> void:
	var clean_t := title.strip_edges()
	if clean_t == "":
		return
	if not NameItSystem.is_eligible(level_num, _gm):
		return
	var choices := NameItSystem.build_choices(clean_t, realm, level_num * 97 + completed_categories.size() + 1)
	_active_name_it_title = clean_t
	_active_name_it_choices = choices
	_active_name_it_token += 1
	name_it_offered.emit(clean_t, choices)
	state_updated.emit(get_snapshot())


func submit_name_it_choice(chosen_title: String) -> bool:
	if _active_name_it_title == "":
		return false
	var correct := (chosen_title.strip_edges() == _active_name_it_title)
	_active_name_it_title = ""
	_active_name_it_choices.clear()
	_companion_perk_meta = {"free_lantern_used": false}
	_applied_companion_start.clear()
	if correct:
		name_it_hits += 1
		if DisplayServer.get_name() != "headless":
			var st_loop := Engine.get_main_loop() as SceneTree
			var afx: Node = st_loop.root.get_node_or_null("AudioFx") if st_loop != null else null
			if afx != null:
				afx.call("play_sfx", "coin")
			var hap: Node = st_loop.root.get_node_or_null("HapticsService") if st_loop != null else null
			if hap != null:
				hap.call("success")
		name_it_resolved.emit(true, EconomyService.get_config().name_it_bonus_per_hit)
		state_updated.emit(get_snapshot())
		return true
	name_it_resolved.emit(false, 0)
	state_updated.emit(get_snapshot())
	return false


func _on_category_popped(title: String, _world_pos: Vector2) -> void:
	if title != "" and not completed_categories.has(title):
		completed_categories.append(title)
	if _bc != null and not _bc.board.is_empty():
		sync_from_board(_bc.board)
	special_system.on_category_completed()
	on_external_category_completed(title)
	group_completed.emit(groups_completed, groups_total, title)


func _on_rescue_stepped(_target_id: String, mascot_name: String, remaining: int, required: int) -> void:
	rescue_remaining = maxi(remaining, 0)
	rescue_required = maxi(required, 1)
	if mascot_name != "":
		rescue_mascot_name = mascot_name
	var info := {"mascot_name": rescue_mascot_name, "remaining": rescue_remaining, "required": rescue_required}
	rescue_updated.emit(info)
	state_updated.emit(get_snapshot())


func _on_animal_rescued(_target_id: String, mascot_id: String, mascot_name: String) -> void:
	rescue_remaining = 0
	if mascot_id != "":
		rescue_mascot_id = mascot_id
	if mascot_name != "":
		rescue_mascot_name = mascot_name
	var info := {"mascot_id": rescue_mascot_id, "mascot_name": rescue_mascot_name, "remaining": 0, "required": rescue_required}
	rescue_updated.emit(info)
	state_updated.emit(get_snapshot())


func _on_hammer_targeting_changed(active: bool) -> void:
	hammer_targeting = active
	state_updated.emit(get_snapshot())


func _on_economy_updated(_arg: Variant = null) -> void:
	state_updated.emit(get_snapshot())
