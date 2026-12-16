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
	"ice_collide": 0.075,
	"ice_grab": 0.045,
	"ice_land": 0.055,
	"ice_merge_1": 0.035,
	"ice_merge_2": 0.035,
	"ice_complete": 0.025,
	"ice_crack": 0.045,
	"ice_shatter": 0.025,
	"ice_shards_fall": 0.04,
	"ice_reject": 0.035,
	"stone_collide": 0.075,
	"stone_grab": 0.045,
	"stone_land": 0.055,
	"stone_merge_1": 0.040,
	"stone_merge_2": 0.035,
	"stone_complete": 0.025,
	"stone_crack": 0.045,
	"stone_shatter": 0.025,
	"stone_debris_fall": 0.045,
	"stone_reject": 0.035,
	"cloud_collide": 0.065,
	"cloud_grab": 0.04,
	"cloud_land": 0.05,
	"cloud_merge_1": 0.03,
	"cloud_merge_2": 0.03,
	"cloud_complete": 0.02,
	"cloud_dissolve": 0.025,
	"cloud_reject": 0.035,
}

const ICE_MIN_COLLIDE_SPEED := 72.0
const ICE_MIN_LAND_SPEED := 68.0
const ICE_MAX_CONCURRENT_COLLIDES := 2
const STONE_MIN_COLLIDE_SPEED := 72.0
const STONE_MIN_LAND_SPEED := 68.0
const STONE_MAX_CONCURRENT_COLLIDES := 2
const CLOUD_MIN_COLLIDE_SPEED := 58.0
const CLOUD_MIN_LAND_SPEED := 54.0
const CLOUD_MAX_CONCURRENT_COLLIDES := 2

const ICE_STREAMS := {
	"ice_collide_1": "res://assets/audio/ice/ice_collide_1.wav",
	"ice_collide_2": "res://assets/audio/ice/ice_collide_2.wav",
	"ice_collide_3": "res://assets/audio/ice/ice_collide_3.wav",
	"ice_grab_1": "res://assets/audio/ice/ice_grab_1.wav",
	"ice_grab_2": "res://assets/audio/ice/ice_grab_2.wav",
	"ice_land_1": "res://assets/audio/ice/ice_land_1.wav",
	"ice_land_2": "res://assets/audio/ice/ice_land_2.wav",
	"ice_land_3": "res://assets/audio/ice/ice_land_3.wav",
	"ice_merge_1_a": "res://assets/audio/ice/ice_merge_1_a.wav",
	"ice_merge_1_b": "res://assets/audio/ice/ice_merge_1_b.wav",
	"ice_merge_2_a": "res://assets/audio/ice/ice_merge_2_a.wav",
	"ice_merge_2_b": "res://assets/audio/ice/ice_merge_2_b.wav",
	"ice_complete": "res://assets/audio/ice/ice_complete.wav",
	"ice_crack_1": "res://assets/audio/ice/ice_crack_1.wav",
	"ice_crack_2": "res://assets/audio/ice/ice_crack_2.wav",
	"ice_shatter": "res://assets/audio/ice/ice_shatter.wav",
	"ice_shards_fall": "res://assets/audio/ice/ice_shards_fall.wav",
	"ice_reject_1": "res://assets/audio/ice/ice_reject_1.wav",
	"ice_reject_2": "res://assets/audio/ice/ice_reject_2.wav",
}

const ICE_GAIN_DB := {
	"ice_collide": -7.5,
	"ice_grab": -4.0,
	"ice_land": -4.5,
	"ice_merge_1": -1.5,
	"ice_merge_2": -1.0,
	"ice_complete": -0.5,
	"ice_crack": -1.5,
	"ice_shatter": 0.0,
	"ice_shards_fall": -4.0,
	"ice_reject": -2.5,
}

const ICE_COOLDOWN_MS := {
	"ice_collide": 95,
	"ice_grab": 55,
	"ice_land": 110,
	"ice_merge_1": 65,
	"ice_merge_2": 65,
	"ice_complete": 90,
	"ice_crack": 120,
	"ice_shatter": 140,
	"ice_shards_fall": 140,
	"ice_reject": 110,
}

const ICE_PRIORITIES := {
	"ice_shatter": 94,
	"ice_complete": 91,
	"ice_crack": 88,
	"ice_shards_fall": 84,
	"ice_merge_2": 82,
	"ice_merge_1": 78,
	"ice_reject": 74,
	"ice_land": 56,
	"ice_grab": 52,
	"ice_collide": 26,
}

const ICE_VARIANT_LISTS := {
	"ice_collide": ["ice_collide_1", "ice_collide_2", "ice_collide_3"],
	"ice_grab": ["ice_grab_1", "ice_grab_2"],
	"ice_land": ["ice_land_1", "ice_land_2", "ice_land_3"],
	"ice_merge_1": ["ice_merge_1_a", "ice_merge_1_b"],
	"ice_merge_2": ["ice_merge_2_a", "ice_merge_2_b"],
	"ice_complete": ["ice_complete"],
	"ice_crack": ["ice_crack_1", "ice_crack_2"],
	"ice_shatter": ["ice_shatter"],
	"ice_shards_fall": ["ice_shards_fall"],
	"ice_reject": ["ice_reject_1", "ice_reject_2"],
}

const STONE_STREAMS := {
	"stone_collide_1": "res://assets/audio/stone/stone_collide_1.wav",
	"stone_collide_2": "res://assets/audio/stone/stone_collide_2.wav",
	"stone_collide_3": "res://assets/audio/stone/stone_collide_3.wav",
	"stone_collide_4": "res://assets/audio/stone/stone_collide_4.wav",
	"stone_grab_1": "res://assets/audio/stone/stone_grab_1.wav",
	"stone_grab_2": "res://assets/audio/stone/stone_grab_2.wav",
	"stone_land_1": "res://assets/audio/stone/stone_land_1.wav",
	"stone_land_2": "res://assets/audio/stone/stone_land_2.wav",
	"stone_land_3": "res://assets/audio/stone/stone_land_3.wav",
	"stone_merge_1_a": "res://assets/audio/stone/stone_merge_1_a.wav",
	"stone_merge_1_b": "res://assets/audio/stone/stone_merge_1_b.wav",
	"stone_merge_1_c": "res://assets/audio/stone/stone_merge_1_c.wav",
	"stone_merge_2_a": "res://assets/audio/stone/stone_merge_2_a.wav",
	"stone_merge_2_b": "res://assets/audio/stone/stone_merge_2_b.wav",
	"stone_merge_2_c": "res://assets/audio/stone/stone_merge_2_c.wav",
	"stone_complete": "res://assets/audio/stone/stone_complete.wav",
	"stone_crack_1": "res://assets/audio/stone/stone_crack_1.wav",
	"stone_crack_2": "res://assets/audio/stone/stone_crack_2.wav",
	"stone_shatter": "res://assets/audio/stone/stone_shatter.wav",
	"stone_debris_fall": "res://assets/audio/stone/stone_debris_fall.wav",
	"stone_reject_1": "res://assets/audio/stone/stone_reject_1.wav",
	"stone_reject_2": "res://assets/audio/stone/stone_reject_2.wav",
}

const STONE_GAIN_DB := {
	"stone_collide": -7.5,
	"stone_grab": -4.0,
	"stone_land": -4.5,
	"stone_merge_1": -1.5,
	"stone_merge_2": -1.0,
	"stone_complete": -0.5,
	"stone_crack": -1.2,
	"stone_shatter": 0.0,
	"stone_debris_fall": -3.5,
	"stone_reject": -2.5,
}

const STONE_COOLDOWN_MS := {
	"stone_collide": 95,
	"stone_grab": 55,
	"stone_land": 110,
	"stone_merge_1": 70,
	"stone_merge_2": 70,
	"stone_complete": 95,
	"stone_crack": 120,
	"stone_shatter": 140,
	"stone_debris_fall": 140,
	"stone_reject": 110,
}

const STONE_PRIORITIES := {
	"stone_shatter": 94,
	"stone_complete": 91,
	"stone_crack": 88,
	"stone_debris_fall": 84,
	"stone_merge_2": 82,
	"stone_merge_1": 78,
	"stone_reject": 74,
	"stone_land": 56,
	"stone_grab": 52,
	"stone_collide": 26,
}

const STONE_VARIANT_LISTS := {
	"stone_collide": ["stone_collide_1", "stone_collide_2", "stone_collide_3", "stone_collide_4"],
	"stone_grab": ["stone_grab_1", "stone_grab_2"],
	"stone_land": ["stone_land_1", "stone_land_2", "stone_land_3"],
	"stone_merge_1": ["stone_merge_1_a", "stone_merge_1_b", "stone_merge_1_c"],
	"stone_merge_2": ["stone_merge_2_a", "stone_merge_2_b", "stone_merge_2_c"],
	"stone_complete": ["stone_complete"],
	"stone_crack": ["stone_crack_1", "stone_crack_2"],
	"stone_shatter": ["stone_shatter"],
	"stone_debris_fall": ["stone_debris_fall"],
	"stone_reject": ["stone_reject_1", "stone_reject_2"],
}

const CLOUD_STREAMS := {
	"cloud_collide_1": "res://assets/audio/cloud/cloud_collide_1.wav",
	"cloud_collide_2": "res://assets/audio/cloud/cloud_collide_2.wav",
	"cloud_collide_3": "res://assets/audio/cloud/cloud_collide_3.wav",
	"cloud_collide_4": "res://assets/audio/cloud/cloud_collide_4.wav",
	"cloud_grab_1": "res://assets/audio/cloud/cloud_grab_1.wav",
	"cloud_grab_2": "res://assets/audio/cloud/cloud_grab_2.wav",
	"cloud_land_1": "res://assets/audio/cloud/cloud_land_1.wav",
	"cloud_land_2": "res://assets/audio/cloud/cloud_land_2.wav",
	"cloud_land_3": "res://assets/audio/cloud/cloud_land_3.wav",
	"cloud_merge_1_a": "res://assets/audio/cloud/cloud_merge_1_a.wav",
	"cloud_merge_1_b": "res://assets/audio/cloud/cloud_merge_1_b.wav",
	"cloud_merge_1_c": "res://assets/audio/cloud/cloud_merge_1_c.wav",
	"cloud_merge_2_a": "res://assets/audio/cloud/cloud_merge_2_a.wav",
	"cloud_merge_2_b": "res://assets/audio/cloud/cloud_merge_2_b.wav",
	"cloud_merge_2_c": "res://assets/audio/cloud/cloud_merge_2_c.wav",
	"cloud_complete": "res://assets/audio/cloud/cloud_complete.wav",
	"cloud_dissolve": "res://assets/audio/cloud/cloud_dissolve.wav",
	"cloud_reject_1": "res://assets/audio/cloud/cloud_reject_1.wav",
	"cloud_reject_2": "res://assets/audio/cloud/cloud_reject_2.wav",
}

const CLOUD_GAIN_DB := {
	"cloud_collide": -8.0,
	"cloud_grab": -4.0,
	"cloud_land": -5.0,
	"cloud_merge_1": -1.8,
	"cloud_merge_2": -1.2,
	"cloud_complete": -0.5,
	"cloud_dissolve": 0.0,
	"cloud_reject": -3.0,
}

const CLOUD_COOLDOWN_MS := {
	"cloud_collide": 95,
	"cloud_grab": 55,
	"cloud_land": 110,
	"cloud_merge_1": 65,
	"cloud_merge_2": 65,
	"cloud_complete": 90,
	"cloud_dissolve": 140,
	"cloud_reject": 110,
}

const CLOUD_PRIORITIES := {
	"cloud_dissolve": 94,
	"cloud_complete": 91,
	"cloud_merge_2": 82,
	"cloud_merge_1": 78,
	"cloud_reject": 74,
	"cloud_land": 56,
	"cloud_grab": 52,
	"cloud_collide": 26,
}

const CLOUD_VARIANT_LISTS := {
	"cloud_collide": ["cloud_collide_1", "cloud_collide_2", "cloud_collide_3", "cloud_collide_4"],
	"cloud_grab": ["cloud_grab_1", "cloud_grab_2"],
	"cloud_land": ["cloud_land_1", "cloud_land_2", "cloud_land_3"],
	"cloud_merge_1": ["cloud_merge_1_a", "cloud_merge_1_b", "cloud_merge_1_c"],
	"cloud_merge_2": ["cloud_merge_2_a", "cloud_merge_2_b", "cloud_merge_2_c"],
	"cloud_complete": ["cloud_complete"],
	"cloud_dissolve": ["cloud_dissolve"],
	"cloud_reject": ["cloud_reject_1", "cloud_reject_2"],
}

var _music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ui_pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _ice_cache: Dictionary = {}
var _stone_cache: Dictionary = {}
var _cloud_cache: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _play_counts: Dictionary = {}
var _ice_variant_idx: Dictionary = {}
var _stone_variant_idx: Dictionary = {}
var _cloud_variant_idx: Dictionary = {}
var _sound_profile := ""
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


func set_sound_profile(profile_id: String) -> void:
	_sound_profile = profile_id
	if profile_id == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK:
		release_stone_streams()
		release_cloud_streams()
		_ensure_ice_streams_loaded()
	elif profile_id == WordObjectProfile.PROFILE_MOLTEN_STONE:
		release_ice_streams()
		release_cloud_streams()
		_ensure_stone_streams_loaded()
	elif profile_id == WordObjectProfile.PROFILE_MAGICAL_CLOUD:
		release_ice_streams()
		release_stone_streams()
		_ensure_cloud_streams_loaded()
	else:
		release_ice_streams()
		release_stone_streams()
		release_cloud_streams()


func get_sound_profile() -> String:
	return _sound_profile


func is_ice_sound_profile_active() -> bool:
	return _sound_profile == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK


func is_stone_sound_profile_active() -> bool:
	return _sound_profile == WordObjectProfile.PROFILE_MOLTEN_STONE


func is_cloud_sound_profile_active() -> bool:
	return _sound_profile == WordObjectProfile.PROFILE_MAGICAL_CLOUD


func get_ice_stream_keys() -> Array[String]:
	var out: Array[String] = []
	for k in ICE_STREAMS.keys():
		out.append(str(k))
	out.sort()
	return out


func get_stone_stream_keys() -> Array[String]:
	var out: Array[String] = []
	for k in STONE_STREAMS.keys():
		out.append(str(k))
	out.sort()
	return out


func get_cloud_stream_keys() -> Array[String]:
	var out: Array[String] = []
	for k in CLOUD_STREAMS.keys():
		out.append(str(k))
	out.sort()
	return out


func has_ice_stream(key: String) -> bool:
	return _ice_cache.has(key) and _ice_cache[key] != null


func has_stone_stream(key: String) -> bool:
	return _stone_cache.has(key) and _stone_cache[key] != null


func has_cloud_stream(key: String) -> bool:
	return _cloud_cache.has(key) and _cloud_cache[key] != null


func _ensure_ice_streams_loaded() -> void:
	_ensure_profile_streams_loaded(ICE_STREAMS, _ice_cache)


func _ensure_stone_streams_loaded() -> void:
	_ensure_profile_streams_loaded(STONE_STREAMS, _stone_cache)


func _ensure_cloud_streams_loaded() -> void:
	_ensure_profile_streams_loaded(CLOUD_STREAMS, _cloud_cache)


func _ensure_profile_streams_loaded(manifest: Dictionary, cache: Dictionary) -> void:
	for k in manifest.keys():
		if cache.has(k) and cache[k] != null:
			continue
		var path: String = str(manifest[k])
		if ResourceLoader.exists(path):
			cache[k] = load(path)


func release_ice_streams() -> void:
	_ice_cache.clear()


func release_stone_streams() -> void:
	_stone_cache.clear()


func release_cloud_streams() -> void:
	_cloud_cache.clear()


func reset_transient_sfx_state() -> void:
	for k in [
		"ice_collide", "ice_land", "ice_merge_1", "ice_merge_2", "ice_crack",
		"stone_collide", "stone_land", "stone_merge_1", "stone_merge_2", "stone_crack",
		"cloud_collide", "cloud_land", "cloud_merge_1", "cloud_merge_2", "cloud_complete"
	]:
		_last_play_ms.erase(k)
	for p in _sfx_pool:
		if is_instance_valid(p) and p.playing:
			var p_prio := int(p.get_meta(&"priority", 0))
			if p_prio <= 90:
				p.stop()


func play_sfx(key: String, pitch: float = 1.0) -> void:
	if is_ice_sound_profile_active():
		if key == "grab":
			_trigger_ice_logical("ice_grab", pitch, 0.0, "grab")
			return
		if key == "deselect":
			_trigger_ice_logical("ice_land", pitch, -4.5, "deselect")
			return
		if key == "merge":
			_trigger_ice_logical("ice_merge_1", pitch, 0.0, "merge")
			return
		if key == "partial_green":
			_trigger_ice_logical("ice_merge_2", pitch, 0.0, "partial_green")
			return
		if key == "error":
			_trigger_ice_logical("ice_reject", pitch, 0.0, "error")
			return
		if key == "pop":
			play_ice_shatter("pop")
			return
	elif is_stone_sound_profile_active():
		if key == "grab":
			_trigger_stone_logical("stone_grab", pitch, 0.0, "grab")
			return
		if key == "deselect":
			_trigger_stone_logical("stone_land", pitch, -5.0, "deselect")
			return
		if key == "merge":
			_trigger_stone_logical("stone_merge_1", pitch, 0.0, "merge")
			return
		if key == "partial_green":
			_trigger_stone_logical("stone_merge_2", pitch, 0.0, "partial_green")
			return
		if key == "error":
			_trigger_stone_logical("stone_reject", pitch, 0.0, "error")
			return
		if key == "pop":
			play_stone_shatter("pop")
			return
		if key == "subcat_transform":
			_trigger_stone_logical("stone_complete", pitch, 0.0, "subcat_transform")
			return
	elif is_cloud_sound_profile_active():
		if key == "grab":
			_trigger_cloud_logical("cloud_grab", pitch, 0.0, "grab")
			return
		if key == "deselect":
			_trigger_cloud_logical("cloud_land", pitch, -4.5, "deselect")
			return
		if key == "merge":
			_trigger_cloud_logical("cloud_merge_1", pitch, 0.0, "merge")
			return
		if key == "partial_green":
			_trigger_cloud_logical("cloud_merge_2", pitch, 0.0, "partial_green")
			return
		if key == "error":
			_trigger_cloud_logical("cloud_reject", pitch, 0.0, "error")
			return
		if key == "pop":
			play_cloud_dissolve("pop")
			return
		if key == "subcat_transform":
			_trigger_cloud_logical("cloud_complete", pitch, 0.0, "subcat_transform")
			return
	_trigger_pooled(key, pitch, _sfx_pool, true)


func play_merge_streak(streak_step: int) -> void:
	var scale_factors := [1.0, 1.05946, 1.12246, 1.18921, 1.25992, 1.33484, 1.41421, 1.49831]
	var idx := clampi(maxi(streak_step - 1, 0), 0, scale_factors.size() - 1)
	if is_ice_sound_profile_active():
		play_ice_merge_stage(2, 4, streak_step)
		return
	if is_stone_sound_profile_active():
		play_stone_merge_stage(2, 4, streak_step)
		return
	if is_cloud_sound_profile_active():
		play_cloud_merge_stage(2, 4, streak_step)
		return
	play_sfx("merge", float(scale_factors[idx]))


func play_ice_collision(impact_speed: float) -> void:
	if not is_ice_sound_profile_active() or impact_speed < ICE_MIN_COLLIDE_SPEED:
		return
	if _count_active_key_prefix("ice_collide") >= ICE_MAX_CONCURRENT_COLLIDES:
		return
	var t := clampf((impact_speed - ICE_MIN_COLLIDE_SPEED) / 380.0, 0.0, 1.0)
	var db_offset := lerpf(-8.5, 1.5, t)
	var pitch := lerpf(0.96, 1.12, t)
	_trigger_ice_logical("ice_collide", pitch, db_offset)


func play_ice_land(impact_speed: float) -> void:
	if not is_ice_sound_profile_active() or impact_speed < ICE_MIN_LAND_SPEED:
		return
	var t := clampf((impact_speed - ICE_MIN_LAND_SPEED) / 420.0, 0.0, 1.0)
	var db_offset := lerpf(-7.5, 1.5, t)
	_trigger_ice_logical("ice_land", lerpf(0.95, 1.06, t), db_offset)


func play_ice_merge_stage(merged_word_count: int, required_size: int = 4, streak_step: int = 1) -> void:
	if not is_ice_sound_profile_active():
		return
	var pitch_shift := clampf(1.0 + (maxi(streak_step, 1) - 1) * 0.025, 0.96, 1.14)
	if merged_word_count >= required_size:
		_trigger_ice_logical("ice_complete", pitch_shift, 0.0, "subcat_transform")
	elif merged_word_count >= required_size - 1:
		_trigger_ice_logical("ice_merge_2", pitch_shift, 0.0, "partial_green")
	else:
		_trigger_ice_logical("ice_merge_1", pitch_shift, 0.0, "merge")


func play_ice_crack() -> void:
	if not is_ice_sound_profile_active():
		return
	_trigger_ice_logical("ice_crack", 1.0, 0.0)


func play_ice_shatter(alias_key: String = "pop") -> void:
	if not is_ice_sound_profile_active():
		return
	_trigger_ice_logical("ice_shatter", 1.0, 0.0, alias_key)
	var tree := get_tree()
	if tree != null:
		var tmr := tree.create_timer(0.11, true, false, false)
		tmr.timeout.connect(func() -> void:
			if not _paused_by_app and sfx_enabled and is_ice_sound_profile_active():
				_trigger_ice_logical("ice_shards_fall", 1.0, 0.0)
		, CONNECT_ONE_SHOT)


func play_stone_collision(impact_speed: float) -> void:
	if not is_stone_sound_profile_active() or impact_speed < STONE_MIN_COLLIDE_SPEED:
		return
	if _count_active_key_prefix("stone_collide") >= STONE_MAX_CONCURRENT_COLLIDES:
		return
	var t := clampf((impact_speed - STONE_MIN_COLLIDE_SPEED) / 380.0, 0.0, 1.0)
	var db_offset := lerpf(-8.0, 1.5, t)
	var pitch := lerpf(0.94, 1.08, t)
	_trigger_stone_logical("stone_collide", pitch, db_offset)


func play_stone_land(impact_speed: float) -> void:
	if not is_stone_sound_profile_active() or impact_speed < STONE_MIN_LAND_SPEED:
		return
	var t := clampf((impact_speed - STONE_MIN_LAND_SPEED) / 420.0, 0.0, 1.0)
	var db_offset := lerpf(-7.5, 1.5, t)
	_trigger_stone_logical("stone_land", lerpf(0.94, 1.04, t), db_offset)


func play_stone_merge_stage(merged_word_count: int, required_size: int = 4, streak_step: int = 1) -> void:
	if not is_stone_sound_profile_active():
		return
	var pitch_shift := clampf(1.0 + (maxi(streak_step, 1) - 1) * 0.02, 0.96, 1.10)
	if merged_word_count >= required_size:
		_trigger_stone_logical("stone_complete", pitch_shift, 0.0, "subcat_transform")
	elif merged_word_count >= required_size - 1:
		_trigger_stone_logical("stone_merge_2", pitch_shift, 0.0, "partial_green")
	else:
		_trigger_stone_logical("stone_merge_1", pitch_shift, 0.0, "merge")


func play_stone_crack() -> void:
	if not is_stone_sound_profile_active():
		return
	_trigger_stone_logical("stone_crack", 1.0, 0.0)


func play_stone_shatter(alias_key: String = "pop") -> void:
	if not is_stone_sound_profile_active():
		return
	_trigger_stone_logical("stone_shatter", 1.0, 0.0, alias_key)
	var tree := get_tree()
	if tree != null:
		var tmr := tree.create_timer(0.115, true, false, false)
		tmr.timeout.connect(func() -> void:
			if not _paused_by_app and sfx_enabled and is_stone_sound_profile_active():
				_trigger_stone_logical("stone_debris_fall", 1.0, 0.0)
		, CONNECT_ONE_SHOT)


func _count_active_key_prefix(prefix: String) -> int:
	var n := 0
	for p in _sfx_pool:
		if is_instance_valid(p) and p.playing and str(p.get_meta(&"key_name", "")).begins_with(prefix):
			n += 1
	return n


func _pick_profile_variant(logical_key: String, variant_lists: Dictionary, variant_idx: Dictionary) -> String:
	var list: Array = variant_lists.get(logical_key, [])
	if list.is_empty():
		return logical_key
	var cur := int(variant_idx.get(logical_key, 0))
	var chosen := str(list[cur % list.size()])
	variant_idx[logical_key] = (cur + 1 + randi() % maxi(1, list.size() - 1)) % list.size()
	return chosen


func _trigger_ice_logical(logical_key: String, pitch: float, db_offset: float = 0.0, alias_count_key: String = "") -> void:
	_ensure_ice_streams_loaded()
	_trigger_profile_logical(
		logical_key, pitch, db_offset, alias_count_key,
		_ice_cache, _ice_variant_idx, ICE_VARIANT_LISTS,
		ICE_GAIN_DB, ICE_COOLDOWN_MS, ICE_PRIORITIES
	)


func _trigger_stone_logical(logical_key: String, pitch: float, db_offset: float = 0.0, alias_count_key: String = "") -> void:
	_ensure_stone_streams_loaded()
	_trigger_profile_logical(
		logical_key, pitch, db_offset, alias_count_key,
		_stone_cache, _stone_variant_idx, STONE_VARIANT_LISTS,
		STONE_GAIN_DB, STONE_COOLDOWN_MS, STONE_PRIORITIES
	)


func play_cloud_collision(impact_speed: float) -> void:
	if not is_cloud_sound_profile_active() or impact_speed < CLOUD_MIN_COLLIDE_SPEED:
		return
	if _count_active_key_prefix("cloud_collide") >= CLOUD_MAX_CONCURRENT_COLLIDES:
		return
	var t := clampf((impact_speed - CLOUD_MIN_COLLIDE_SPEED) / 360.0, 0.0, 1.0)
	_trigger_cloud_logical("cloud_collide", lerpf(0.96, 1.10, t), lerpf(-7.5, 1.0, t))


func play_cloud_land(impact_speed: float) -> void:
	if not is_cloud_sound_profile_active() or impact_speed < CLOUD_MIN_LAND_SPEED:
		return
	var t := clampf((impact_speed - CLOUD_MIN_LAND_SPEED) / 400.0, 0.0, 1.0)
	_trigger_cloud_logical("cloud_land", lerpf(0.95, 1.06, t), lerpf(-7.0, 1.2, t))


func play_cloud_merge_stage(merged_word_count: int, required_size: int = 4, streak_step: int = 1) -> void:
	if not is_cloud_sound_profile_active():
		return
	var pitch_shift := clampf(1.0 + (maxi(streak_step, 1) - 1) * 0.025, 0.96, 1.12)
	if merged_word_count >= required_size:
		_trigger_cloud_logical("cloud_complete", pitch_shift, 0.0, "subcat_transform")
	elif merged_word_count >= required_size - 1:
		_trigger_cloud_logical("cloud_merge_2", pitch_shift, 0.0, "partial_green")
	else:
		_trigger_cloud_logical("cloud_merge_1", pitch_shift, 0.0, "merge")


func play_cloud_dissolve(alias_key: String = "pop") -> void:
	if not is_cloud_sound_profile_active():
		return
	_trigger_cloud_logical("cloud_dissolve", 1.0, 0.0, alias_key)


func _trigger_cloud_logical(logical_key: String, pitch: float, db_offset: float = 0.0, alias_count_key: String = "") -> void:
	_ensure_cloud_streams_loaded()
	_trigger_profile_logical(
		logical_key, pitch, db_offset, alias_count_key,
		_cloud_cache, _cloud_variant_idx, CLOUD_VARIANT_LISTS,
		CLOUD_GAIN_DB, CLOUD_COOLDOWN_MS, CLOUD_PRIORITIES
	)


func _trigger_profile_logical(
	logical_key: String,
	pitch: float,
	db_offset: float,
	alias_count_key: String,
	cache: Dictionary,
	variant_idx: Dictionary,
	variant_lists: Dictionary,
	gain_table: Dictionary,
	cooldown_table: Dictionary,
	prio_table: Dictionary
) -> void:
	if not sfx_enabled or _paused_by_app or _sfx_pool.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	var cooldown: int = int(cooldown_table.get(logical_key, DEFAULT_COOLDOWN_MS))
	var prev_ms: int = int(_last_play_ms.get(logical_key, -999999))
	if now_ms - prev_ms < cooldown:
		return

	var variant_key := _pick_profile_variant(logical_key, variant_lists, variant_idx)
	var stream: AudioStream = cache.get(variant_key)
	if stream == null:
		return

	var prio: int = int(prio_table.get(logical_key, 40))
	var player := _acquire_player(_sfx_pool, prio, true)
	if player == null:
		return
	_last_play_ms[logical_key] = now_ms
	_play_counts[logical_key] = int(_play_counts.get(logical_key, 0)) + 1
	if not alias_count_key.is_empty() and alias_count_key != logical_key:
		_play_counts[alias_count_key] = int(_play_counts.get(alias_count_key, 0)) + 1

	var final_pitch := clampf(pitch, 0.72, 1.65)
	var jitter: float = float(PITCH_JITTER.get(logical_key, 0.0))
	if jitter > 0.0:
		final_pitch *= randf_range(1.0 - jitter, 1.0 + jitter)

	player.stream = stream
	player.pitch_scale = final_pitch
	player.volume_db = clampf(float(gain_table.get(logical_key, -2.0)) + db_offset, -24.0, 2.5)
	player.set_meta(&"priority", prio)
	player.set_meta(&"key_name", variant_key)
	player.play()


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
	player.set_meta(&"key_name", key)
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
