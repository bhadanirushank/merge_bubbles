class_name StarRating
extends RefCounted

## Fair, move-efficiency 3-star rating calculator (1..3 stars, no time penalty).
## Prevents extra-move boosters / Out-of-Moves revives from inflating ratings while
## rewarding optimal solves cleanly—even on zero-spare-move puzzles.


static func get_min_required_moves(level_spec: Dictionary) -> int:
	var sets_v: Variant = level_spec.get("sets", [])
	if not (sets_v is Array):
		return 1
	var req_total := 0
	for entry in (sets_v as Array):
		if entry is Dictionary:
			var rsz := maxi(int((entry as Dictionary).get("required_size", 4)), 2)
			req_total += (rsz - 1)
	return maxi(req_total, 1)


static func get_thresholds(min_required_moves: int, initial_moves: int) -> Dictionary:
	var min_req := maxi(min_required_moves, 1)
	var init_m := maxi(initial_moves, min_req)
	var spare := maxi(init_m - min_req, 0)
	var three_req := 0
	var two_req := 0
	if spare > 0:
		three_req = int(ceili(float(spare) * 0.60))
		two_req = int(ceili(float(spare) * 0.25))
	return {
		"min_required_moves": min_req,
		"initial_moves": init_m,
		"spare_allowance": spare,
		"three_star_min_remaining": three_req,
		"two_star_min_remaining": two_req,
	}


static func calculate_stars(min_required_moves: int, initial_moves: int, moves_used: int, moves_from_revive: int = 0) -> int:
	var min_req := maxi(min_required_moves, 1)
	var init_m := maxi(initial_moves, 1)
	var spare := maxi(init_m - min_req, 0)
	var eff_remaining := maxi(init_m - maxi(moves_used, 0), 0)

	# Optimal completion using zero spare moves always earns 3 stars when unrevived.
	if spare <= 0:
		if moves_used <= min_req and moves_from_revive <= 0:
			return 3
		return 1

	# If extra-move revive was required after exhausting original budget, cap at 1 star.
	if moves_from_revive > 0 and moves_used > init_m:
		return 1

	if eff_remaining * 100 >= spare * 60:
		return 3
	if eff_remaining * 100 >= spare * 25:
		return 2
	return 1


static func evaluate_board_win(board: Dictionary) -> Dictionary:
	var init_m := int(board.get("initial_moves", board.get("moves", 0)))
	var used := int(board.get("moves_used", 0))
	var revive_m := int(board.get("moves_from_revive", 0))
	var min_req := int(board.get("min_required_moves", 0))
	if min_req <= 0:
		var sets_v: Variant = board.get("sets", {})
		if sets_v is Dictionary:
			for sk in (sets_v as Dictionary).keys():
				var spec: Dictionary = (sets_v as Dictionary)[sk]
				min_req += maxi(int(spec.get("required_size", 4)) - 1, 1)
	min_req = maxi(min_req, 1)
	var stars := calculate_stars(min_req, init_m, used, revive_m)
	var eff_remaining := maxi(init_m - used, 0)
	return {
		"stars": stars,
		"headline": get_rating_headline(stars),
		"moves_remaining": int(board.get("moves", eff_remaining)),
		"effective_remaining": eff_remaining,
		"initial_moves": init_m,
		"moves_used": used,
		"moves_from_revive": revive_m,
		"min_required_moves": min_req,
		"spare_allowance": maxi(init_m - min_req, 0),
	}


static func get_rating_headline(stars: int) -> String:
	match clampi(stars, 1, 3):
		3:
			return "Perfect Victory!"
		2:
			return "Great Job!"
		_:
			return "Level Completed!"
