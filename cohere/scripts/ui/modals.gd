class_name Modals
extends Control

## Centralized modal dialog stack and non-blocking toast manager.
## Manages focus isolation, backdrop dimming, entrance/exit animations, and safe dismissal.

signal modal_count_changed(count: int)

var _stack: Array[Dictionary] = [] # { "overlay": Control, "card": Control, "dismissible": bool, "on_cancel": Callable }
var _toast_layer: Control
var _toast_tween: Tween
var _spin_busy := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer = Control.new()
	_toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.z_index = 90
	add_child(_toast_layer)


func has_open_modal() -> bool:
	return not _stack.is_empty()


func close_top() -> void:
	if _stack.is_empty():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_ui", "popup_close")
	var entry: Dictionary = _stack.pop_back()
	var overlay: Control = entry["overlay"]
	var card: Control = entry["card"]
	UITheme.animate_modal_out(overlay, card, func() -> void:
		if is_instance_valid(overlay):
			overlay.queue_free()
	)
	modal_count_changed.emit(_stack.size())


func close_all() -> void:
	while not _stack.is_empty():
		var entry: Dictionary = _stack.pop_back()
		var overlay: Control = entry["overlay"]
		if is_instance_valid(overlay):
			overlay.queue_free()
	modal_count_changed.emit(0)


func _unhandled_input(event: InputEvent) -> void:
	if _stack.is_empty():
		return
	if event.is_action_pressed("ui_cancel"):
		var top: Dictionary = _stack.back()
		if bool(top.get("dismissible", true)):
			var cb: Callable = top.get("on_cancel", Callable())
			if cb.is_valid():
				cb.call()
			else:
				close_top()
			get_viewport().set_input_as_handled()


func show_toast(msg: String) -> void:
	for c in _toast_layer.get_children():
		c.queue_free()
	var wrap := CenterContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_top = -170
	wrap.offset_bottom = -110
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.add_child(wrap)

	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.08, 0.28, 0.94), UITheme.COL_MODAL_BORDER, 20, 2, 6))
	wrap.add_child(pill)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	pill.add_child(pad)

	pad.add_child(UITheme.make_label(msg, 14, Color.WHITE, 1))
	wrap.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(wrap, "modulate:a", 1.0, 0.14)
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(wrap, "modulate:a", 0.0, 0.25)
	_toast_tween.finished.connect(func() -> void:
		if is_instance_valid(wrap):
			wrap.queue_free()
	)


func _push_card(title: String, min_width: float = 340.0, dismissible: bool = true, on_cancel: Callable = Callable()) -> Dictionary:
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.10, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 40 + _stack.size() * 2
	add_child(overlay)
	_toast_layer.move_to_front()

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var vis_w: float = get_viewport_rect().size.x
	var card_w: float = minf(min_width, maxf(vis_w - 28.0, 280.0))

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(card_w, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_MODAL_VIOLET, UITheme.COL_MODAL_BORDER, 28, 3, 12))
	center.add_child(card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 20)
	pad.add_theme_constant_override("margin_right", 20)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 20)
	card.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	pad.add_child(vbox)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(header)

	var left_sp := Control.new()
	left_sp.custom_minimum_size = Vector2(36, 36)
	header.add_child(left_sp)

	var title_lbl := UITheme.make_label(title, 26, Color.WHITE, 4)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_lbl)

	var close_btn: Button = null
	if dismissible or on_cancel.is_valid():
		close_btn = UITheme.make_button("", "light_circle", Vector2(38, 38), 16, 19)
		close_btn.name = "ModalCloseButton"
		var cc := CenterContainer.new()
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		close_btn.add_child(cc)
		cc.add_child(UITheme.make_icon("res://assets/textures/icon_close.png", Vector2(18, 18)))
		close_btn.pressed.connect(func() -> void:
			if on_cancel.is_valid():
				on_cancel.call()
			else:
				close_top()
		)
		header.add_child(close_btn)
	else:
		var right_sp := Control.new()
		right_sp.custom_minimum_size = Vector2(36, 36)
		header.add_child(right_sp)

	_stack.append({"overlay": overlay, "card": card, "dismissible": dismissible, "on_cancel": on_cancel})
	modal_count_changed.emit(_stack.size())
	var am_open := get_node_or_null("/root/AudioManager")
	if am_open != null:
		am_open.call("play_ui", "popup_open")
	UITheme.animate_modal_in(overlay, card)
	return {"overlay": overlay, "card": card, "body": vbox, "close_btn": close_btn}


func _make_toggle_row(gm: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	var items := [
		{"key": "music", "icon": "res://assets/textures/icon_music.png", "label": "Music"},
		{"key": "sfx", "icon": "res://assets/textures/icon_sfx.png", "label": "SFX"},
		{"key": "haptics", "icon": "res://assets/textures/icon_haptics.png", "label": "Haptics"},
	]
	for item in items:
		var k: String = str(item["key"])
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)

		var btn := UITheme.make_button("", "light_circle", Vector2(68, 68), 14, 34)
		btn.name = "Toggle_%s" % k
		btn.set_meta(&"suppress_default_click", true)
		col.add_child(btn)
		var cc := CenterContainer.new()
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cc)
		var ic := UITheme.make_icon(str(item["icon"]), Vector2(36, 36))
		cc.add_child(ic)

		var status_lbl := UITheme.make_label("", 12, UITheme.COL_OFFWHITE, 1)
		col.add_child(status_lbl)

		var sync_fn := func() -> void:
			var on: bool = bool(gm.call("get_setting", k, true)) if gm != null else true
			btn.modulate = Color.WHITE if on else Color(0.55, 0.55, 0.72, 0.72)
			status_lbl.text = "%s: %s" % [str(item["label"]), "ON" if on else "OFF"]

		sync_fn.call()
		btn.pressed.connect(func() -> void:
			if gm == null:
				return
			var cur: bool = bool(gm.call("get_setting", k, true))
			var next_state := not cur
			gm.call("set_setting", k, next_state)
			var am_tog := get_node_or_null("/root/AudioManager")
			if am_tog != null:
				am_tog.call("play_ui", "toggle_on" if next_state else "toggle_off")
			sync_fn.call()
		)
	return row


func show_in_game_settings(on_themes: Callable, on_quit_request: Callable) -> void:
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Settings", 336.0, true)
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_TRAY_DEEP, UITheme.COL_PILL_BORDER, 20, 2))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_top", 14)
	tray_pad.add_theme_constant_override("margin_bottom", 14)
	tray.add_child(tray_pad)
	tray_pad.add_child(_make_toggle_row(gm))

	var themes_btn := UITheme.make_button("THEMES", "lavender", Vector2(220, 50), 18, 22)
	themes_btn.name = "SettingsThemesButton"
	themes_btn.pressed.connect(func() -> void:
		on_themes.call()
	)
	body.add_child(themes_btn)

	var quit_btn := UITheme.make_button("Quit Level", "coral", Vector2(220, 54), 20, 22)
	quit_btn.name = "QuitLevelButton"
	quit_btn.pressed.connect(func() -> void:
		on_quit_request.call()
	)
	body.add_child(quit_btn)
	themes_btn.grab_focus()


func show_menu_settings() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Settings", 352.0, true)
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_TRAY_DEEP, UITheme.COL_PILL_BORDER, 20, 2))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_top", 14)
	tray_pad.add_theme_constant_override("margin_bottom", 14)
	tray.add_child(tray_pad)
	tray_pad.add_child(_make_toggle_row(gm))

	var lang_list := ["English", "Español", "Français"]
	var cur_lang: String = str(gm.call("get_setting", "language", "English")) if gm != null else "English"
	var lang_btn := UITheme.make_button("Language: %s" % cur_lang, "lavender", Vector2(260, 46), 16, 20)
	lang_btn.pressed.connect(func() -> void:
		if gm == null:
			return
		var idx := lang_list.find(str(gm.call("get_setting", "language", "English")))
		var nxt: String = lang_list[(idx + 1) % lang_list.size()]
		gm.call("set_setting", "language", nxt)
		lang_btn.text = "Language: %s" % nxt
		show_toast("Display preference saved (%s)" % nxt)
	)
	body.add_child(lang_btn)

	var tap_on: bool = bool(gm.call("get_setting", "tap_assist", false)) if gm != null else false
	var tap_btn := UITheme.make_button("Tap-to-Merge Assist: %s" % ("ON" if tap_on else "OFF"), "blue", Vector2(260, 46), 15, 20)
	tap_btn.pressed.connect(func() -> void:
		if gm == null:
			return
		var nxt := not bool(gm.call("get_setting", "tap_assist", false))
		gm.call("set_setting", "tap_assist", nxt)
		tap_btn.text = "Tap-to-Merge Assist: %s" % ("ON" if nxt else "OFF")
	)
	body.add_child(tap_btn)

	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 10)
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(grid)

	var priv_btn := UITheme.make_button("Privacy", "blue", Vector2(140, 44), 15, 18)
	priv_btn.pressed.connect(func() -> void:
		show_toast("Offline save only. Zero analytics or tracking.")
	)
	grid.add_child(priv_btn)

	var uid: String = str(gm.call("get_user_id")) if gm != null else "COH-10042"
	var id_btn := UITheme.make_button("Copy ID", "blue", Vector2(140, 44), 15, 18)
	id_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(uid)
		show_toast("Copied User ID: %s" % uid)
	)
	grid.add_child(id_btn)

	var uid_lbl := UITheme.make_label("Player ID: %s  •  v1.0 Cohere" % uid, 12, UITheme.COL_MUTED, 1)
	body.add_child(uid_lbl)
	lang_btn.grab_focus()


func show_themes_modal() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Themes", 376.0, true)
	var body: VBoxContainer = dlg["body"]
	_populate_themes_grid(body, gm)


func _populate_themes_grid(parent: Control, gm: Node) -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 320)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	var rebuild_ref := [Callable()]
	var build_items := func() -> void:
		for ch in grid.get_children():
			ch.queue_free()
		var selected: String = str(gm.call("get_selected_theme")) if gm != null else "space"
		for t in ThemeCatalog.all_themes():
			var tid: String = str(t["id"])
			var unlocked: bool = bool(gm.call("is_theme_unlocked", tid)) if gm != null else (tid == "space")
			var is_sel: bool = tid == selected
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(98, 108)
			var card_col: Color = t["mid"]
			var border_col := Color("#4BE874") if is_sel else (UITheme.COL_MODAL_BORDER if unlocked else Color(0.30, 0.28, 0.45))
			var st := UITheme.make_panel_style(card_col, border_col, 16, 3 if is_sel else 2)
			btn.add_theme_stylebox_override("normal", st)
			btn.add_theme_stylebox_override("hover", st)
			btn.add_theme_stylebox_override("pressed", st)
			if not unlocked:
				btn.set_meta(&"ui_sound_override", "ui_disabled")
			UITheme.attach_press_bounce(btn)
			grid.add_child(btn)

			var vc := VBoxContainer.new()
			vc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			vc.alignment = BoxContainer.ALIGNMENT_CENTER
			vc.add_theme_constant_override("separation", 4)
			vc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(vc)

			var swatch := Panel.new()
			swatch.custom_minimum_size = Vector2(46, 46)
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			swatch.add_theme_stylebox_override("panel", UITheme.make_panel_style(t["glow"], t["stars"], 23, 2))
			var sw_wrap := CenterContainer.new()
			sw_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sw_wrap.add_child(swatch)
			vc.add_child(sw_wrap)

			if is_sel:
				var sw_c := CenterContainer.new()
				sw_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				swatch.add_child(sw_c)
				sw_c.add_child(UITheme.make_icon("res://assets/textures/icon_check.png", Vector2(24, 24)))
			elif not unlocked:
				var sw_c := CenterContainer.new()
				sw_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				swatch.add_child(sw_c)
				sw_c.add_child(UITheme.make_icon("res://assets/textures/icon_lock.png", Vector2(22, 22)))

			var nm := UITheme.make_label(str(t["name"]), 11, Color.WHITE if unlocked else UITheme.COL_MUTED, 1)
			vc.add_child(nm)
			if not unlocked:
				vc.add_child(UITheme.make_label("Lvl %d" % int(t["unlock_levels"]), 10, Color("#FFD658"), 1))

			btn.pressed.connect(func() -> void:
				if not unlocked:
					show_toast("Complete %d levels to unlock %s!" % [int(t["unlock_levels"]), str(t["name"])])
					return
				if gm != null:
					gm.call("select_theme", tid)
				rebuild_ref[0].call()
			)
	rebuild_ref[0] = build_items
	build_items.call()


func show_gallery_modal() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Gallery", 376.0, true)
	var body: VBoxContainer = dlg["body"]

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	body.add_child(tabs)

	var t_btn := UITheme.make_button("Themes", "blue", Vector2(140, 42), 16, 18)
	var c_btn := UITheme.make_button("Categories", "lavender", Vector2(140, 42), 16, 18)
	tabs.add_child(t_btn)
	tabs.add_child(c_btn)

	var content := VBoxContainer.new()
	body.add_child(content)

	var show_themes := func() -> void:
		for ch in content.get_children():
			ch.queue_free()
		_populate_themes_grid(content, gm)

	var show_cats := func() -> void:
		for ch in content.get_children():
			ch.queue_free()
		var cats: Array = gm.call("get_discovered_categories") if gm != null else []
		var count_lbl := UITheme.make_label("Discovered Categories: %d" % cats.size(), 15, Color("#8DE0FF"), 1)
		content.add_child(count_lbl)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(320, 290)
		content.add_child(scroll)
		var flow := VBoxContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override("separation", 6)
		scroll.add_child(flow)
		if cats.is_empty():
			flow.add_child(UITheme.make_label("Complete levels to collect categories!", 14, UITheme.COL_MUTED, 1))
		else:
			for cat_title in cats:
				var pill := PanelContainer.new()
				pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_TRAY_DEEP, UITheme.COL_PILL_BORDER, 14, 1))
				var p_lbl := UITheme.make_label(str(cat_title), 15, Color.WHITE, 1)
				pill.add_child(p_lbl)
				flow.add_child(pill)

	t_btn.pressed.connect(show_themes)
	c_btn.pressed.connect(show_cats)
	show_themes.call()
	t_btn.grab_focus()


func show_lives_modal() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Lives", 346.0, true)
	var body: VBoxContainer = dlg["body"]

	var hearts: int = int(gm.call("get_hearts")) if gm != null else 5
	var max_h: int = int(gm.call("get_max_hearts")) if gm != null else 5
	var secs: int = int(gm.call("get_seconds_to_next_heart")) if gm != null else 0
	var coins: int = int(gm.call("get_coins")) if gm != null else 0

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)
	for i in range(max_h):
		var path := "res://assets/textures/icon_heart.png" if i < hearts else "res://assets/textures/icon_heart_x.png"
		var ic := UITheme.make_icon(path, Vector2(38, 38))
		if i >= hearts:
			ic.modulate = Color(0.7, 0.7, 0.85, 0.55)
		row.add_child(ic)

	var timer_lbl := UITheme.make_label("Full Lives (%d/%d)" % [hearts, max_h] if hearts >= max_h else "Next life in %s" % UITheme.format_mmss(secs), 16, Color("#FFE27A"), 2)
	body.add_child(timer_lbl)

	var refill_btn := UITheme.make_button("Refill All (1200 Coins)", "gold", Vector2(250, 52), 17, 22)
	refill_btn.disabled = hearts >= max_h or coins < 1200
	refill_btn.pressed.connect(func() -> void:
		if gm != null and gm.call("refill_hearts_with_coins"):
			show_toast("Lives refilled!")
			close_top()
	)
	body.add_child(refill_btn)

	var free_btn := UITheme.make_button("+1 Practice Heart (Free)", "green", Vector2(250, 52), 17, 22)
	free_btn.disabled = hearts >= max_h
	free_btn.pressed.connect(func() -> void:
		if gm != null:
			gm.call("grant_free_heart")
			show_toast("+1 Heart granted!")
			close_top()
	)
	body.add_child(free_btn)
	free_btn.grab_focus()


func show_shop_modal() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Cosmic Supply", 356.0, true)
	var body: VBoxContainer = dlg["body"]

	var coins: int = int(gm.call("get_coins")) if gm != null else 0
	var bal_lbl := UITheme.make_label("Balance: %d Coins" % coins, 17, Color("#FFD658"), 2)
	body.add_child(bal_lbl)

	var items := [
		{"kind": "link", "name": "Link Booster x1"},
		{"kind": "lightbulb", "name": "Lightbulb Hint x1"},
		{"kind": "compass", "name": "Compass Booster x1"},
	]
	for item in items:
		var k: String = str(item["kind"])
		var btn := UITheme.make_button("%s  —  1200 Coins" % str(item["name"]), "blue", Vector2(280, 48), 15, 20)
		btn.disabled = coins < 1200
		btn.pressed.connect(func() -> void:
			if gm != null and gm.call("spend_coins", 1200):
				gm.call("add_booster_charges", k, 1)
				show_toast("Added %s!" % str(item["name"]))
				close_top()
		)
		body.add_child(btn)

	var bonus_btn := UITheme.make_button("Practice Pouch (+250 Coins)", "green", Vector2(280, 50), 16, 20)
	bonus_btn.pressed.connect(func() -> void:
		if gm != null:
			gm.call("add_coins", 250)
			show_toast("+250 Coins added!")
			close_top()
	)
	body.add_child(bonus_btn)
	bonus_btn.grab_focus()


func show_daily_spin_modal() -> void:
	if _spin_busy:
		return
	var gm := get_node_or_null("/root/GameManager")
	var ready: bool = bool(gm.call("is_daily_spin_ready")) if gm != null else true
	var dlg := _push_card("Daily Spin", 356.0, true)
	var body: VBoxContainer = dlg["body"]

	var wheel_wrap := CenterContainer.new()
	wheel_wrap.custom_minimum_size = Vector2(210, 210)
	body.add_child(wheel_wrap)

	var wheel := Panel.new()
	wheel.custom_minimum_size = Vector2(184, 184)
	wheel.pivot_offset = Vector2(92, 92)
	wheel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#3F2EA8"), Color("#FFD658"), 92, 5, 8))
	wheel_wrap.add_child(wheel)

	var wheel_lbl := UITheme.make_label("SPIN\n&\nWIN", 22, Color("#FFE27A"), 3)
	wheel_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wheel.add_child(wheel_lbl)

	var result_lbl := UITheme.make_label("Ready to spin!" if ready else "Already spun today (24h cooldown)", 15, UITheme.COL_OFFWHITE, 2)
	result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(result_lbl)

	var spin_btn := UITheme.make_button("SPIN NOW!" if ready else "Come Back Later", "gold" if ready else "lavender", Vector2(220, 54), 19, 24)
	spin_btn.disabled = not ready
	body.add_child(spin_btn)

	spin_btn.pressed.connect(func() -> void:
		if gm == null or _spin_busy:
			return
		_spin_busy = true
		spin_btn.disabled = true
		var reward: Dictionary = gm.call("perform_daily_spin")
		var tw := wheel.create_tween()
		tw.tween_property(wheel, "rotation", TAU * 3.0 + randf_range(0.4, 2.8), 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.finished.connect(func() -> void:
			_spin_busy = false
			if not is_instance_valid(result_lbl):
				return
			var label_txt: String = str(reward.get("label", "Reward"))
			result_lbl.text = "Won: %s!" % label_txt
			wheel_lbl.text = label_txt
			show_toast("Daily Spin Reward: %s!" % label_txt)
		)
	)
	spin_btn.grab_focus()


func show_out_of_moves_modal(on_revive: Callable, on_give_up: Callable) -> void:
	var gm := get_node_or_null("/root/GameManager")
	var coins: int = int(gm.call("get_coins")) if gm != null else 0
	var dlg := _push_card("Out of Moves!", 348.0, false, on_give_up)
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#4A34C4"), UITheme.COL_PILL_BORDER, 22, 2))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_top", 18)
	tray_pad.add_theme_constant_override("margin_bottom", 14)
	tray.add_child(tray_pad)
	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 10)
	tray_pad.add_child(tray_col)

	var ic_row := HBoxContainer.new()
	ic_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ic_row.add_theme_constant_override("separation", 6)
	tray_col.add_child(ic_row)
	ic_row.add_child(UITheme.make_label("+", 50, Color("#49EB77"), 4))
	ic_row.add_child(UITheme.make_icon("res://assets/textures/icon_arrows.png", Vector2(102, 102)))
	tray_col.add_child(UITheme.make_label("Get Extra Moves", 17, Color.WHITE, 2))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	body.add_child(btn_row)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 4)
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(left_col)
	left_col.add_child(UITheme.make_label("+5 moves", 13, UITheme.COL_LAVENDER, 2))
	var free_btn := UITheme.make_button("Free", "gold", Vector2(138, 52), 20, 22)
	free_btn.name = "ReviveFreeButton"
	free_btn.pressed.connect(func() -> void:
		close_top()
		on_revive.call(5)
	)
	left_col.add_child(free_btn)

	var revive_cost: int = int(gm.get("REVIVE_COIN_COST")) if gm != null else 1500
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 4)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(right_col)
	right_col.add_child(UITheme.make_label("+15 moves", 13, UITheme.COL_LAVENDER, 2))
	var buy_btn := UITheme.make_button("", "green", Vector2(138, 52), 20, 22)
	buy_btn.name = "ReviveCoinsButton"
	buy_btn.disabled = coins < revive_cost
	var buy_row := HBoxContainer.new()
	buy_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	buy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	buy_row.add_theme_constant_override("separation", 6)
	buy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buy_btn.add_child(buy_row)
	buy_row.add_child(UITheme.make_icon("res://assets/textures/icon_coin.png", Vector2(24, 24)))
	buy_row.add_child(UITheme.make_label(str(revive_cost), 20, Color.WHITE, 2))
	buy_btn.pressed.connect(func() -> void:
		if gm != null and gm.call("spend_coins", revive_cost):
			close_top()
			on_revive.call(15)
	)
	right_col.add_child(buy_btn)
	free_btn.grab_focus()


func show_quit_confirm_modal(on_confirm_quit: Callable, on_keep_playing: Callable) -> void:
	var dlg := _push_card("Are you sure?", 340.0, true, on_keep_playing)
	var body: VBoxContainer = dlg["body"]

	var ic_wrap := CenterContainer.new()
	body.add_child(ic_wrap)
	ic_wrap.add_child(UITheme.make_icon("res://assets/textures/icon_heart_x.png", Vector2(72, 72)))

	var warn := UITheme.make_label("You will lose 1 Life!", 17, Color("#FF9A92"), 2)
	body.add_child(warn)

	var quit_btn := UITheme.make_button("Quit", "coral", Vector2(220, 54), 20, 24)
	quit_btn.name = "ConfirmQuitButton"
	quit_btn.pressed.connect(func() -> void:
		close_top()
		on_confirm_quit.call()
	)
	body.add_child(quit_btn)

	var keep_btn := UITheme.make_button("Keep Playing", "green", Vector2(220, 54), 19, 24)
	keep_btn.name = "KeepPlayingButton"
	keep_btn.pressed.connect(func() -> void:
		close_top()
		on_keep_playing.call()
	)
	body.add_child(keep_btn)
	keep_btn.grab_focus()


func show_level_failed_modal(on_retry: Callable, on_home: Callable, lvl_num: int = 1) -> void:
	var dlg := _push_card("Level %d" % lvl_num, 340.0, false, on_home)
	var body: VBoxContainer = dlg["body"]

	var ic_wrap := CenterContainer.new()
	body.add_child(ic_wrap)
	ic_wrap.add_child(UITheme.make_icon("res://assets/textures/icon_heart_x.png", Vector2(88, 88)))

	var msg := UITheme.make_label("Level failed!", 19, Color.WHITE, 2)
	body.add_child(msg)

	var retry_btn := UITheme.make_button("Retry", "green", Vector2(228, 56), 22, 24)
	retry_btn.name = "FailedRetryButton"
	retry_btn.set_meta(&"ui_sound_override", "play_start")
	retry_btn.pressed.connect(func() -> void:
		close_top()
		on_retry.call()
	)
	body.add_child(retry_btn)
	retry_btn.grab_focus()


func show_perfect_win_modal(lvl_num: int, reward_info: Dictionary, on_claim_next: Callable) -> void:
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("PERFECT!", 354.0, false)
	var body: VBoxContainer = dlg["body"]

	var mascot_wrap := CenterContainer.new()
	body.add_child(mascot_wrap)
	mascot_wrap.add_child(UITheme.make_icon("res://assets/textures/mascot_win.png", Vector2(126, 126)))

	var done: int = int(reward_info.get("completed_count", lvl_num))
	var next_t: Dictionary = ThemeCatalog.next_unlock_target(done)
	var theme_txt := "All Themes Unlocked!"
	if not next_t.is_empty():
		theme_txt = "Next Theme (%s): %d/%d" % [str(next_t["name"]), mini(done, int(next_t["unlock_levels"])), int(next_t["unlock_levels"])]
	body.add_child(UITheme.make_label(theme_txt, 14, Color("#8DE0FF"), 2))

	if gm != null:
		var rp: Dictionary = gm.call("get_reward_progress", lvl_num + 1)
		body.add_child(UITheme.make_label("Next Booster (%s): %d/%d" % [str(rp["label"]), int(rp["current"]), int(rp["target"])], 13, UITheme.COL_LAVENDER, 1))

	var coins_amt: int = int(reward_info.get("coin_reward", 50))
	var claim_btn := UITheme.make_button("Claim +%d Coins" % coins_amt, "gold", Vector2(246, 60), 21, 26)
	claim_btn.name = "ClaimWinButton"
	claim_btn.pressed.connect(func() -> void:
		close_top()
		on_claim_next.call(claim_btn.global_position + claim_btn.size * 0.5)
	)
	body.add_child(claim_btn)
	claim_btn.grab_focus()


func show_reward_unlock_modal(unlocked: Dictionary, on_claim: Callable) -> void:
	var b_kind: String = str(unlocked.get("booster", "link"))
	var icon_path := "res://assets/textures/icon_%s.png" % b_kind
	var dlg := _push_card("REWARD", 340.0, false)
	var body: VBoxContainer = dlg["body"]

	var ic_wrap := CenterContainer.new()
	body.add_child(ic_wrap)
	var medallion := Panel.new()
	medallion.custom_minimum_size = Vector2(112, 112)
	medallion.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#F4F2FF"), Color("#FFD658"), 56, 4, 8))
	ic_wrap.add_child(medallion)
	var med_c := CenterContainer.new()
	med_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	medallion.add_child(med_c)
	med_c.add_child(UITheme.make_icon(icon_path, Vector2(72, 72)))

	var lbl := UITheme.make_label("Booster Unlocked:\n%s  x%d" % [str(unlocked.get("label", b_kind.capitalize())), int(unlocked.get("amount", 1))], 18, Color("#FFE27A"), 2)
	body.add_child(lbl)

	var claim_btn := UITheme.make_button("Claim", "green", Vector2(210, 56), 21, 24)
	claim_btn.name = "ClaimRewardButton"
	claim_btn.pressed.connect(func() -> void:
		close_top()
		on_claim.call()
	)
	body.add_child(claim_btn)
	claim_btn.grab_focus()


func show_mechanic_intro_modal(kind: String) -> void:
	if kind == "subcategories":
		_show_subcategories_showcase()
		return
	var titles := {
		"frozen": "Frozen Bubbles",
		"locked": "Locked Bubbles",
		"hidden": "Hidden Bubbles",
		"scrambled": "Scrambled Bubbles",
	}
	var bodies := {
		"frozen": "Ice-coated bubbles cannot move or merge yet.\nComplete valid merges on the board to crack the ice!",
		"locked": "Padlocked bubbles unlock automatically as you complete categories on the board.",
		"hidden": "Mystery '?' bubbles keep their word secret until you advance merges or reveal them!",
		"scrambled": "Scrambled letters hide the word until you start forming its category.",
	}
	var dlg := _push_card(str(titles.get(kind, "New Mechanic")), 344.0, true)
	var body: VBoxContainer = dlg["body"]

	var desc := UITheme.make_label(str(bodies.get(kind, "")), 15, UITheme.COL_OFFWHITE, 1)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(desc)

	var ok_btn := UITheme.make_button("Got it!", "green", Vector2(200, 52), 19, 24)
	ok_btn.pressed.connect(func() -> void: close_top())
	body.add_child(ok_btn)
	ok_btn.grab_focus()


func _show_subcategories_showcase() -> void:
	# Full dark showcase matching reference Subcategories overlay (key_subcat_1220.png)
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.08, 0.84)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 40 + _stack.size() * 2
	add_child(overlay)
	_toast_layer.move_to_front()

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(360, 0)
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)

	var hdr := UITheme.make_label("Subcategories", 36, Color.WHITE, 6)
	hdr.add_theme_color_override("font_outline_color", Color("#5B42D8"))
	vbox.add_child(hdr)
	vbox.add_child(UITheme.make_label("New item unlocked!", 20, Color.WHITE, 3))

	# Visual orb transformation diagram
	var diagram := Control.new()
	diagram.custom_minimum_size = Vector2(320, 210)
	vbox.add_child(diagram)

	var cyan_orb := Panel.new()
	cyan_orb.position = Vector2(32, 14)
	cyan_orb.size = Vector2(138, 138)
	cyan_orb.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.45, 0.86, 0.88), Color("#3AD6FF"), 69, 4, 8))
	diagram.add_child(cyan_orb)
	var cyan_lbl := UITheme.make_label("Giant\nImmense\nEnormous\nHuge", 16, Color.WHITE, 3)
	cyan_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cyan_orb.add_child(cyan_lbl)

	var arrow_arc := _CurvedArrow.new()
	arrow_arc.position = Vector2(178, 34)
	arrow_arc.size = Vector2(68, 72)
	diagram.add_child(arrow_arc)

	var word_orb := Panel.new()
	word_orb.position = Vector2(198, 108)
	word_orb.size = Vector2(92, 92)
	word_orb.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.32, 0.46, 0.66, 0.52), Color("#DCEEFF"), 46, 3, 6))
	diagram.add_child(word_orb)
	var word_lbl := UITheme.make_label("Big", 20, Color.WHITE, 3)
	word_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	word_orb.add_child(word_lbl)

	var pill := PanelContainer.new()
	pill.custom_minimum_size = Vector2(326, 0)
	pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#6547EC"), UITheme.COL_MODAL_BORDER, 26, 2, 8))
	vbox.add_child(pill)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 14)
	pill.add_child(pad)
	var desc := UITheme.make_label("Some categories turn into new words.\nKeep merging to discover new matches!", 15, Color.WHITE, 2)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad.add_child(desc)

	var tap_btn := Button.new()
	tap_btn.name = "SubcatContinueButton"
	tap_btn.flat = true
	tap_btn.text = "Tap to continue"
	tap_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tap_btn.add_theme_font_size_override("font_size", 20)
	tap_btn.add_theme_color_override("font_color", Color.WHITE)
	tap_btn.focus_mode = Control.FOCUS_ALL
	tap_btn.pressed.connect(func() -> void: close_top())
	vbox.add_child(tap_btn)

	overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_top()
	)

	_stack.append({"overlay": overlay, "card": vbox, "dismissible": true, "on_cancel": Callable()})
	modal_count_changed.emit(_stack.size())
	UITheme.animate_modal_in(overlay, vbox)
	tap_btn.grab_focus()


func show_profile_modal() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Player Profile", 336.0, true)
	var body: VBoxContainer = dlg["body"]
	var lvl: int = int(gm.call("get_current_level_number")) if gm != null else 1
	var done: int = int(gm.call("get_completed_count")) if gm != null else 0
	var cats: int = (gm.call("get_discovered_categories") as Array).size() if gm != null else 0
	var uid: String = str(gm.call("get_user_id")) if gm != null else "COH-10042"

	body.add_child(UITheme.make_label("Explorer: %s" % uid, 17, Color("#8DE0FF"), 2))
	body.add_child(UITheme.make_label("Current Level: %d\nLevels Cleared: %d\nCategories Collected: %d" % [lvl, done, cats], 15, UITheme.COL_OFFWHITE, 1))
	var ok := UITheme.make_button("Close", "blue", Vector2(180, 48), 18, 22)
	ok.pressed.connect(func() -> void: close_top())
	body.add_child(ok)
	ok.grab_focus()


class _CurvedArrow extends Control:
	func _draw() -> void:
		var pts := PackedVector2Array()
		var steps := 18
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var p0 := Vector2(4, 16)
			var p1 := Vector2(46, 12)
			var p2 := Vector2(50, 62)
			var pt := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
			pts.append(pt)
		draw_polyline(pts, Color.WHITE, 5.5, true)
		var tip := Vector2(50, 65)
		draw_line(tip, tip + Vector2(-12, -13), Color.WHITE, 5.5, true)
		draw_line(tip, tip + Vector2(11, -13), Color.WHITE, 5.5, true)
