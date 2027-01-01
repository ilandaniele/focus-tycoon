extends Node

const EXTRA_BUSES: Array[String] = ["Music", "Ambient", "SFX"]
const VOLUME_BUSES := {"vol_master": "Master", "vol_music": "Music", "vol_ambient": "Ambient", "vol_sfx": "SFX"}
const MUSIC_PATH := "res://assets/audio/park_music.ogg"
const MUSIC_FADE_S := 2.0
const AMBIENT_FADE_IN_S := 1.5
const AMBIENT_FADE_OUT_S := 0.6
const HEAR_SECONDS := 7.0
const SILENT_DB := -40.0

var _ambient_player := AudioStreamPlayer.new()
var _music_player := AudioStreamPlayer.new()
var _in_session := false
var _previewing := false
var _ambient_fade: Tween
var _sfx_players: Dictionary = {}


func _ready() -> void:
	_ensure_buses()
	_ambient_player.bus = "Ambient"
	add_child(_ambient_player)
	var music: AudioStreamOggVorbis = load(MUSIC_PATH)
	music.loop = true
	_music_player.stream = music
	_music_player.bus = "Music"
	add_child(_music_player)
	GameState.state_loaded.connect(_apply_volumes)
	GameState.settings_changed.connect(_on_setting_changed)
	_apply_volumes()


func set_volume(bus: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(index, linear <= 0.0)


func play_ambient(requested_id: String) -> void:
	_previewing = false
	_in_session = true
	_refresh_music()
	var id := SoundLibrary.playable_ambient(requested_id, Platform.store.has_entitlement(StoreService.PREMIUM))
	if id not in SoundLibrary.AMBIENT_IDS or _is_headless():
		_silence_ambient()
		return
	_ambient_player.stream = SoundLibrary.ambient(id)
	_ambient_player.volume_db = SILENT_DB
	_ambient_player.play()
	_fade_ambient(0.0, AMBIENT_FADE_IN_S)


func stop_ambient() -> void:
	_previewing = false
	_silence_ambient()
	_in_session = false
	_refresh_music()


func preview_ambient(id: String) -> void:
	if _in_session and not _previewing:
		return
	if id == "none":
		end_preview()
		return
	play_ambient(id)
	_previewing = true


func hear(id: String) -> void:
	preview_ambient(id)
	get_tree().create_timer(HEAR_SECONDS).timeout.connect(end_preview)


func end_preview() -> void:
	if _previewing:
		stop_ambient()


func wants_music() -> bool:
	return not _in_session and _volume("vol_music") > 0.0 and _volume("vol_master") > 0.0


func play_sfx(id: String) -> void:
	if id not in SoundLibrary.SFX_IDS or _is_headless():
		return
	if not _sfx_players.has(id):
		var player := AudioStreamPlayer.new()
		player.stream = SoundLibrary.sfx(id)
		player.bus = "SFX"
		add_child(player)
		_sfx_players[id] = player
	(_sfx_players[id] as AudioStreamPlayer).play()


func _silence_ambient() -> void:
	if _ambient_player.playing:
		_fade_ambient(SILENT_DB, AMBIENT_FADE_OUT_S).tween_callback(_ambient_player.stop)


func _fade_ambient(volume_db: float, seconds: float) -> Tween:
	if _ambient_fade:
		_ambient_fade.kill()
	_ambient_fade = create_tween()
	_ambient_fade.tween_property(_ambient_player, "volume_db", volume_db, seconds).set_trans(Tween.TRANS_SINE)
	return _ambient_fade


func _refresh_music() -> void:
	if not wants_music() or _is_headless():
		_music_player.stop()
	elif not _music_player.playing:
		_music_player.volume_db = SILENT_DB
		_music_player.play()
		create_tween().tween_property(_music_player, "volume_db", 0.0, MUSIC_FADE_S).set_trans(Tween.TRANS_SINE)


func _volume(key: String) -> float:
	return float(GameState.settings.get(key, 1.0))


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _ensure_buses() -> void:
	for bus in EXTRA_BUSES:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, "Master")


func _apply_volumes() -> void:
	for key: String in VOLUME_BUSES:
		set_volume(VOLUME_BUSES[key], _volume(key))
	_refresh_music()


func _on_setting_changed(key: String) -> void:
	if VOLUME_BUSES.has(key):
		set_volume(VOLUME_BUSES[key], _volume(key))
		_refresh_music()
