extends ArkBottomSheet

## Safe-area Hearts sheet showing current hearts, refill timer, and coin refill
## via HeartsService without modifying locked HeartRules.

var _status_lbl: Label
var _timer_lbl: Label
var _refill_btn: ArkButton
var _practice_btn: ArkButton
var _toast: ArkToast


func _ready() -> void:
	super._ready()
	set_title(tr("Hearts"))
	_build_hearts_content()
	var hs := get_node_or_null("/root/HeartsService")
	if hs != null and hs.has_signal("hearts_updated"):
		hs.connect("hearts_updated", Callable(self, "_refresh_ui"))


func on_enter(params: Dictionary) -> void:
	if params.has("realm"):
		set_realm(str(params["realm"]))
	_refresh_ui()


func _build_hearts_content() -> void:
	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_status_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_timer_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_timer_lbl)

	_refill_btn = ArkButton.new()
	_refill_btn.name = "RefillHeartsButton"
	_refill_btn.variant = "primary"
	_refill_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refill_btn.pressed.connect(_on_refill_pressed)
	add_content(_refill_btn)

	_practice_btn = ArkButton.new()
	_practice_btn.name = "PracticeHeartButton"
	_practice_btn.variant = "secondary"
	_practice_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_practice_btn.text = tr("Practice Heart (+1)")
	_practice_btn.pressed.connect(_on_practice_heart_pressed)
	add_content(_practice_btn)

	_toast = ArkToast.new()
	_toast.visible = false
	add_child(_toast)
	_refresh_ui()


func _refresh_ui(_h: int = 0, _m: int = 0, _s: int = 0) -> void:
	if _status_lbl == null:
		return
	var hs := get_node_or_null("/root/HeartsService")
	var gm := get_node_or_null("/root/GameManager")
	var cur := int(hs.call("get_hearts")) if hs != null else 5
	var max_h := int(hs.call("get_max_hearts")) if hs != null else 5
	var timer_str := str(hs.call("format_timer")) if hs != null else tr("Full")
	var cost := int(hs.call("get_refill_cost")) if hs != null else EconomyService.get_heart_refill_price()
	var coins := int(gm.call("get_coins")) if gm != null else 0

	var acc := get_node_or_null("/root/AccessibilityService")
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	for lbl in [_status_lbl, _timer_lbl]:
		lbl.add_theme_font_override("font", body_f)
		lbl.add_theme_font_size_override("font_size", body_sz)
		lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	_status_lbl.text = "%s: %d / %d" % [tr("Hearts"), cur, max_h]
	if cur >= max_h:
		_timer_lbl.text = tr("Your hearts are full. Ready to sail!")
		_refill_btn.disabled = true
		_refill_btn.text = tr("Full")
		if _practice_btn != null:
			_practice_btn.visible = false
	else:
		_timer_lbl.text = "%s: %s" % [tr("Next heart in"), timer_str]
		_refill_btn.disabled = coins < cost
		_refill_btn.text = "%s · %d" % [tr("Refill All"), cost]
		if _practice_btn != null:
			_practice_btn.visible = true
			_practice_btn.disabled = false
			_practice_btn.text = tr("Practice Heart (+1)")


func _on_practice_heart_pressed() -> void:
	var hs := get_node_or_null("/root/HeartsService")
	if hs != null and not bool(hs.call("is_full")):
		hs.call("grant_free_heart")
		var afx := get_node_or_null("/root/AudioFx")
		if afx != null:
			afx.call("play_sfx", "coin")
		_refresh_ui()
		_toast.realm = realm
		_toast.show_toast(tr("+1 Practice Heart ready!"), 2.0)


func _on_refill_pressed() -> void:
	var hs := get_node_or_null("/root/HeartsService")
	if hs != null and bool(hs.call("refill_with_coins")):
		var afx := get_node_or_null("/root/AudioFx")
		if afx != null:
			afx.call("play_sfx", "coin")
		_refresh_ui()
		_toast.realm = realm
		_toast.show_toast(tr("Hearts refilled!"), 2.0)
	else:
		_toast.realm = realm
		_toast.show_toast(tr("Earn coins by winning levels or Treasure Tide."), 2.0)
