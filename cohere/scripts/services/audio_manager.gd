extends Node

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_UI := &"UI"

const SFX_POOL_SIZE := 10
const UI_POOL_SIZE := 4
const DEFAULT_COOLDOWN_MS := 35

const STREAMS := {
	"music": "res://assets/audio/ambient_cosmos.wav",
	"grab": "res://assets/audio/bubble_grab.wav",
	"hover": "res://assets/audio/bubble_hover.wav",
	"deselect": "res://assets/audio/bubble_deselect.wav",
	"merge": "res://assets/audio/bubble_merge.wav",
	"partial_green": "res://assets/audio/bubble_partial_green.wav",
	"error": "res://assets/audio/merge_error.wav",
	"pop": "res://assets/audio/category_pop.wav",
	"subcat_transform": "res://assets/audio/subcat_transform.wav",
	"wave": "res://assets/audio/wave_drop.wav",
	"streak": "res://assets/audio/streak_bonus.wav",
	"low_moves": "res://assets/audio/low_moves.wav",
	"coin": "res://assets/audio/coin_clink.wav",
	"booster": "res://assets/audio/booster_activate.wav",
	"booster_unlock": "res://assets/audio/booster_unlock.wav",
	"win": "res://assets/audio/level_win.wav",
	"fail": "res://assets/audio/level_fail.wav",
	"revive": "res://assets/audio/revive.wav",
	"play_start": "res://assets/audio/play_start.wav",
	"click": "res://assets/audio/ui_click.wav",
	"ui_disabled": "res://assets/audio/ui_disabled.wav",
	"popup_open": "res://assets/audio/popup_open.wav",
	"popup_close": "res://assets/audio/popup_close.wav",
	"toggle_on": "res://assets/audio/toggle_on.wav",
	"toggle_off": "res://assets/audio/toggle_off.wav",
}

const STREAM_GAIN_DB := {
	"music": -4.0,
	"grab": -2.5,
	"hover": -8.0,
	"deselect": -4.0,
	"merge": -1.5,
	"partial_green": -1.0,
	"error": -2.0,
	"pop": -0.5,
	"subcat_transform": -0.8,
	"wave": -2.5,
	"streak": -1.0,
	"low_moves": -3.0,
	"coin": -3.0,
	"booster": -1.5,
	"booster_unlock": -0.5,
	"win": -0.5,
	"fail": -1.5,
	"revive": -1.0,
	"play_start": -1.5,
	"click": -4.5,
	"ui_disabled": -3.5,
	"popup_open": -4.0,
	"popup_close": -4.5,
	"toggle_on": -4.0,
	"toggle_off": -4.0,
}

const COOLDOWN_MS := {
	"hover": 95,
	"click": 45,
	"grab": 45,
	"deselect": 60,
	"coin": 55,
	"error": 80,
	"ui_disabled": 90,
	"low_moves": 350,
	"popup_open": 70,
	"popup_close": 70,
}

const PRIORITIES := {
	"win": 100,
	"fail": 98,
	"booster_unlock": 95,
	"pop": 90,
	"subcat_transform": 88,
	"revive": 85,
	"streak": 80,
	"booster": 78,
	"partial_green": 75,
	"merge": 72,
	"error": 70,
	"wave": 65,
	"low_moves": 62,
	"play_start": 60,
	"coin": 55,
	"grab": 50,
	"deselect": 45,
	"popup_open": 42,
	"popup_close": 40,
	"toggle_on": 38,
	"toggle_off": 38,
	"ui_disabled": 35,
	"click": 30,
	"hover": 15,
}

const PITCH_JITTER := {
	"grab": 0.03,
	"hover": 0.04,
	"coin": 0.04,
	"wave": 0.025,
}

var _music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ui_pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _play_counts: Dictionary = {}
var _sfx_rr := 0
var _ui_rr := 0

var music_enabled := true
var sfx_enabled := true
var _paused_by_app := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_setup_players()
	_preload_all()
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		apply_settings(bool(gm.call("get_setting", "music", true)), bool(gm.call("get_setting", "sfx", true)))
	else:
		apply_settings(true, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_paused_by_app = true
		if _music_player != null and _music_player.playing:
			_music_player.stream_paused = true
		for player in _sfx_pool + _ui_pool:
			player.stop()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_paused_by_app = false
		if _music_player != null:
			_music_player.stream_paused = false
			if music_enabled and not _music_player.playing:
				start_music()


func _ensure_buses() -> void:
	_create_bus_if_missing(BUS_MUSIC, BUS_MASTER, -4.0)
	_create_bus_if_missing(BUS_SFX, BUS_MASTER, -1.5)
	_create_bus_if_missing(BUS_UI, BUS_MASTER, -2.5)


func _create_bus_if_missing(bus_name: StringName, send_to: StringName, default_db: float) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send_to)
	AudioServer.set_bus_volume_db(idx, default_db)


func _setup_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = BUS_MUSIC
	_music_player.volume_db = float(STREAM_GAIN_DB.get("music", -4.0))
	add_child(_music_player)
	_music_player.finished.connect(func() -> void:
		if music_enabled and not _paused_by_app and is_instance_valid(_music_player):
			_music_player.play()
	)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = BUS_SFX
		p.set_meta(&"priority", 0)
		add_child(p)
		_sfx_pool.append(p)

	for i in range(UI_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "UiPlayer_%d" % i
		p.bus = BUS_UI
		p.set_meta(&"priority", 0)
		add_child(p)
		_ui_pool.append(p)


func _preload_all() -> void:
	for k in STREAMS.keys():
		var path: String = str(STREAMS[k])
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if k == "music" and stream is AudioStreamWAV:
				var wav := stream as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				var bytes_per_sample := 2
				var chans := 2 if wav.stereo else 1
				var sample_count := int(wav.data.size() / maxi(1, bytes_per_sample * chans))
				if sample_count > 0:
					wav.loop_begin = 0
					wav.loop_end = sample_count
			_cache[k] = stream


func apply_settings(music_on: bool, sfx_on: bool) -> void:
	music_enabled = music_on
	sfx_enabled = sfx_on
	var m_idx := AudioServer.get_bus_index(BUS_MUSIC)
	if m_idx >= 0:
		AudioServer.set_bus_mute(m_idx, not music_on)
	var s_idx := AudioServer.get_bus_index(BUS_SFX)
	if s_idx >= 0:
		AudioServer.set_bus_mute(s_idx, not sfx_on)
	var u_idx := AudioServer.get_bus_index(BUS_UI)
	if u_idx >= 0:
		AudioServer.set_bus_mute(u_idx, not sfx_on)
	if music_enabled and not _paused_by_app:
		start_music()


func start_music() -> void:
	if not music_enabled or _paused_by_app:
		return
	var stream: AudioStream = _cache.get("music")
	if stream == null:
		return
	if _music_player.stream != stream:
		_music_player.stream = stream
	_music_player.stream_paused = false
	if not _music_player.playing:
		_music_player.play()


func is_music_playing() -> bool:
	return _music_player != null and _music_player.playing and not _music_player.stream_paused


func has_stream(key: String) -> bool:
	return _cache.has(key) and _cache[key] != null


func get_stream_keys() -> Array[String]:
	var out: Array[String] = []
	for k in STREAMS.keys():
		out.append(str(k))
	out.sort()
	return out


func get_play_count(key: String) -> int:
	return int(_play_counts.get(key, 0))


func get_total_plays() -> int:
	var total := 0
	for k in _play_counts.keys():
		total += int(_play_counts[k])
	return total


func reset_play_counts() -> void:
	_play_counts.clear()
	_last_play_ms.clear()


func play_sfx(key: String, pitch: float = 1.0) -> void:
	_trigger_pooled(key, pitch, _sfx_pool, true)


func play_merge_streak(streak_step: int) -> void:
	var scale_factors := [1.0, 1.05946, 1.12246, 1.18921, 1.25992, 1.33484, 1.41421, 1.49831]
	var idx := clampi(maxi(streak_step - 1, 0), 0, scale_factors.size() - 1)
	play_sfx("merge", float(scale_factors[idx]))


func play_ui(key: String = "click", pitch: float = 1.0) -> void:
	_trigger_pooled(key, pitch, _ui_pool, false)


func _trigger_pooled(key: String, pitch: float, pool: Array[AudioStreamPlayer], is_sfx: bool) -> void:
	if not sfx_enabled or _paused_by_app or pool.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	var cooldown: int = int(COOLDOWN_MS.get(key, DEFAULT_COOLDOWN_MS))
	var prev_ms: int = int(_last_play_ms.get(key, -999999))
	if now_ms - prev_ms < cooldown:
		return

	var stream: AudioStream = _cache.get(key)
	if stream == null:
		return

	var prio: int = int(PRIORITIES.get(key, 40))
	var player := _acquire_player(pool, prio, is_sfx)
	if player == null:
		return
	_last_play_ms[key] = now_ms
	_play_counts[key] = int(_play_counts.get(key, 0)) + 1

	var final_pitch := clampf(pitch, 0.72, 1.65)
	var jitter: float = float(PITCH_JITTER.get(key, 0.0))
	if jitter > 0.0 and is_equal_approx(pitch, 1.0):
		final_pitch *= randf_range(1.0 - jitter, 1.0 + jitter)

	player.stream = stream
	player.pitch_scale = final_pitch
	player.volume_db = float(STREAM_GAIN_DB.get(key, -2.0))
	player.set_meta(&"priority", prio)
	player.play()


func _acquire_player(pool: Array[AudioStreamPlayer], req_prio: int, is_sfx: bool) -> AudioStreamPlayer:
	for p in pool:
		if not p.playing:
			return p
	var best_idx := -1
	var lowest_prio := req_prio + 1
	for i in range(pool.size()):
		var p := pool[i]
		var p_prio := int(p.get_meta(&"priority", 0))
		if p_prio < lowest_prio:
			lowest_prio = p_prio
			best_idx = i
	if best_idx >= 0:
		return pool[best_idx]
	# A low-priority hover/click must never cut off a higher-priority reward.
	return null
