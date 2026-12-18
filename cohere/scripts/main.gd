extends Node2D

## Root application coordinator & scene router.
## Orchestrates Background Shader, BoardController, SplashView, HomeView, GameHUD, and Modals.

const StarRatingScript := preload("res://scripts/core/star_rating.gd")
const RESCUE_POD_SCENE := "res://ark/ui/screens/onboarding/rescue_pod_overlay.tscn"
const FIRST_RESCUE_CARD_SCENE := "res://ark/ui/screens/onboarding/first_rescue_card.tscn"
const ARK_HUD_SCENE := "res://ark/ui/screens/gameplay/ark_gameplay_hud.tscn"
const PAUSE_SHEET_SCENE := "res://ark/ui/screens/gameplay/pause_sheet.tscn"
const OUT_OF_MOVES_SHEET_SCENE := "res://ark/ui/screens/results/out_of_moves_sheet.tscn"
const LEVEL_FAILED_SHEET_SCENE := "res://ark/ui/screens/results/level_failed_sheet.tscn"
const RESCUE_CARD_SCREEN_SCENE := "res://ark/ui/screens/results/rescue_card_screen.tscn"
const HEARTS_SHEET_SCENE := "res://ark/ui/screens/shell/hearts_sheet.tscn"
const SUPPLIES_SHEET_SCENE := "res://ark/ui/screens/ark/supplies_sheet.tscn"

signal screen_changed(screen_name: String)

var current_screen: String = "splash"

var _bg_layer: CanvasLayer
var _bg_dim_layer: CanvasLayer
var _bg_dim: ColorRect
var _starfield: ColorRect
var _star_mat: ShaderMaterial
var _ember_env: EmberValleyEnv
var _fire_env: FireKingdomEnv
var _ice_env: IceKingdomEnv

var _board_layer: CanvasLayer
var _board_controller: BoardController

var _ui_layer: CanvasLayer
var _splash_view: SplashView
var _home_view: HomeView
var _kingdom_trail_view: KingdomTrailView
var _game_hud: GameHUD
var _tutorial_controller: TutorialController
var _modals: Modals
var _fx_overlay: ParticleManager
var _curtain: ColorRect
var _curtain_tween: Tween

var _gm: Node
var _am: Node
var _level_active := false
var _win_flow_busy := false
var _quit_busy := false
var _launched_from_map := false
var _last_completed_for_map := -1
var _embedded_router := false
var _ark_ui_active := false
var _router_return_tab := 0
var _router_level_index := -1
var _onboarding_mode := false
var _rescue_pod_overlay: Control = null
var _ark_hud: ArkGameplayHUD = null
var _level_session: LevelSession = null
var _router_sheet_connected := false
var _active_pause_sheet: Control = null
var _play_mode: String = "campaign"
var _play_params: Dictionary = {}


func _ready() -> void:
	_gm = get_node_or_null("/root/GameManager")
	_am = get_node_or_null("/root/AudioManager")

	_build_layers()
	_connect_signals()
	_apply_theme(str(_gm.call("get_selected_theme")) if _gm != null else ThemeCatalog.DEFAULT_THEME_ID)
	_on_viewport_resized()
	get_viewport().size_changed.connect(_on_viewport_resized)

	if _am != null:
		_am.call("start_music")

	if not _embedded_router:
		show_splash()


func on_enter(params: Dictionary) -> void:
	_embedded_router = bool(params.get("embedded_router", true))
	_ark_ui_active = bool(params.get("ark_ui", _embedded_router))
	_router_return_tab = int(params.get("return_tab", 0))
	_router_level_index = int(params.get("level_index", 0))
	_onboarding_mode = bool(params.get("onboarding_mode", false))
	_play_mode = str(params.get("play_mode", "campaign"))
	_play_params = params.duplicate(true)
	if _ark_ui_active:
		_ensure_ark_gameplay_ui()
	call_deferred("_enter_router_level", bool(params.get("resume_saved", false)))


func _enter_router_level(resume_saved: bool) -> void:
	if resume_saved and resume_saved_attempt(_router_level_index):
		return
	start_level(_router_level_index)


func on_exit() -> void:
	if _router_sheet_connected:
		var router := get_node_or_null("/root/SceneRouter")
		if router != null and router.is_connected("sheet_changed", Callable(self, "_on_router_sheet_changed")):
			router.disconnect("sheet_changed", Callable(self, "_on_router_sheet_changed"))
		_router_sheet_connected = false
	if _ark_hud != null and is_instance_valid(_ark_hud):
		_ark_hud.set_combo_tick_handler(Callable())
	if _level_session != null:
		_level_session.unbind()
		_level_session = null
	if _level_active and not _win_flow_busy and _gm != null and _board_controller != null and not _board_controller.board.is_empty():
		if str(_board_controller.board.get("status", "")) == "playing":
			var snap := _board_controller.export_board_snapshot()
			if _level_session != null:
				snap["ark_session_meta"] = _level_session.export_session_meta()
			_gm.call("save_in_progress_board", snap)


func get_level_session() -> LevelSession:
	return _level_session


func get_ark_hud() -> ArkGameplayHUD:
	return _ark_hud


func on_resume() -> void:
	pass


func _build_layers() -> void:
	# 1. Cosmic Nebula + Starfield background
	_bg_layer = CanvasLayer.new()
	_bg_layer.layer = -10
	_bg_layer.name = "BackgroundLayer"
	add_child(_bg_layer)

	_starfield = ColorRect.new()
	_starfield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_starfield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_mat = ShaderMaterial.new()
	_star_mat.shader = load("res://shaders/starfield_bg.gdshader")
	if ResourceLoader.exists("res://assets/textures/bg_nebula_clouds.png"):
		_star_mat.set_shader_parameter("nebula_tex", load("res://assets/textures/bg_nebula_clouds.png"))
	_starfield.material = _star_mat
	_bg_layer.add_child(_starfield)

	_ember_env = EmberValleyEnv.new()
	_ember_env.name = "EmberValleyEnv"
	_bg_layer.add_child(_ember_env)

	_fire_env = FireKingdomEnv.new()
	_fire_env.name = "FireKingdomEnv"
	_bg_layer.add_child(_fire_env)

	_ice_env = IceKingdomEnv.new()
	_ice_env.name = "IceKingdomEnv"
	_bg_layer.add_child(_ice_env)

	# 1b. Background Focus Dim Scrim (behind bubbles & HUD banner)
	_bg_dim_layer = CanvasLayer.new()
	_bg_dim_layer.layer = -5
	_bg_dim_layer.name = "BackgroundDimLayer"
	add_child(_bg_dim_layer)

	_bg_dim = ColorRect.new()
	_bg_dim.name = "TutorialDimRect"
	_bg_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_dim.color = Color(0.015, 0.08, 0.14, 0.0)
	_bg_dim_layer.add_child(_bg_dim)

	# 2. World gameplay board (below UILayer=10 so top-entry waves pass cleanly behind top HUD)
	_board_layer = CanvasLayer.new()
	_board_layer.layer = 2
	_board_layer.name = "BoardLayer"
	add_child(_board_layer)

	_board_controller = BoardController.new()
	_board_controller.name = "BoardController"
	_board_layer.add_child(_board_controller)

	# 3. Screen & modal UI layer
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	_ui_layer.name = "UILayer"
	add_child(_ui_layer)

	_splash_view = SplashView.new()
	_splash_view.name = "SplashView"
	_ui_layer.add_child(_splash_view)

	_home_view = HomeView.new()
	_home_view.name = "HomeView"
	_home_view.visible = false
	_ui_layer.add_child(_home_view)

	_kingdom_trail_view = KingdomTrailView.new()
	_kingdom_trail_view.name = "KingdomTrailView"
	_kingdom_trail_view.visible = false
	_ui_layer.add_child(_kingdom_trail_view)

	_game_hud = GameHUD.new()
	_game_hud.name = "GameHUD"
	_game_hud.visible = false
	_game_hud.bind_board(_board_controller)
	_ui_layer.add_child(_game_hud)

	_tutorial_controller = TutorialController.new()
	_tutorial_controller.name = "TutorialController"
	_tutorial_controller.bind(_board_controller, _game_hud, _bg_dim)
	_ui_layer.add_child(_tutorial_controller)

	_modals = Modals.new()
	_modals.name = "Modals"
	_ui_layer.add_child(_modals)

	# Overlay particle canvas above HUD for Coin / Streak arcs
	_fx_overlay = ParticleManager.new()
	_fx_overlay.name = "OverlayParticles"
	_fx_overlay.z_index = 80
	_ui_layer.add_child(_fx_overlay)

	# Smooth fade-from-black screen transition curtain
	_curtain = ColorRect.new()
	_curtain.name = "TransitionCurtain"
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.color = Color(0.0, 0.0, 0.0, 0.0)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.z_index = 120
	_ui_layer.add_child(_curtain)


func _connect_signals() -> void:
	_splash_view.finished.connect(show_home)

	_home_view.play_pressed.connect(_on_home_play_pressed)
	_home_view.settings_pressed.connect(func() -> void: _modals.show_menu_settings())
	_home_view.gallery_pressed.connect(func() -> void: _modals.show_gallery_modal())
	_home_view.adventure_map_pressed.connect(func() -> void:
		var cur_lvl: int = int(_gm.call("get_current_level_number")) if _gm != null else 1
		show_kingdom_trail("all", cur_lvl)
	)
	_home_view.lives_pressed.connect(func() -> void: _modals.show_lives_modal())
	_home_view.shop_pressed.connect(func() -> void: _modals.show_shop_modal())
	_home_view.daily_spin_pressed.connect(func() -> void: _modals.show_daily_spin_modal())

	_kingdom_trail_view.back_to_home_pressed.connect(func() -> void: show_home())
	_kingdom_trail_view.level_preview_requested.connect(_on_map_level_preview)
	_kingdom_trail_view.treasure_claim_requested.connect(_on_map_treasure_claim)

	_game_hud.settings_pressed.connect(_on_in_game_settings)
	_game_hud.coins_pressed.connect(func() -> void: _modals.show_shop_modal())
	_game_hud.booster_pressed.connect(_on_booster_pressed)
	_game_hud.hammer_cancel_pressed.connect(func() -> void:
		if _board_controller != null:
			_board_controller.cancel_hammer_targeting(true)
			if _am != null:
				_am.call("play_ui", "click")
	)

	_board_controller.board_changed.connect(_on_board_changed)
	_board_controller.streak_reward_triggered.connect(_on_streak_reward)
	_board_controller.chain_lock_rejected.connect(_on_chain_lock_rejected)
	_board_controller.chain_lock_unlocked.connect(_on_chain_lock_unlocked)
	_board_controller.rescue_merge_rejected.connect(_on_rescue_merge_rejected)
	_board_controller.animal_rescued.connect(_on_animal_rescued)
	_board_controller.capsule_merge_rejected.connect(_on_capsule_merge_rejected)
	_board_controller.capsule_opened.connect(_on_capsule_opened)
	_board_controller.hammer_targeting_changed.connect(_on_hammer_targeting_changed)
	_board_controller.hammer_target_confirmed.connect(_on_hammer_target_confirmed)
	_board_controller.hammer_target_rejected.connect(_on_hammer_target_rejected)
	_board_controller.level_failed.connect(_on_level_failed)
	_board_controller.level_won.connect(_on_level_won)

	_modals.modal_count_changed.connect(_on_modal_count_changed)

	if _gm != null:
		_gm.connect("theme_changed", Callable(self, "_apply_theme"))
		_gm.connect("coins_changed", Callable(self, "_on_economy_changed"))
		_gm.connect("boosters_changed", Callable(self, "_on_economy_changed"))


func _exit_tree() -> void:
	if _router_sheet_connected:
		var router := get_node_or_null("/root/SceneRouter")
		if router != null and router.is_connected("sheet_changed", Callable(self, "_on_router_sheet_changed")):
			router.disconnect("sheet_changed", Callable(self, "_on_router_sheet_changed"))
		_router_sheet_connected = false
	if _ark_hud != null and is_instance_valid(_ark_hud):
		_ark_hud.set_combo_tick_handler(Callable())
	if _level_session != null:
		_level_session.unbind()
		_level_session = null


func _ensure_ark_gameplay_ui() -> void:
	if _ark_hud == null or not is_instance_valid(_ark_hud):
		if ResourceLoader.exists(ARK_HUD_SCENE):
			var packed := load(ARK_HUD_SCENE) as PackedScene
			if packed != null:
				_ark_hud = packed.instantiate() as ArkGameplayHUD
				_ui_layer.add_child(_ark_hud)
				_ark_hud.pause_pressed.connect(func() -> void: _open_pause_sheet(false))
				_ark_hud.booster_pressed.connect(_on_booster_pressed)
				_ark_hud.special_bubble_pressed.connect(_on_special_bubble_pressed)
				_ark_hud.hammer_cancel_pressed.connect(func() -> void:
					if _board_controller != null:
						_board_controller.cancel_hammer_targeting(true)
						if _am != null:
							_am.call("play_ui", "click")
				)
	if _level_session == null:
		_level_session = LevelSession.new()
		_level_session.bind(_board_controller, _gm)
		if _ark_hud != null:
			_level_session.state_updated.connect(_ark_hud.apply_session_snapshot)
			_level_session.name_it_offered.connect(_ark_hud.show_name_it_offer)
			_ark_hud.name_it_choice_pressed.connect(_level_session.submit_name_it_choice)
			_ark_hud.set_combo_tick_handler(Callable(_level_session, "tick_combo"))
	if _game_hud != null and _ark_hud != null:
		_game_hud.tutorial_forward_target = _ark_hud
	if not _router_sheet_connected:
		var router := get_node_or_null("/root/SceneRouter")
		if router != null and router.has_signal("sheet_changed"):
			router.connect("sheet_changed", Callable(self, "_on_router_sheet_changed"))
			_router_sheet_connected = true


func _on_router_sheet_changed(open_count: int) -> void:
	if not _ark_ui_active:
		return
	var blocked := open_count > 0 or (_level_session != null and _level_session.is_paused)
	if _board_controller != null:
		_board_controller.lock_input(blocked or current_screen != "game")
	if _tutorial_controller != null:
		_tutorial_controller.set_modal_blocked(blocked or current_screen != "game")
	if _ark_hud != null:
		_ark_hud.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if blocked else Control.FOCUS_BEHAVIOR_INHERITED
		_ark_hud.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if blocked else Control.MOUSE_BEHAVIOR_INHERITED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _level_active and not _win_flow_busy and _gm != null and _board_controller != null and not _board_controller.board.is_empty():
			if str(_board_controller.board.get("status", "")) == "playing":
				var snap := _board_controller.export_board_snapshot()
				if _level_session != null:
					snap["ark_session_meta"] = _level_session.export_session_meta()
				_gm.call("save_in_progress_board", snap)
				if _ark_ui_active and what != NOTIFICATION_WM_CLOSE_REQUEST:
					_open_pause_sheet(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _modals != null and _modals.get_open_count() > 0:
			_modals.close_top()
		elif current_screen == "game" and _board_controller != null and _board_controller.is_hammer_targeting():
			_board_controller.cancel_hammer_targeting(true)
		elif _ark_ui_active and current_screen == "game":
			var router := get_node_or_null("/root/SceneRouter")
			if router != null and int(router.call("get_sheet_count")) > 0:
				router.call("close_sheet")
			else:
				_open_pause_sheet(false)
		elif current_screen == "kingdom_trail":
			show_home()
		elif current_screen == "game":
			show_kingdom_trail() if _launched_from_map else show_home()


func _on_viewport_resized() -> void:
	var vis := get_viewport().get_visible_rect().size
	if _star_mat != null:
		_star_mat.set_shader_parameter("viewport_size", vis)
	if _home_view != null:
		_home_view.apply_safe_area(get_viewport())
	if _kingdom_trail_view != null:
		_kingdom_trail_view.apply_safe_area(get_viewport())
	if _ark_ui_active and _ark_hud != null:
		_ark_hud.apply_safe_area(get_viewport())
		_board_controller.configure_bounds(_ark_hud.get_board_play_rect())
	elif _game_hud != null:
		_game_hud.apply_safe_area(get_viewport())
		_board_controller.configure_bounds(_game_hud.get_board_play_rect())


func _apply_theme(theme_id: String) -> void:
	var t: Dictionary = ThemeCatalog.get_theme(theme_id)
	var tid: String = str(t.get("id", ThemeCatalog.DEFAULT_THEME_ID))
	var kingdom: String = str(t.get("kingdom", "ocean"))
	var k_idx: int = int(t.get("kingdom_index", 0))
	var is_ember: bool = tid == "fire_ember_valley"
	var is_fire_exp: bool = FireKingdomEnv.supports_theme(tid)
	var is_ice_exp: bool = IceKingdomEnv.supports_theme(tid)

	UITheme.set_active_kingdom(kingdom)
	BubbleEntity.active_kingdom_id = k_idx
	BubbleEntity.active_ember_boost = 1.0 if kingdom == "fire" else 0.0
	BubbleEntity.active_profile_id = WordObjectProfile.activate_for_theme(tid)
	ParticleManager.set_active_kingdom(kingdom)
	var am_prof := get_node_or_null("/root/AudioManager")
	if am_prof != null and am_prof.has_method("set_sound_profile"):
		am_prof.call("set_sound_profile", BubbleEntity.active_profile_id)

	if _board_controller != null:
		for ch in _board_controller.get_children():
			if ch is BubbleEntity:
				var bent := ch as BubbleEntity
				bent.set_kingdom_id(k_idx)
				bent.set_ember_boost(BubbleEntity.active_ember_boost)
				bent.apply_appearance_profile(BubbleEntity.active_profile_id)
		_board_controller.refresh_rescue_theme()
		_board_controller.refresh_capsule_theme()
	if _ember_env != null:
		if is_ember:
			_ember_env.activate(current_screen)
		else:
			_ember_env.deactivate(true)
	if _fire_env != null:
		if is_fire_exp:
			_fire_env.activate(tid, current_screen)
		else:
			_fire_env.deactivate(true)
	if _ice_env != null:
		if is_ice_exp:
			_ice_env.activate(tid, current_screen)
		else:
			_ice_env.deactivate(true)
	if _home_view != null and _home_view.has_method("apply_kingdom_theme"):
		_home_view.apply_kingdom_theme()
	if _game_hud != null and _game_hud.has_method("apply_kingdom_theme"):
		_game_hud.apply_kingdom_theme()
		if _board_controller != null and not _board_controller.board.is_empty():
			_game_hud.update_board(_board_controller.board)

	if _star_mat == null:
		return
	_star_mat.set_shader_parameter("kingdom_id", k_idx)
	_star_mat.set_shader_parameter("top_color", t["top"])
	_star_mat.set_shader_parameter("mid_color", t["mid"])
	_star_mat.set_shader_parameter("glow_color", t["glow"])
	_star_mat.set_shader_parameter("star_tint", t["stars"])
	var tx: Texture2D = null if (is_ember or is_fire_exp or is_ice_exp) else ThemeCatalog.load_background_texture(tid)
	if tx != null:
		_star_mat.set_shader_parameter("scene_tex", tx)
		_star_mat.set_shader_parameter("has_scene_tex", 1.0)
	else:
		_star_mat.set_shader_parameter("has_scene_tex", 0.0)
	_star_mat.set_shader_parameter("scene_dim", 0.24 if current_screen == "game" else 0.08)


func _on_economy_changed(_arg: Variant = null) -> void:
	if _game_hud != null and _game_hud.visible:
		_game_hud.update_economy()


func _on_modal_count_changed(count: int) -> void:
	var bg_blocked := count > 0
	_board_controller.lock_input(bg_blocked or current_screen != "game")
	if _tutorial_controller != null:
		_tutorial_controller.set_modal_blocked(bg_blocked or current_screen != "game")
	for view_ctrl in [_home_view, _kingdom_trail_view, _game_hud]:
		if view_ctrl != null:
			view_ctrl.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if bg_blocked else Control.FOCUS_BEHAVIOR_INHERITED
			view_ctrl.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if bg_blocked else Control.MOUSE_BEHAVIOR_INHERITED


func show_splash(duration_sec: float = 1.35) -> void:
	current_screen = "splash"
	_level_active = false
	if _tutorial_controller != null:
		_tutorial_controller.stop_and_reset()
	_modals.close_all()
	_splash_view.start(duration_sec)
	_home_view.visible = false
	_game_hud.visible = false
	_board_layer.visible = false
	_board_controller.lock_input(true)
	screen_changed.emit(current_screen)
	if _curtain != null:
		if _curtain_tween != null and _curtain_tween.is_valid():
			_curtain_tween.kill()
		_curtain.color.a = 0.85
		_curtain_tween = create_tween()
		_curtain_tween.tween_property(_curtain, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func show_home() -> void:
	if _embedded_router:
		_exit_embedded_router(_router_return_tab)
		return
	if _level_active and not _win_flow_busy and _gm != null and _board_controller != null and not _board_controller.board.is_empty():
		if str(_board_controller.board.get("status", "")) == "playing":
			_gm.call("save_in_progress_board", _board_controller.export_board_snapshot())
	current_screen = "home"
	_level_active = false
	_win_flow_busy = false
	_quit_busy = false
	_launched_from_map = false
	if _tutorial_controller != null:
		_tutorial_controller.stop_and_reset()
	_modals.close_all()
	_splash_view.visible = false
	_home_view.visible = true
	_home_view.refresh()
	if _kingdom_trail_view != null:
		_kingdom_trail_view.visible = false
	_game_hud.visible = false
	_board_layer.visible = false
	_board_controller.lock_input(true)
	if _star_mat != null:
		_star_mat.set_shader_parameter("scene_dim", 0.08)
	if _ember_env != null and _ember_env.is_active():
		_ember_env.set_scene_mode("home")
	if _fire_env != null and _fire_env.is_active():
		_fire_env.set_scene_mode("home")
	if _ice_env != null and _ice_env.is_active():
		_ice_env.set_scene_mode("home")
	screen_changed.emit(current_screen)
	if _curtain != null:
		if _curtain_tween != null and _curtain_tween.is_valid():
			_curtain_tween.kill()
		_curtain.color.a = 0.85
		_curtain_tween = create_tween()
		_curtain_tween.tween_property(_curtain, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func show_kingdom_trail(kingdom_filter: String = "all", focus_level: int = -1) -> void:
	if _embedded_router:
		_exit_embedded_router(_router_return_tab)
		return
	if _level_active and not _win_flow_busy and _gm != null and _board_controller != null and not _board_controller.board.is_empty():
		if str(_board_controller.board.get("status", "")) == "playing":
			_gm.call("save_in_progress_board", _board_controller.export_board_snapshot())
	current_screen = "kingdom_trail"
	_level_active = false
	_win_flow_busy = false
	_quit_busy = false
	if _tutorial_controller != null:
		_tutorial_controller.stop_and_reset()
	_modals.close_all()
	_splash_view.visible = false
	_home_view.visible = false
	_game_hud.visible = false
	_board_layer.visible = false
	_board_controller.lock_input(true)
	_kingdom_trail_view.visible = true
	_kingdom_trail_view.apply_safe_area(get_viewport())
	var celeb := _last_completed_for_map
	_last_completed_for_map = -1
	_kingdom_trail_view.open_with_state(kingdom_filter, focus_level, celeb)
	screen_changed.emit(current_screen)


func _on_map_level_preview(level_index: int) -> void:
	_modals.show_map_level_preview(level_index, func(chosen_idx: int) -> void:
		if _gm != null and int(_gm.call("get_hearts")) <= 0:
			_modals.show_lives_modal()
			return
		_launched_from_map = true
		start_level(chosen_idx)
	)


func _on_map_treasure_claim(treasure_id: String, origin_pos: Vector2) -> void:
	if _gm == null:
		return
	var tr_spec: Dictionary = MapCatalog.get_treasure_by_id(treasure_id)
	if tr_spec.is_empty():
		return
	if bool(_gm.call("is_treasure_claimed", treasure_id)):
		_modals.show_toast("%s already opened!" % str(tr_spec["title"]))
		return
	if not bool(_gm.call("can_claim_treasure", treasure_id)):
		_modals.show_toast("Clear Level %d to unlock %s!" % [int(tr_spec["level_num"]), str(tr_spec["title"])])
		return
	var res: Dictionary = _gm.call("claim_map_treasure", treasure_id)
	if bool(res.get("ok", false)):
		if _am != null:
			_am.call("play_sfx", "coin")
		if _fx_overlay != null:
			_fx_overlay.spawn_coin_fly(origin_pos, Vector2(get_viewport().get_visible_rect().size.x - 60.0, 44.0), 6)
		var reward_desc := "+%d Coins" % int(tr_spec["coins"])
		if str(tr_spec.get("booster", "")) != "" and int(tr_spec.get("booster_amount", 0)) > 0:
			reward_desc += " & +%d %s" % [int(tr_spec["booster_amount"]), str(tr_spec["booster"]).capitalize()]
		_modals.show_toast("%s: %s!" % [str(tr_spec["title"]), reward_desc])
		if _kingdom_trail_view != null and _kingdom_trail_view.visible:
			_kingdom_trail_view.refresh()


func start_level(index: int, clear_saved_attempt: bool = true) -> void:
	current_screen = "game"
	_level_active = true
	_win_flow_busy = false
	_quit_busy = false
	if clear_saved_attempt and _gm != null:
		_gm.call("clear_in_progress_board")
	_modals.close_all()
	_splash_view.visible = false
	_home_view.visible = false
	if _kingdom_trail_view != null:
		_kingdom_trail_view.visible = false
	_game_hud.visible = not _ark_ui_active
	if _ark_ui_active:
		_ensure_ark_gameplay_ui()
		if _ark_hud != null:
			_ark_hud.visible = true
			_ark_hud.set_suppress_rescue_pod(_onboarding_mode and index == 0)
	_board_layer.visible = true
	if _star_mat != null:
		_star_mat.set_shader_parameter("scene_dim", 0.24)
	if _ember_env != null and _ember_env.is_active():
		_ember_env.set_scene_mode("game")
	if _fire_env != null and _fire_env.is_active():
		_fire_env.set_scene_mode("game")
	if _ice_env != null and _ice_env.is_active():
		_ice_env.set_scene_mode("game")

	if _gm != null:
		var expected_tid: String = str(_gm.call("get_selected_theme"))
		var expected_pid: String = WordObjectProfile.profile_id_for_theme(expected_tid)
		var am_chk := get_node_or_null("/root/AudioManager")
		var audio_mismatch := am_chk != null and str(am_chk.call("get_sound_profile")) != expected_pid
		if WordObjectProfile.get_active_theme_id() != expected_tid or WordObjectProfile.get_active_profile_id() != expected_pid or BubbleEntity.active_profile_id != expected_pid or audio_mismatch:
			_apply_theme(expected_tid)

	if _ark_ui_active and _ark_hud != null:
		_ark_hud.apply_safe_area(get_viewport())
		if _level_session != null:
			_level_session.start_session(index)
		_board_controller.configure_bounds(_ark_hud.get_board_play_rect())
		_board_controller.start_level(index)
		if _level_session != null:
			if clear_saved_attempt:
				_level_session.apply_companion_start_perks()
			_level_session.sync_from_board(_board_controller.board)
		_board_controller.configure_bounds(_ark_hud.get_board_play_rect())
	else:
		_game_hud.apply_safe_area(get_viewport())
		var lvl_pre: Dictionary = LevelRepository.get_level(index)
		_game_hud._update_rescue_objective({"rescue": lvl_pre.get("rescue", {})})
		_board_controller.configure_bounds(_game_hud.get_board_play_rect())
		_board_controller.start_level(index)
		_board_controller.configure_bounds(_game_hud.get_board_play_rect())
	_board_controller.lock_input(false)
	_game_hud.update_economy()
	var is_onb_l1 := _onboarding_mode and index == 0
	if _tutorial_controller != null:
		_tutorial_controller.set_onboarding_mode(is_onb_l1)
		_tutorial_controller.start_for_level(_board_controller.board)
	_sync_onboarding_rescue_pod(is_onb_l1, _board_controller.board)

	var level: Dictionary = LevelRepository.get_level(index)
	var tut_tag: String = str(level.get("mechanic_intro", ""))
	if tut_tag == "":
		tut_tag = str(level.get("tutorial_id", ""))
	if tut_tag in ["subcategories", "frozen", "locked", "hidden", "scrambled"]:
		if _gm != null and not bool(_gm.call("is_tutorial_seen", tut_tag)):
			_gm.call("mark_tutorial_seen", tut_tag)
			if _ark_ui_active and _ark_hud != null:
				_ark_hud.show_mechanic_callout(tut_tag)
			else:
				_modals.show_mechanic_intro_modal(tut_tag)

	screen_changed.emit(current_screen)
	if _curtain != null:
		if _curtain_tween != null and _curtain_tween.is_valid():
			_curtain_tween.kill()
		_curtain.color.a = 0.85
		_curtain_tween = create_tween()
		_curtain_tween.tween_property(_curtain, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_home_play_pressed() -> void:
	if _gm == null:
		start_level(0)
		return
	if int(_gm.call("get_hearts")) <= 0:
		_modals.show_lives_modal()
		return
	start_level(int(_gm.call("get_current_level_index")))


func _on_leaderboard_pressed() -> void:
	var lvl: int = int(_gm.call("get_current_level_number")) if _gm != null else 1
	if lvl < 21:
		_modals.show_center_notice(tr("Reach level 21 to unlock\nLeaderboard"))
	else:
		_modals.show_profile_modal()


func _on_in_game_settings() -> void:
	if _win_flow_busy:
		return
	_modals.show_in_game_settings(
		func() -> void: _modals.show_themes_modal(),
		func() -> void:
			_modals.show_quit_confirm_modal(
				func() -> void: _quit_current_level(),
				func() -> void: pass
			)
	)


func _quit_current_level() -> void:
	if _quit_busy:
		return
	_quit_busy = true
	if _gm != null:
		_gm.call("spend_heart")
	if _am != null:
		_am.call("play_sfx", "fail")
	var cur_idx: int = _board_controller.level_index
	_modals.show_level_failed_modal(
		func() -> void:
			_quit_busy = false
			if _gm != null and int(_gm.call("get_hearts")) <= 0:
				show_home()
				_modals.show_lives_modal()
			else:
				start_level(cur_idx),
		func() -> void:
			_quit_busy = false
			show_home(),
		cur_idx + 1
	)


func _on_booster_pressed(kind: String) -> void:
	if _win_flow_busy or current_screen != "game":
		return
	if _gm == null:
		return
	if kind == "hammer" and _board_controller.is_hammer_targeting():
		_board_controller.cancel_hammer_targeting(true)
		if _am != null:
			_am.call("play_ui", "click")
		return
	if _board_controller.is_hammer_targeting():
		_board_controller.cancel_hammer_targeting(true)
	var disp_name: String = str(LevelSession.BOOSTER_DISPLAY_NAMES.get(kind, kind.capitalize())) if _ark_ui_active else kind.capitalize()
	var using_wind: bool = _ark_ui_active and _level_session != null and _level_session.has_fair_winds_booster(kind)
	var using_companion: bool = _ark_ui_active and _level_session != null and kind == "lightbulb" and _level_session.has_free_companion_lantern()
	if not using_wind and not using_companion and not bool(_gm.call("is_booster_unlocked", kind)):
		if _am != null:
			_am.call("play_ui", "ui_disabled")
		var req := 3 if kind == "link" else (5 if kind == "lightbulb" else (8 if kind == "compass" else 9))
		_modals.show_toast("%s unlocks after Level %d!" % [disp_name, req - 1])
		return

	var has_charge: bool = using_wind or using_companion or int(_gm.call("get_booster_charges", kind)) > 0
	if _ark_ui_active and not has_charge:
		var router_sup := get_node_or_null("/root/SceneRouter")
		if router_sup != null:
			router_sup.call("open_sheet", SUPPLIES_SHEET_SCENE, {
				"realm": _level_session.realm if _level_session != null else "ocean",
				"focus_booster": kind,
				"instant": DisplayServer.get_name() == "headless",
			})
			return
	var booster_cost: int = EconomyService.get_booster_price()
	if not has_charge and int(_gm.call("get_coins")) < booster_cost:
		_modals.show_shop_modal()
		return

	if kind == "hammer":
		if _board_controller.enter_hammer_targeting():
			if _am != null:
				_am.call("play_ui", "click")
			return
		if _am != null:
			_am.call("play_ui", "ui_disabled")
		_modals.show_toast("No eligible single words for %s right now!" % disp_name)
		return

	var executed := false
	match kind:
		"link":
			executed = await _board_controller.execute_booster_link()
		"lightbulb":
			executed = _board_controller.execute_booster_lightbulb()
		"compass":
			executed = await _board_controller.execute_booster_compass()

	if not executed:
		if _am != null:
			_am.call("play_ui", "ui_disabled")
		_modals.show_toast("No matching move available for %s right now!" % disp_name)
		return

	if using_wind and _level_session != null:
		_level_session.consume_fair_winds_booster(kind)
	elif using_companion and _level_session != null:
		_level_session.consume_free_companion_lantern()
	elif has_charge:
		_gm.call("consume_booster", kind)
	else:
		_gm.call("buy_and_consume_booster", kind)
	_game_hud.update_economy()


func _on_special_bubble_pressed() -> void:
	if not _ark_ui_active or _level_session == null or _win_flow_busy or current_screen != "game":
		return
	var spec_kind := _level_session.special_bubble_kind
	if spec_kind == "":
		return
	var res: Dictionary = await _level_session.use_special_bubble()
	if bool(res.get("applied", false)):
		if _am != null:
			_am.call("play_sfx", "booster")
	else:
		if _am != null:
			_am.call("play_ui", "ui_disabled")
		var meta := SpecialBubbleSystem.get_special_meta(spec_kind)
		_modals.show_toast(tr("%s has no target right now!") % tr(str(meta.get("title", "Special"))))


func _on_hammer_targeting_changed(active: bool) -> void:
	if _ark_ui_active and _ark_hud != null:
		_ark_hud.set_booster_selected("hammer" if active else "")
		_ark_hud.set_hammer_targeting(active)
	if _game_hud != null:
		_game_hud.set_booster_selected("hammer" if active else "")
		_game_hud.set_hammer_targeting(active)


func _on_hammer_target_confirmed(_bubble_id: int) -> void:
	if _gm == null:
		return
	if int(_gm.call("get_booster_charges", "hammer")) > 0:
		_gm.call("consume_booster", "hammer")
	else:
		_gm.call("buy_and_consume_booster", "hammer")
	if _game_hud != null:
		_game_hud.update_economy()


func _on_hammer_target_rejected(reason: String) -> void:
	if _modals != null and reason != "":
		_modals.show_toast(reason)


func resume_saved_attempt(level_index: int) -> bool:
	if _gm == null:
		return false
	var snap: Dictionary = _gm.call("get_in_progress_board", level_index + 1)
	if snap.is_empty():
		return false
	start_level(level_index, false)
	if _board_controller.restore_board_snapshot(snap):
		if _ark_ui_active and _level_session != null:
			var meta: Variant = snap.get("ark_session_meta", {})
			if meta is Dictionary:
				_level_session.restore_session_meta(meta as Dictionary)
			_level_session.sync_from_board(_board_controller.board)
		if _tutorial_controller != null:
			_tutorial_controller.start_for_level(_board_controller.board)
		return true
	return false


func _on_chain_lock_rejected(remaining: int) -> void:
	var rem: int = maxi(remaining, 1)
	var suffix := "y" if rem == 1 else "ies"
	_modals.show_toast("Complete %d more categor%s to unlock." % [rem, suffix])


func _on_chain_lock_unlocked(_bubble_id: int) -> void:
	if _board_controller != null and str(_board_controller.board.get("tutorial_id", "")) == "chain_lock":
		if _gm != null:
			_gm.call("mark_tutorial_seen", "chain_lock")
		if _tutorial_controller != null:
			if _ark_ui_active and _ark_hud != null:
				_ark_hud.set_tutorial_banner(true, tr("Chain Broken!"), tr("Now merge the unlocked category!"))
			elif _game_hud != null:
				_game_hud.set_tutorial_banner(true, "Chain Broken!", "Now merge the unlocked category!")


func _on_rescue_merge_rejected(remaining: int) -> void:
	var rem: int = maxi(remaining, 1)
	var suffix := "y" if rem == 1 else "ies"
	_modals.show_toast("Complete %d more categor%s to rescue me!" % [rem, suffix])


func _on_animal_rescued(_target_id: String, _mascot_id: String, mascot_name: String) -> void:
	_modals.show_toast("%s Rescued!" % mascot_name)
	if _board_controller != null and str(_board_controller.board.get("tutorial_id", "")) == "rescue_intro":
		if _gm != null:
			_gm.call("mark_tutorial_seen", "rescue_intro")
		if _tutorial_controller != null and int(_board_controller.board.get("cleared", 0)) < int(_board_controller.board.get("goal", 1)):
			if _ark_ui_active and _ark_hud != null:
				_ark_hud.set_tutorial_banner(true, tr("Animal Rescued!"), tr("Complete the remaining category to finish!"))
			elif _game_hud != null:
				_game_hud.set_tutorial_banner(true, "Animal Rescued!", "Complete the remaining category to finish!")


func _on_capsule_merge_rejected(remaining: int) -> void:
	var rem: int = maxi(remaining, 1)
	var suffix := "y" if rem == 1 else "ies"
	_modals.show_toast("Complete %d more categor%s to open this capsule!" % [rem, suffix])


func _on_capsule_opened(_capsule_id: String, word_count: int) -> void:
	_modals.show_toast("Capsule Opened! +%d Hidden Words" % word_count)
	if _board_controller != null and str(_board_controller.board.get("tutorial_id", "")) == "capsule_intro":
		if _gm != null:
			_gm.call("mark_tutorial_seen", "capsule_intro")
		if _tutorial_controller != null and int(_board_controller.board.get("cleared", 0)) < int(_board_controller.board.get("goal", 1)):
			if _ark_ui_active and _ark_hud != null:
				_ark_hud.set_tutorial_banner(true, tr("Capsule Opened!"), tr("Match the released hidden words to complete the level!"))
			elif _game_hud != null:
				_game_hud.set_tutorial_banner(true, "Capsule Opened!", "Match the released hidden words to complete the level!")


func _on_board_changed(b: Dictionary) -> void:
	if _game_hud != null:
		_game_hud.update_board(b)
	if _rescue_pod_overlay != null and is_instance_valid(_rescue_pod_overlay) and _rescue_pod_overlay.visible:
		var goal := maxi(int(b.get("goal", 2)), 1)
		var cleared := int(b.get("displayed_pops", b.get("cleared", 0)))
		_rescue_pod_overlay.call("set_remaining", maxi(goal - cleared, 0))


func _sync_onboarding_rescue_pod(active: bool, board: Dictionary) -> void:
	if not active:
		if _rescue_pod_overlay != null and is_instance_valid(_rescue_pod_overlay):
			_rescue_pod_overlay.visible = false
		return
	if _rescue_pod_overlay == null or not is_instance_valid(_rescue_pod_overlay):
		if ResourceLoader.exists(RESCUE_POD_SCENE):
			var packed := load(RESCUE_POD_SCENE) as PackedScene
			if packed != null:
				_rescue_pod_overlay = packed.instantiate() as Control
				_ui_layer.add_child(_rescue_pod_overlay)
	if _rescue_pod_overlay != null:
		_rescue_pod_overlay.visible = true
		var goal := maxi(int(board.get("goal", 2)), 1)
		var cleared := int(board.get("displayed_pops", board.get("cleared", 0)))
		_rescue_pod_overlay.call("set_remaining", maxi(goal - cleared, 0))


func _on_streak_reward(bonus: int) -> void:
	var start_pos := Vector2(get_viewport().get_visible_rect().size.x - 76.0, 96.0)
	var end_pos: Vector2 = _ark_hud.get_moves_anchor() if (_ark_ui_active and _ark_hud != null) else _game_hud.get_moves_anchor()
	_fx_overlay.spawn_streak_fly(start_pos, end_pos, bonus)


func _reset_fair_winds_on_loss_or_quit() -> void:
	if _gm == null:
		return
	var st_var: Variant = _gm.get("state")
	if st_var is Dictionary:
		var st := st_var as Dictionary
		var lvl_n := (_board_controller.level_index + 1) if _board_controller != null else 0
		FairWindsSystem.record_loss_or_quit(st, lvl_n)
		_gm.call("flush_save")


func _open_pause_sheet(from_background: bool) -> void:
	if not _ark_ui_active or not _level_active or _win_flow_busy:
		return
	var router := get_node_or_null("/root/SceneRouter")
	if router == null:
		return
	if _active_pause_sheet != null and is_instance_valid(_active_pause_sheet):
		return
	if _level_session != null:
		_level_session.pause()
	var realm_s := _level_session.realm if _level_session != null else "ocean"
	var lvl_n := _level_session.level_num if _level_session != null else (_board_controller.level_index + 1)
	var sheet := router.call("open_sheet", PAUSE_SHEET_SCENE, {
		"instant": from_background or DisplayServer.get_name() == "headless",
		"realm": realm_s,
		"level_num": lvl_n,
	}) as Control
	_active_pause_sheet = sheet
	if sheet != null:
		var resume_cb := func() -> void:
			_active_pause_sheet = null
			if _level_session != null and _level_session.is_paused:
				_level_session.resume()
		sheet.connect("resumed", resume_cb)
		sheet.connect("dismissed", resume_cb)
		sheet.connect("restart_requested", func() -> void:
			_active_pause_sheet = null
			_reset_fair_winds_on_loss_or_quit()
			if _gm != null and _play_mode != "daily":
				_gm.call("spend_heart")
			if _gm != null and _play_mode != "daily" and int(_gm.call("get_hearts")) <= 0:
				_exit_embedded_router(_router_return_tab)
				router.call("open_sheet", HEARTS_SHEET_SCENE, {"realm": realm_s})
			else:
				start_level(_board_controller.level_index)
		)
		sheet.connect("leave_requested", func() -> void:
			_active_pause_sheet = null
			_reset_fair_winds_on_loss_or_quit()
			if _gm != null:
				if _play_mode != "daily":
					_gm.call("spend_heart")
				_gm.call("clear_in_progress_board")
			_level_active = false
			_exit_embedded_router(_router_return_tab)
		)


func _open_level_failed_sheet() -> void:
	var router := get_node_or_null("/root/SceneRouter")
	if router == null:
		_exit_embedded_router(_router_return_tab)
		return
	var realm_s := _level_session.realm if _level_session != null else "ocean"
	var lvl_n := _level_session.level_num if _level_session != null else (_board_controller.level_index + 1)
	var mascot_id := _level_session.territory_mascot_id if _level_session != null else MascotCatalog.DEFAULT_MASCOT_ID
	if _level_session != null:
		_level_session.notify_level_lost()
	var fail_sheet := router.call("open_sheet", LEVEL_FAILED_SHEET_SCENE, {
		"instant": DisplayServer.get_name() == "headless",
		"realm": realm_s,
		"level_num": lvl_n,
		"mascot_id": mascot_id,
	}) as Control
	if fail_sheet != null:
		fail_sheet.connect("retry_pressed", func() -> void:
			router.call("close_sheet", true)
			if _gm != null and int(_gm.call("get_hearts")) <= 0:
				_exit_embedded_router(_router_return_tab)
				router.call("open_sheet", HEARTS_SHEET_SCENE, {"realm": realm_s})
			else:
				start_level(_board_controller.level_index)
		)
		fail_sheet.connect("voyage_pressed", func() -> void:
			router.call("close_sheet", true)
			_level_active = false
			_exit_embedded_router(_router_return_tab)
		)


func _on_level_failed() -> void:
	if not _level_active or _win_flow_busy:
		return
	if _am != null:
		_am.call("play_sfx", "fail")
	if _ark_ui_active and _level_session != null:
		var router := get_node_or_null("/root/SceneRouter")
		if router != null:
			var info := _level_session.trigger_out_of_moves()
			info["instant"] = DisplayServer.get_name() == "headless"
			var oom_sheet := router.call("open_sheet", OUT_OF_MOVES_SHEET_SCENE, info) as Control
			if oom_sheet != null:
				oom_sheet.connect("continue_coins_pressed", func() -> void:
					var res := _level_session.purchase_continue()
					if bool(res.get("ok", false)):
						router.call("close_sheet", true)
						_board_controller.lock_input(false)
				)
				oom_sheet.connect("second_wind_pressed", func() -> void:
					var res := _level_session.use_second_wind()
					if bool(res.get("ok", false)):
						router.call("close_sheet", true)
						_board_controller.lock_input(false)
				)
				oom_sheet.connect("retry_pressed", func() -> void:
					router.call("close_sheet", true)
					_reset_fair_winds_on_loss_or_quit()
					if _gm != null:
						if _play_mode != "daily":
							_gm.call("spend_heart")
						_gm.call("clear_in_progress_board")
					if _gm != null and _play_mode != "daily" and int(_gm.call("get_hearts")) <= 0:
						_level_active = false
						_exit_embedded_router(_router_return_tab)
						router.call("open_sheet", HEARTS_SHEET_SCENE, {"realm": _level_session.realm})
					else:
						start_level(_board_controller.level_index)
				)
				oom_sheet.connect("leave_pressed", func() -> void:
					router.call("close_sheet", true)
					_reset_fair_winds_on_loss_or_quit()
					if _gm != null:
						if _play_mode != "daily":
							_gm.call("spend_heart")
						_gm.call("clear_in_progress_board")
					_open_level_failed_sheet()
				)
			return
	_modals.show_out_of_moves_modal(
		func(extra_moves: int) -> void:
			_board_controller.revive_with_moves(extra_moves)
			_game_hud.update_economy(),
		func() -> void:
			_modals.close_top()
			_modals.show_quit_confirm_modal(
				func() -> void:
					if _gm != null:
						_gm.call("spend_heart")
					_modals.show_level_failed_modal(
						func() -> void:
							if _gm != null and int(_gm.call("get_hearts")) <= 0:
								show_home()
								_modals.show_lives_modal()
							else:
								start_level(_board_controller.level_index),
						func() -> void:
							show_home(),
						_board_controller.level_index + 1
					),
				func() -> void:
					_on_level_failed()
			)
	)


func _on_level_won(coin_reward: int) -> void:
	if not _level_active or _win_flow_busy:
		return
	_win_flow_busy = true
	if _gm != null:
		_gm.call("clear_in_progress_board")
	_board_controller.lock_input(true)
	if _tutorial_controller != null:
		_tutorial_controller.stop_and_reset()
	if _am != null:
		_am.call("play_sfx", "win")

	var lvl_idx: int = _board_controller.level_index
	var lvl_num: int = lvl_idx + 1
	_last_completed_for_map = lvl_num
	_launched_from_map = false
	var win_metrics: Dictionary = StarRatingScript.evaluate_board_win(_board_controller.board)
	var win_res: Dictionary = {}
	if _play_mode == "campaign" and _gm != null:
		win_res = _gm.call("complete_level", lvl_idx, coin_reward, win_metrics)
	else:
		win_res = {
			"coin_reward": coin_reward,
			"unlocked_booster": {},
			"completed_count": int(_gm.call("get_completed_count")) if _gm != null else lvl_num,
			"stars": int(win_metrics["stars"]),
			"moves_remaining": int(win_metrics["moves_remaining"]),
		}

	if _embedded_router and _onboarding_mode and lvl_idx == 0:
		_sync_onboarding_rescue_pod(false, {})
		var cat_titles: Array = []
		var sets_dict: Variant = _board_controller.board.get("sets", {})
		if sets_dict is Dictionary:
			for sid in (sets_dict as Dictionary).keys():
				var st_title := str(((sets_dict as Dictionary)[sid] as Dictionary).get("title", ""))
				if st_title != "" and not cat_titles.has(st_title):
					cat_titles.append(st_title)
		_level_active = false
		_modals.close_all()
		var router := get_node_or_null("/root/SceneRouter")
		if router != null:
			router.call("replace", FIRST_RESCUE_CARD_SCENE, {
				"completed_categories": cat_titles,
				"coin_reward": int(win_res.get("coin_reward", coin_reward)),
			}, "tide_wipe", "ocean")
		return

	if _ark_ui_active and _level_session != null:
		var join_res: Dictionary = {}
		var rank_res: Dictionary = {}
		var ach_res: Array[Dictionary] = []
		var daily_res: Dictionary = {}
		var fest_res: Dictionary = {}
		if _gm != null:
			var st_win_v: Variant = _gm.get("state")
			if st_win_v is Dictionary:
				var st_win := st_win_v as Dictionary
				var sets_v: Variant = _board_controller.board.get("sets", [])
				if sets_v is Array:
					for s_entry in (sets_v as Array):
						if s_entry is Dictionary:
							var sd := s_entry as Dictionary
							WordJournalService.record_discovered_card(st_win, str(sd.get("title", "")), Array(sd.get("words", [])), _level_session.realm, lvl_num)
				var next_fw := FairWindsSystem.record_win(st_win, lvl_num)
				_level_session.fair_winds_streak = next_fw
				ComboSystem.record_combo_stats(st_win, _level_session.combo_system.best_multiplier, _level_session.combo_bonus_coins)
				if _play_mode == "campaign":
					join_res = RosterService.try_welcome_territory_friend(st_win, lvl_num)
				elif _play_mode == "daily":
					daily_res = DailyRescueService.record_completion(st_win, str(_play_params.get("daily_date", "")))
				rank_res = VoyageRankService.update_rank(st_win)
		var summary := _level_session.compute_win_summary(win_res, win_metrics)
		if _play_mode == "daily" and bool(daily_res.get("ok", false)):
			var d_coins := int(daily_res.get("reward_coins", 100))
			summary["total_coins"] = maxi(d_coins, int(summary.get("total_coins", d_coins)))
			summary["daily_res"] = daily_res
		elif _play_mode == "festival" and _gm != null and _gm.get("state") is Dictionary:
			fest_res = FestivalService.record_stage_completion(
				_gm.get("state") as Dictionary,
				int(_play_params.get("festival_year", 2026)),
				int(_play_params.get("festival_week", 1)),
				int(_play_params.get("festival_stage", 0)),
				int(summary.get("total_coins", coin_reward))
			)
			if bool(fest_res.get("ok", false)):
				summary["total_coins"] = int(fest_res.get("reward_coins", summary.get("total_coins", coin_reward)))
				summary["festival_res"] = fest_res
		var total_c := int(summary.get("total_coins", coin_reward))
		if _gm != null:
			_gm.call("add_coins", total_c)
			var st_ach_v: Variant = _gm.get("state")
			if st_ach_v is Dictionary:
				ach_res = AchievementsService.evaluate(st_ach_v as Dictionary, {
					"type": "level_won",
					"level_num": lvl_num,
					"stars": int(win_metrics.get("stars", 3)),
					"combo": _level_session.combo_system.best_multiplier,
					"name_it_hits": _level_session.name_it_hits,
				})
				_gm.call("flush_save")
		summary["joined_friend"] = join_res
		summary["rank_up"] = rank_res
		summary["unlocked_achievements"] = ach_res
		_level_session.notify_level_won(summary)
		_level_active = false
		_modals.close_all()
		var router2 := get_node_or_null("/root/SceneRouter")
		if router2 != null:
			var trans := "none" if DisplayServer.get_name() == "headless" else "tide_wipe"
			router2.call("replace", RESCUE_CARD_SCREEN_SCENE, {
				"summary": summary,
				"return_tab": _router_return_tab,
				"animate": true,
			}, trans, str(summary.get("realm", "ocean")))
		return

	var show_win := func() -> void:
		_modals.show_perfect_win_modal(lvl_num, win_res, func(from_pos: Vector2) -> void:
			var amt: int = int(win_res.get("coin_reward", 50))
			if _gm != null:
				_gm.call("add_coins", amt)
			if _am != null:
				_am.call("play_sfx", "coin")
			var target_pos: Vector2 = _game_hud.get_coins_anchor()
			_fx_overlay.spawn_coin_fly(from_pos, target_pos, 6)
			await get_tree().create_timer(0.45).timeout
			if not is_instance_valid(self):
				return
			var unlocked_theme: Dictionary = win_res.get("unlocked_theme", {})
			var continue_after_win := func() -> void:
				if not is_instance_valid(self):
					return
				_launched_from_map = false
				if _embedded_router:
					_exit_embedded_router(_router_return_tab)
				else:
					show_kingdom_trail("all", lvl_num)
			if not unlocked_theme.is_empty():
				var tk: String = str(unlocked_theme.get("kingdom", "ocean"))
				var prev_k: String = ParticleManager.active_kingdom
				ParticleManager.set_active_kingdom(tk)
				_fx_overlay.spawn_bubble_fountain(get_viewport().get_visible_rect().size * Vector2(0.5, 0.42), 28)
				ParticleManager.set_active_kingdom(prev_k)
				_modals.show_theme_unlock_modal(unlocked_theme, func() -> void:
					continue_after_win.call()
				)
			else:
				continue_after_win.call()
		)

	var unlocked_booster: Dictionary = win_res.get("unlocked_booster", {})
	if not unlocked_booster.is_empty():
		if _am != null:
			_am.call("play_sfx", "booster_unlock")
		_modals.show_reward_unlock_modal(unlocked_booster, func() -> void:
			show_win.call()
		)
	else:
		show_win.call()


func _exit_embedded_router(_return_tab: int) -> void:
	if _level_active and not _win_flow_busy and _gm != null and _board_controller != null and not _board_controller.board.is_empty():
		if str(_board_controller.board.get("status", "")) == "playing":
			_gm.call("save_in_progress_board", _board_controller.export_board_snapshot())
	_level_active = false
	_modals.close_all()
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("pop", "tide_wipe")
