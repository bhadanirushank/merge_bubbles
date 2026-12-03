extends Node

## Bus-routed, polyphonic audio manager with pitch variation and runtime mute toggles.

const STREAMS := {
	"music": "res://assets/audio/ambient_cosmos.wav",
	"grab": "res://assets/audio/bubble_grab.wav",
	"merge": "res://assets/audio/bubble_merge.wav",
	"pop": "res://assets/audio/category_pop.wav",
	"error": "res://assets/audio/merge_error.wav",
	"streak": "res://assets/audio/streak_bonus.wav",
	"win": "res://assets/audio/level_win.wav",
	"fail": "res://assets/audio/level_fail.wav",
	"coin": "res://assets/audio/coin_clink.wav",
	"booster": "res://assets/audio/booster_activate.wav",
	"click": "res://assets/audio/ui_click.wav",
	"wave": "res://assets/audio/wave_drop.wav",
}

var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer
var _cache: Dictionary = {}
var _music_enabled := true
var _sfx_enabled := true


func _ready() -> void:
	_ensure_buses()
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.volume_db = -8.0
	add_child(_music_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = &"SFX"
	_sfx_player.max_polyphony = 8
	_sfx_player.volume_db = -3.0
	add_child(_sfx_player)

	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = &"UI"
	_ui_player.max_polyphony = 4
	_ui_player.volume_db = -4.0
	add_child(_ui_player)

	_preload_streams()


func _ensure_buses() -> void:
	for bus_name in [&"Music", &"SFX", &"UI"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")


func _preload_streams() -> void:
	for key in STREAMS.keys():
		var path: String = str(STREAMS[key])
		if ResourceLoader.exists(path):
			var stream: Resource = load(path)
			if key == "music" and stream is AudioStreamWAV:
				var wav := stream as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(wav.get_length() * wav.mix_rate)
			_cache[key] = stream


func apply_settings(music_on: bool, sfx_on: bool) -> void:
	_music_enabled = music_on
	_sfx_enabled = sfx_on
	var m_idx: int = AudioServer.get_bus_index(&"Music")
	if m_idx != -1:
		AudioServer.set_bus_mute(m_idx, not music_on)
	var s_idx: int = AudioServer.get_bus_index(&"SFX")
	if s_idx != -1:
		AudioServer.set_bus_mute(s_idx, not sfx_on)
	var u_idx: int = AudioServer.get_bus_index(&"UI")
	if u_idx != -1:
		AudioServer.set_bus_mute(u_idx, not sfx_on)
	if music_on and not _music_player.playing:
		start_music()


func start_music() -> void:
	if not _music_enabled:
		return
	var stream: AudioStream = _cache.get("music")
	if stream == null:
		return
	if _music_player.stream != stream:
		_music_player.stream = stream
	if not _music_player.playing:
		_music_player.play()


func play_sfx(key: String, pitch: float = 1.0) -> void:
	if not _sfx_enabled:
		return
	var stream: AudioStream = _cache.get(key)
	if stream == null:
		return
	_sfx_player.stream = stream
	_sfx_player.pitch_scale = clampf(pitch, 0.7, 1.5)
	_sfx_player.play()


func play_merge_streak(streak_step: int) -> void:
	# Subtle ascending pentatonic step per consecutive merge
	var scale_factors: Array[float] = [1.0, 1.122, 1.260, 1.498, 1.682]
	var idx: int = clampi(streak_step - 1, 0, scale_factors.size() - 1)
	play_sfx("merge", scale_factors[idx])


func play_ui(key: String = "click") -> void:
	if not _sfx_enabled:
		return
	var stream: AudioStream = _cache.get(key)
	if stream == null:
		return
	_ui_player.stream = stream
	_ui_player.pitch_scale = randf_range(0.97, 1.03)
	_ui_player.play()
