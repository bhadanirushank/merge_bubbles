extends Control

## Phase 4 onboarding entry screen shown after splash -> loader on fresh saves.
## Hosts Beat 1 OnboardingStorm and routes directly to Level 1 tutorial with
## Rescue Pod overlay on Begin Rescue or Skip (after 1.5s).

const STORM_SCENE := preload("res://ark/ui/screens/onboarding/onboarding_storm.tscn")
const GAMEPLAY_SCENE := "res://scenes/main.tscn"

var _storm: Control = null


func _ready() -> void:
	OnboardingService.register_translations()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mount_storm()


func _mount_storm() -> void:
	if _storm != null and is_instance_valid(_storm):
		return
	_storm = STORM_SCENE.instantiate() as Control
	_storm.name = "OnboardingStorm"
	_storm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_storm)
	if _storm.has_signal("begin_rescue_requested"):
		_storm.connect("begin_rescue_requested", Callable(self, "_launch_level_1_tutorial"))
	if _storm.has_signal("skip_requested"):
		_storm.connect("skip_requested", Callable(self, "_launch_level_1_tutorial"))


func _launch_level_1_tutorial() -> void:
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("replace", GAMEPLAY_SCENE, {
			"embedded_router": true,
			"level_index": 0,
			"return_tab": 0,
			"onboarding_mode": true,
		}, "tide_wipe", "ocean")


func set_debug_safe_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	_mount_storm()
	if _storm != null and _storm.has_method("set_debug_safe_insets"):
		_storm.call("set_debug_safe_insets", top_px, bottom_px, left_px, right_px)


func set_viewport_size_override(vp_size: Vector2) -> void:
	_mount_storm()
	if _storm != null and _storm.has_method("set_viewport_size_override"):
		_storm.call("set_viewport_size_override", vp_size)


func reveal_skip_for_capture() -> void:
	_mount_storm()
	if _storm != null and _storm.has_method("reveal_skip_for_capture"):
		_storm.call("reveal_skip_for_capture")


func on_enter(params: Dictionary) -> void:
	OnboardingService.register_translations()
	_mount_storm()
	if _storm != null and _storm.has_method("on_enter"):
		_storm.call("on_enter", params)


func on_exit() -> void:
	if _storm != null and _storm.has_method("on_exit"):
		_storm.call("on_exit")


func on_resume() -> void:
	if _storm != null and _storm.has_method("on_resume"):
		_storm.call("on_resume")
