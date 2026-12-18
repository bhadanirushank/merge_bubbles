extends Control

## Persistent Word Ark navigation shell (spec §4):
## ArkRealmBackdrop + ArkSafeAreaContainer + top ResourceBar + 4-tab slide host + bottom ArkTabBar.

const SETTINGS_SHEET_SCENE := "res://ark/ui/screens/settings/settings_sheet.tscn"
const HEARTS_SHEET_SCENE := "res://ark/ui/screens/shell/hearts_sheet.tscn"
const RETURNING_SHEET_SCENE := "res://ark/ui/screens/onboarding/returning_sheet.tscn"
const NotifCls := preload("res://ark/services/notification_service.gd")
const ARK_TAB_SCENE := "res://ark/ui/screens/ark/ark_tab.tscn"
const VOYAGE_TAB_SCENE := "res://ark/ui/screens/voyage/voyage_tab.tscn"
const DAILY_TAB_SCENE := "res://ark/ui/screens/daily/daily_tab.tscn"
const JOURNAL_TAB_SCENE := "res://ark/ui/screens/journal/journal_tab.tscn"
const TAB_SLIDE_SEC := 0.26

var _backdrop: ArkRealmBackdrop
var _safe_area: ArkSafeAreaContainer
var _root_vbox: VBoxContainer
var _resource_bar: HBoxContainer
var _hearts_btn: ArkButton
var _coins_counter: ArkResourceCounter
var _settings_btn: ArkButton
var _content_host: Control
var _tab_bar_center: CenterContainer
var _tab_bar: ArkTabBar

var _tabs: Array[Control] = []
var _active_tab: int = 0
var _outgoing_tab: int = -1
var _slide_tween: Tween = null
var _realm: String = "ocean"
var _scroll_positions: Dictionary = {0: 0, 1: 0, 2: 0, 3: 0}
var _signals_wired: bool = false


func _ready() -> void:
	OnboardingService.register_translations()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_wire_services()
	_refresh_shell()


func _exit_tree() -> void:
	_cancel_tab_tween()
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		if gm.is_connected("coins_changed", Callable(self, "_on_coins_changed")):
			gm.disconnect("coins_changed", Callable(self, "_on_coins_changed"))
		if gm.is_connected("theme_changed", Callable(self, "_on_theme_changed")):
			gm.disconnect("theme_changed", Callable(self, "_on_theme_changed"))
	var hs := get_node_or_null("/root/HeartsService")
	if hs != null and hs.is_connected("hearts_updated", Callable(self, "_on_hearts_updated")):
		hs.disconnect("hearts_updated", Callable(self, "_on_hearts_updated"))


func _build_ui() -> void:
	if _safe_area != null:
		return
	_backdrop = ArkRealmBackdrop.new()
	_backdrop.name = "ShellBackdrop"
	add_child(_backdrop)

	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.name = "ShellSafeArea"
	_safe_area.extra_padding = ArkTokens.SPACE_SM
	add_child(_safe_area)

	_root_vbox = VBoxContainer.new()
	_root_vbox.name = "ShellVBox"
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_safe_area.add_child(_root_vbox)

	# Top ResourceBar
	_resource_bar = HBoxContainer.new()
	_resource_bar.name = "ResourceBar"
	_resource_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resource_bar.custom_minimum_size = Vector2(0, 48)
	_resource_bar.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_root_vbox.add_child(_resource_bar)

	_hearts_btn = ArkButton.new()
	_hearts_btn.name = "HeartsBarButton"
	_hearts_btn.variant = "ghost"
	_hearts_btn.base_font_size = 14
	_hearts_btn.custom_minimum_size = Vector2(106, 44)
	_hearts_btn.pressed.connect(_on_hearts_pressed)
	_resource_bar.add_child(_hearts_btn)

	_coins_counter = ArkResourceCounter.new()
	_coins_counter.name = "CoinsCounter"
	_coins_counter.custom_minimum_size = Vector2(106, 44)
	_resource_bar.add_child(_coins_counter)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resource_bar.add_child(spacer)

	_settings_btn = ArkButton.new()
	_settings_btn.name = "SettingsButton"
	_settings_btn.variant = "icon"
	_settings_btn.text = "⚙"
	_settings_btn.custom_minimum_size = Vector2(46, 46)
	_settings_btn.pressed.connect(open_settings)
	_resource_bar.add_child(_settings_btn)

	# Content host (strictly 1 tab visible when settled)
	_content_host = Control.new()
	_content_host.name = "ContentHost"
	_content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_host.clip_contents = true
	_root_vbox.add_child(_content_host)

	var tab_scenes: Array[String] = [ARK_TAB_SCENE, VOYAGE_TAB_SCENE, DAILY_TAB_SCENE, JOURNAL_TAB_SCENE]
	for i in tab_scenes.size():
		var sp: String = tab_scenes[i]
		var packed := load(sp) as PackedScene
		var tab := packed.instantiate() as Control
		tab.visible = (i == 0)
		tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_content_host.add_child(tab)
		_tabs.append(tab)
		if tab.has_signal("switch_tab_requested"):
			tab.connect("switch_tab_requested", Callable(self, "_on_tab_switch_requested"))
		if tab.has_signal("launch_special_requested"):
			tab.connect("launch_special_requested", Callable(self, "_launch_special_level"))
		elif tab.has_signal("launch_level_requested"):
			tab.connect("launch_level_requested", Callable(self, "_launch_level"))

	# Bottom TabBar (max 560pt centered on iPad)
	_tab_bar_center = CenterContainer.new()
	_tab_bar_center.name = "TabBarCenter"
	_tab_bar_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(_tab_bar_center)

	_tab_bar = ArkTabBar.new()
	_tab_bar.name = "ArkTabBar"
	_tab_bar.custom_minimum_size = Vector2(320, 58)
	_tab_bar.tab_selected.connect(func(idx: int) -> void: select_tab(idx, true))
	_tab_bar_center.add_child(_tab_bar)

	resized.connect(_update_tab_bar_width)
	call_deferred("_update_tab_bar_width")


func _update_tab_bar_width() -> void:
	if _tab_bar == null or _safe_area == null:
		return
	var ins := _safe_area.get_resolved_insets()
	var total_w := size.x if size.x > 1.0 else get_viewport_rect().size.x
	if total_w <= 1.0:
		total_w = 390.0
	var avail_w := maxf(total_w - float(ins["left"] + ins["right"] + ArkTokens.SPACE_SM * 2), 280.0)
	_tab_bar.custom_minimum_size.x = minf(avail_w, 560.0)


func _wire_services() -> void:
	if _signals_wired:
		return
	_signals_wired = true
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.connect("coins_changed", Callable(self, "_on_coins_changed"))
		gm.connect("theme_changed", Callable(self, "_on_theme_changed"))
	var hs := get_node_or_null("/root/HeartsService")
	if hs != null and hs.has_signal("hearts_updated"):
		hs.connect("hearts_updated", Callable(self, "_on_hearts_updated"))


func on_enter(params: Dictionary) -> void:
	OnboardingService.register_translations()
	var target_tab := clampi(int(params.get("tab", 0)), 0, 3)
	select_tab(target_tab, false)
	_refresh_shell()
	if _tabs.size() > 0 and _tabs[0].has_method("set_onboarding_coach"):
		_tabs[0].call("set_onboarding_coach", bool(params.get("onboarding_just_completed", false)))
	if params.has("auto_launch_level"):
		call_deferred("_launch_level", int(params["auto_launch_level"]))
	elif not bool(params.get("onboarding_just_completed", false)):
		call_deferred("_maybe_open_returning_sheet")


func on_exit() -> void:
	_cancel_tab_tween()
	if _active_tab >= 0 and _active_tab < _tabs.size():
		var cur := _tabs[_active_tab]
		if cur.has_method("on_exit"):
			cur.call("on_exit")


func on_resume() -> void:
	_refresh_shell()
	if _active_tab >= 0 and _active_tab < _tabs.size():
		var cur := _tabs[_active_tab]
		if cur.has_method("on_resume"):
			cur.call("on_resume")


func set_debug_safe_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	_build_ui()
	_safe_area.set_debug_insets(top_px, bottom_px, left_px, right_px)
	_update_tab_bar_width()


func set_viewport_size_override(vp_size: Vector2) -> void:
	_build_ui()
	_safe_area.set_viewport_size_override(vp_size)
	_update_tab_bar_width()


func get_resource_bar() -> Control:
	return _resource_bar


func get_tab_bar() -> ArkTabBar:
	return _tab_bar


func get_active_tab_index() -> int:
	return _active_tab


func get_visible_tab_count() -> int:
	var count := 0
	for t in _tabs:
		if is_instance_valid(t) and t.visible:
			count += 1
	return count


func _cancel_tab_tween() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_tween = null
	if _outgoing_tab >= 0 and _outgoing_tab < _tabs.size() and _outgoing_tab != _active_tab:
		_tabs[_outgoing_tab].visible = false
		_tabs[_outgoing_tab].position.x = 0.0
	_outgoing_tab = -1
	for i in _tabs.size():
		if i != _active_tab:
			_tabs[i].visible = false
			_tabs[i].position.x = 0.0
		else:
			_tabs[i].visible = true
			_tabs[i].position.x = 0.0


func select_tab(index: int, animate: bool = true) -> void:
	_build_ui()
	var next := clampi(index, 0, _tabs.size() - 1)
	if next == _active_tab:
		_cancel_tab_tween()
		_settings_btn.visible = (_active_tab == 0)
		_tab_bar.select_tab(_active_tab, false)
		return

	_save_scroll_position(_active_tab)
	_cancel_tab_tween()

	var prev := _active_tab
	var prev_node := _tabs[prev]
	var next_node := _tabs[next]

	if prev_node.has_method("on_exit"):
		prev_node.call("on_exit")

	_active_tab = next
	_settings_btn.visible = (_active_tab == 0)
	_tab_bar.select_tab(_active_tab, false)

	var mk := get_node_or_null("/root/MotionKit")
	if DisplayServer.get_name() == "headless" and mk != null:
		for tb_btn in _tab_bar._buttons:
			mk.call("kill_node_tweens", tb_btn)
	var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
	var host_w := _content_host.size.x
	if not animate or rm or host_w <= 10.0 or DisplayServer.get_name() == "headless":
		prev_node.visible = false
		prev_node.position.x = 0.0
		next_node.visible = true
		next_node.position.x = 0.0
		if next_node.has_method("on_enter"):
			next_node.call("on_enter", {})
		_restore_scroll_position(next)
		if _backdrop != null:
			_backdrop.set_parallax(Vector2(float(_active_tab) * -14.0, 0.0))
		return

	var dir := 1.0 if next > prev else -1.0
	_outgoing_tab = prev
	prev_node.visible = true
	next_node.visible = true
	next_node.position.x = dir * host_w
	if next_node.has_method("on_enter"):
		next_node.call("on_enter", {})
	_restore_scroll_position(next)

	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.tween_property(prev_node, "position:x", -dir * host_w, TAB_SLIDE_SEC).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(next_node, "position:x", 0.0, TAB_SLIDE_SEC).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	if _backdrop != null:
		_backdrop.set_parallax(Vector2(float(_active_tab) * -14.0, 0.0))
	_slide_tween.finished.connect(func() -> void:
		if not is_instance_valid(self):
			return
		prev_node.visible = false
		prev_node.position.x = 0.0
		next_node.position.x = 0.0
		_outgoing_tab = -1
		_slide_tween = null
	)


func _save_scroll_position(tab_idx: int) -> void:
	if tab_idx < 0 or tab_idx >= _tabs.size():
		return
	var tab := _tabs[tab_idx]
	if tab.has_method("get_scroll_container"):
		var sc: Variant = tab.call("get_scroll_container")
		if sc is ScrollContainer:
			_scroll_positions[tab_idx] = (sc as ScrollContainer).scroll_vertical


func _restore_scroll_position(tab_idx: int) -> void:
	if tab_idx < 0 or tab_idx >= _tabs.size():
		return
	var tab := _tabs[tab_idx]
	if tab.has_method("get_scroll_container"):
		var sc: Variant = tab.call("get_scroll_container")
		if sc is ScrollContainer:
			(sc as ScrollContainer).scroll_vertical = int(_scroll_positions.get(tab_idx, 0))


func _on_tab_switch_requested(tab_index: int) -> void:
	select_tab(tab_index, true)


func _on_coins_changed(coins: int) -> void:
	if _coins_counter != null:
		_coins_counter.set_value(coins, true)


func _on_hearts_updated(_h: int, _m: int, _s: int) -> void:
	_update_hearts_button()


func _on_theme_changed(_tid: String) -> void:
	_refresh_shell()


func _refresh_shell() -> void:
	if _resource_bar == null:
		return
	var gm := get_node_or_null("/root/GameManager")
	_realm = str(gm.call("get_selected_kingdom")) if gm != null else "ocean"
	var coins := int(gm.call("get_coins")) if gm != null else 1500
	if _backdrop != null:
		_backdrop.set_realm(_realm)
	if _tab_bar != null:
		_tab_bar.set_realm(_realm)
	if _settings_btn != null:
		_settings_btn.set_realm(_realm)
		_settings_btn.visible = (_active_tab == 0)
	if _hearts_btn != null:
		_hearts_btn.set_realm(_realm)
	if _coins_counter != null:
		_coins_counter.realm = _realm
		_coins_counter._apply_style()
		_coins_counter.set_value(coins, false)
	_update_hearts_button()
	for tab in _tabs:
		if tab.has_method("refresh"):
			tab.call("refresh")


func _update_hearts_button() -> void:
	if _hearts_btn == null:
		return
	var hs := get_node_or_null("/root/HeartsService")
	var cur := int(hs.call("get_hearts")) if hs != null else 5
	var max_h := int(hs.call("get_max_hearts")) if hs != null else 5
	var t_str := str(hs.call("format_timer")) if hs != null else tr("Full")
	_hearts_btn.text = "♥ %d/%d · %s" % [cur, max_h, t_str]


func open_settings() -> void:
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("open_sheet", SETTINGS_SHEET_SCENE, {"realm": _realm})


func _on_hearts_pressed() -> void:
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("open_sheet", HEARTS_SHEET_SCENE, {"realm": _realm})


func _maybe_open_returning_sheet() -> void:
	if not is_inside_tree():
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return
	var st_var: Variant = gm.get("state")
	if not (st_var is Dictionary):
		return
	if OnboardingService.should_show_returning_sheet(st_var as Dictionary):
		var router := get_node_or_null("/root/SceneRouter")
		if router != null and int(router.call("get_sheet_count")) == 0:
			router.call("open_sheet", RETURNING_SHEET_SCENE, {"realm": _realm})
		return
	if NotifCls.should_show_pre_prompt(st_var as Dictionary):
		NotifCls.mark_pre_prompt_shown(st_var as Dictionary)
		gm.call("flush_save")
		var dlg := ArkDialog.new()
		dlg.realm = _realm
		add_child(dlg)
		dlg.open_dialog(
			tr("Notifications"),
			"%s\n\n%s" % [tr("Get a gentle reminder when today's Daily Rescue or full hearts are ready."), NotifCls.get_platform_status_text()],
			tr("Daily Reminder"),
			tr("Close")
		)
		dlg.confirmed.connect(func() -> void:
			var np: Dictionary = (st_var as Dictionary).get("notification_prefs", {})
			np["enabled"] = true
			(st_var as Dictionary)["notification_prefs"] = np
			NotifCls.request_permission_if_native()
			gm.call("flush_save")
			dlg.queue_free()
		)
		dlg.cancelled.connect(func() -> void: dlg.queue_free())


func _launch_level(level_index: int) -> void:
	_launch_special_level(level_index, {})


func _launch_special_level(level_index: int, extra_params: Dictionary) -> void:
	var hs := get_node_or_null("/root/HeartsService")
	var play_mode := str(extra_params.get("play_mode", "campaign"))
	var is_daily := (play_mode == "daily") or (_active_tab == 2 and play_mode == "campaign")
	if not is_daily and hs != null and int(hs.call("get_hearts")) <= 0:
		_on_hearts_pressed()
		return
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("launch_gameplay_level", level_index, _active_tab, extra_params)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var router := get_node_or_null("/root/SceneRouter")
		if router != null and int(router.call("get_sheet_count")) > 0:
			router.call("close_sheet")
		elif _active_tab != 0:
			select_tab(0, true)
