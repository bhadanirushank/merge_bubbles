class_name MergeRules
extends RefCounted

## Facade forwarding to MergeRuleEngine for backward compatibility and clean imports.

const STREAK_NEED := MergeRuleEngine.DEFAULT_STREAK_NEED
const STREAK_BONUS := MergeRuleEngine.DEFAULT_STREAK_BONUS


static func new_board(level: Dictionary) -> Dictionary:
	return MergeRuleEngine.new_board(level)


static func merge(board: Dictionary, keep_id: int, drop_id: int) -> Dictionary:
	return MergeRuleEngine.merge(board, keep_id, drop_id)


static func resolve_category_pop(board: Dictionary, bubble_id: int) -> Dictionary:
	return MergeRuleEngine.resolve_category_pop(board, bubble_id)


static func apply_booster_link(board: Dictionary) -> Dictionary:
	return MergeRuleEngine.apply_booster_link(board)


static func find_lightbulb_hint(board: Dictionary) -> Dictionary:
	return MergeRuleEngine.find_lightbulb_hint(board)


static func apply_booster_compass(board: Dictionary) -> Dictionary:
	return MergeRuleEngine.apply_booster_compass(board)
