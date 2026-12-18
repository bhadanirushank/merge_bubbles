class_name VoyageRankService
extends RefCounted

## Phase 9 Voyage Rank ladder & star progress helper (spec §6.8).
## Reuses SaveService.VOYAGE_RANKS thresholds cleanly.


static func count_total_stars(state: Dictionary) -> int:
	var stars_dict: Variant = state.get("level_stars", {})
	var total := 0
	if stars_dict is Dictionary:
		for k in (stars_dict as Dictionary).keys():
			total += clampi(int((stars_dict as Dictionary)[k]), 1, 3)
	return total


static func get_rank_info(total_stars: int) -> Dictionary:
	var current := SaveService.compute_voyage_rank(total_stars)
	var current_threshold := 0
	var next_title := ""
	var next_stars := 0

	# SaveService.VOYAGE_RANKS is ordered highest -> lowest
	for i in range(SaveService.VOYAGE_RANKS.size()):
		var entry: Dictionary = SaveService.VOYAGE_RANKS[i]
		if total_stars >= int(entry["stars"]):
			current = str(entry["title"])
			current_threshold = int(entry["stars"])
			if i > 0:
				var prev: Dictionary = SaveService.VOYAGE_RANKS[i - 1]
				next_title = str(prev["title"])
				next_stars = int(prev["stars"])
			break

	var progress_01 := 1.0
	var stars_to_next := 0
	if next_stars > current_threshold:
		stars_to_next = maxi(next_stars - total_stars, 0)
		progress_01 = clampf(float(total_stars - current_threshold) / float(next_stars - current_threshold), 0.0, 1.0)

	return {
		"title": current,
		"total_stars": total_stars,
		"current_threshold": current_threshold,
		"next_title": next_title,
		"next_stars": next_stars,
		"stars_to_next": stars_to_next,
		"progress_01": progress_01,
		"is_max_rank": next_title == "",
	}


static func update_rank(state: Dictionary) -> Dictionary:
	var prev_rank := str(state.get("voyage_rank", "Deckhand"))
	var stars := count_total_stars(state)
	var new_rank := SaveService.compute_voyage_rank(stars)
	state["voyage_rank"] = new_rank
	return {
		"ranked_up": (new_rank != prev_rank and stars > 0),
		"prev_rank": prev_rank,
		"new_rank": new_rank,
		"total_stars": stars,
	}
