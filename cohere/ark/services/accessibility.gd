extends Node

## Central accessibility preferences & typography scaling service.
## Emits `changed` whenever Easy-Read font, text scale (100/115/130%),
## colorblind patterns, or Reduce Motion state changes.

signal changed

const DISPLAY_FONT_PATH := "res://assets/fonts/Fredoka.ttf"
const EASY_READ_REGULAR_PATH := "res://ark/fonts/AtkinsonHyperlegible-Regular.ttf"
const EASY_READ_BOLD_PATH := "res://ark/fonts/AtkinsonHyperlegible-Bold.ttf"
const ALLOWED_SCALES := [100, 115, 130]
const ALLOWED_REDUCE_MODES := ["system", "on", "off"]

var easy_read: bool = false
var text_scale: int = 100
var colorblind_patterns: bool = false
var reduce_motion_mode: String = "system"
var system_reduce_motion: bool = false
var name_it_bonus: bool = true

var _display_cache: Dictionary = {}
var _body_cache: Dictionary = {}
var _fallback_fonts: Array[Font] = []


func _ready() -> void:
	load_from_game_manager()
	sync_from_platform()


func sync_from_platform() -> void:
	if Engine.has_singleton("WordArkNative"):
		var nat := Engine.get_singleton("WordArkNative")
		if nat.has_method("isReduceMotionEnabled"):
			system_reduce_motion = bool(nat.call("isReduceMotionEnabled"))
		if nat.has_method("getPreferredContentSizeScale"):
			var pref_scale := float(nat.call("getPreferredContentSizeScale"))
			if pref_scale >= 1.25:
				text_scale = 130
			elif pref_scale >= 1.12:
				text_scale = 115


func load_from_game_manager() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return
	var st_var: Variant = gm.get("state")
	if st_var is Dictionary:
		var prefs_var: Variant = (st_var as Dictionary).get("accessibility_prefs", {})
		if prefs_var is Dictionary:
			var prefs := prefs_var as Dictionary
			easy_read = bool(prefs.get("easy_read", false))
			var sc := int(prefs.get("text_scale", 100))
			text_scale = sc if ALLOWED_SCALES.has(sc) else 100
			colorblind_patterns = bool(prefs.get("colorblind_patterns", false))
			var rm := str(prefs.get("reduce_motion", "system"))
			reduce_motion_mode = rm if ALLOWED_REDUCE_MODES.has(rm) else "system"
			name_it_bonus = bool(prefs.get("name_it_bonus", true))


func _persist_to_game_manager() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return
	var st_var: Variant = gm.get("state")
	if st_var is Dictionary:
		var st := st_var as Dictionary
		st["accessibility_prefs"] = {
			"easy_read": easy_read,
			"text_scale": text_scale,
			"colorblind_patterns": colorblind_patterns,
			"reduce_motion": reduce_motion_mode,
			"name_it_bonus": name_it_bonus,
		}
		if gm.has_method("flush_save"):
			gm.call("flush_save")
		elif gm.has_method("save"):
			gm.call("save")


func is_easy_read_available() -> bool:
	return ResourceLoader.exists(EASY_READ_REGULAR_PATH) and ResourceLoader.exists(EASY_READ_BOLD_PATH)


func is_reduce_motion() -> bool:
	if reduce_motion_mode == "on":
		return true
	if reduce_motion_mode == "off":
		return false
	return system_reduce_motion


func get_text_scale_factor() -> float:
	return float(text_scale) / 100.0


func scaled_font_size(base_px: int) -> int:
	return maxi(10, int(round(float(base_px) * get_text_scale_factor())))


func set_easy_read(enabled: bool) -> void:
	var next := enabled and is_easy_read_available()
	if easy_read == next:
		return
	easy_read = next
	_persist_to_game_manager()
	changed.emit()


func set_text_scale(pct: int) -> void:
	var next := pct if ALLOWED_SCALES.has(pct) else 100
	if text_scale == next:
		return
	text_scale = next
	_persist_to_game_manager()
	changed.emit()


func set_colorblind_patterns(enabled: bool) -> void:
	if colorblind_patterns == enabled:
		return
	colorblind_patterns = enabled
	_persist_to_game_manager()
	changed.emit()


func set_reduce_motion_mode(mode: String) -> void:
	var next := mode.to_lower()
	if not ALLOWED_REDUCE_MODES.has(next):
		next = "system"
	if reduce_motion_mode == next:
		return
	reduce_motion_mode = next
	_persist_to_game_manager()
	changed.emit()


func set_system_reduce_motion(enabled: bool) -> void:
	if system_reduce_motion == enabled:
		return
	system_reduce_motion = enabled
	if reduce_motion_mode == "system":
		changed.emit()


func set_name_it_bonus(enabled: bool) -> void:
	if name_it_bonus == enabled:
		return
	name_it_bonus = enabled
	_persist_to_game_manager()
	changed.emit()


func _get_unicode_fallbacks() -> Array[Font]:
	if not _fallback_fonts.is_empty():
		return _fallback_fonts
	var sf_lat := SystemFont.new()
	sf_lat.font_names = PackedStringArray(["Noto Sans", "Segoe UI", "Roboto", "Arial", "sans-serif"])
	sf_lat.font_weight = 700
	var sf_jp := SystemFont.new()
	sf_jp.font_names = PackedStringArray(["Noto Sans CJK JP", "Hiragino Sans", "Yu Gothic", "Meiryo", "sans-serif"])
	sf_jp.font_weight = 700
	var sf_kr := SystemFont.new()
	sf_kr.font_names = PackedStringArray(["Noto Sans CJK KR", "Apple SD Gothic Neo", "Malgun Gothic", "sans-serif"])
	sf_kr.font_weight = 700
	_fallback_fonts = [sf_lat, sf_jp, sf_kr]
	return _fallback_fonts


func get_display_font(weight: int = 700) -> Font:
	var w := clampi(weight, 300, 700)
	if _display_cache.has(w):
		return _display_cache[w]
	if not ResourceLoader.exists(DISPLAY_FONT_PATH):
		return ThemeDB.fallback_font
	var base := load(DISPLAY_FONT_PATH) as Font
	if base == null:
		return ThemeDB.fallback_font
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {2003265652: w, 2003072104: 100}
	if w >= 650:
		fv.variation_embolden = 0.08
	fv.fallbacks = _get_unicode_fallbacks()
	_display_cache[w] = fv
	return fv


func get_body_font(bold: bool = false) -> Font:
	if easy_read and is_easy_read_available():
		var key := "easy_bold" if bold else "easy_reg"
		if _body_cache.has(key):
			return _body_cache[key]
		var path := EASY_READ_BOLD_PATH if bold else EASY_READ_REGULAR_PATH
		var base := load(path) as Font
		if base != null:
			var fv := FontVariation.new()
			fv.base_font = base
			var fb: Array[Font] = [get_display_font(600 if bold else 500)]
			for u in _get_unicode_fallbacks():
				fb.append(u)
			fv.fallbacks = fb
			_body_cache[key] = fv
			return fv
	return get_display_font(700 if bold else 500)


func apply_font_to_control(ctrl: Control, base_size: int, is_display: bool = false, bold: bool = true) -> void:
	if ctrl == null:
		return
	var f: Font = get_display_font(700 if bold else 500) if is_display else get_body_font(bold)
	ctrl.add_theme_font_override("font", f)
	ctrl.add_theme_font_size_override("font_size", scaled_font_size(base_size))
