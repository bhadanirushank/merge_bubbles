extends Node

## UI and combo audio facade over the locked AudioManager buses and streams.

const COMBO_SEMITONE_CAP := 8
const COMBO_STREAM_PATH := "res://assets/audio/bubble_merge.wav"

var _combo_player: AudioStreamPlayer = null
var _combo_stream: AudioStream = null
var _last_combo_pitch: float = 1.0


func _ready() -> void:
	_combo_player = AudioStreamPlayer.new()
	_combo_player.name = "ComboStepPlayer"
	_combo_player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(_combo_player)


func _is_sfx_enabled() -> bool:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("get_setting"):
		return bool(gm.call("get_setting", "sfx", true))
	return true


func play_ui(key: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_ui"):
		am.call("play_ui", key)


func play_sfx(key: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", key)


func play_combo_step(combo_level: int) -> float:
	var step := clampi(combo_level - 1, 0, COMBO_SEMITONE_CAP)
	var pitch := pow(2.0, float(step) / 12.0)
	_last_combo_pitch = pitch
	if not _is_sfx_enabled() or _combo_player == null:
		return pitch
	if _combo_stream == null and ResourceLoader.exists(COMBO_STREAM_PATH):
		_combo_stream = load(COMBO_STREAM_PATH) as AudioStream
	if _combo_stream != null:
		_combo_player.stream = _combo_stream
		_combo_player.pitch_scale = pitch
		_combo_player.volume_db = -2.0
		_combo_player.play()
	return pitch


func get_last_combo_pitch() -> float:
	return _last_combo_pitch


func play_realm_merge(realm: String) -> void:
	var r := realm.to_lower()
	match r:
		"fire":
			play_sfx("stone_merge_1")
		"ice":
			play_sfx("ice_merge_1")
		"heaven":
			play_sfx("cloud_merge_1")
		_:
			play_sfx("merge")
