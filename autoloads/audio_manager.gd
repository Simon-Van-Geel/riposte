## Global singleton managing SFX playback pooling, volume buses, and audio settings persistence.
##
## Register as an Autoload named "AudioManager" in project.godot:
##   AudioManager="*res://autoloads/audio_manager.gd"
extends Node

# ── Constants ────────────────────────────────────────────
const AUDIO_LIBRARY_PATH: String = "res://data/audio_library.tres"
const SETTINGS_PATH: String = "user://settings.cfg"
const SETTINGS_SECTION: String = "audio"
const KEY_MASTER_VOLUME: String = "master_volume"
const KEY_SFX_VOLUME: String = "sfx_volume"
const MASTER_BUS_NAME: StringName = &"Master"
const MUSIC_BUS_NAME: StringName = &"Music"
const MUSIC_SILENT_DB: float = -40.0
const MUSIC_TARGET_DB: float = 0.0
const POOL_SIZE: int = 8
const DEFAULT_VOLUME: float = 1.0

@export_group("Variation")
@export var default_pitch_variance: float = 0.08
@export var ui_pitch_variance: float = 0.03
@export var min_retrigger_interval_msec: int = 45

# ── State ────────────────────────────────────────────────
var _library: AudioLibrary = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _next_steal_index: int = 0
var _master_volume: float = DEFAULT_VOLUME
var _sfx_volume: float = DEFAULT_VOLUME
var _last_play_msec: Dictionary = {}
var _music_players: Array[AudioStreamPlayer] = []
var _active_music_index: int = -1
var _current_music_id: StringName = &""
var _music_fade_tween: Tween = null


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_library()
	_init_sfx_pool()
	_init_music_players()
	load_audio_settings()


func _exit_tree() -> void:
	if _music_fade_tween != null and _music_fade_tween.is_valid():
		_music_fade_tween.kill()
	_music_fade_tween = null

	for player: AudioStreamPlayer in _music_players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null

	for player: AudioStreamPlayer in _sfx_pool:
		if is_instance_valid(player):
			player.stop()
			player.stream = null

	_active_music_index = -1
	_current_music_id = &""
	_library = null


# ── Public API ───────────────────────────────────────────

## Plays the SFX identified by [param sfx_id] with random pitch variation and retrigger protection.
## Exits silently if the library or the requested stream is null.
func play_sfx(sfx_id: String, pitch_variance: float = -1.0) -> void:
	if _library == null:
		return

	var stream: AudioStream = _library.get_stream(sfx_id)
	if stream == null:
		return

	var now_msec: int = Time.get_ticks_msec()
	if min_retrigger_interval_msec > 0 and _last_play_msec.has(sfx_id):
		var elapsed_msec: int = now_msec - (_last_play_msec[sfx_id] as int)
		if elapsed_msec >= 0 and elapsed_msec < min_retrigger_interval_msec:
			return

	var player: AudioStreamPlayer = _acquire_player()
	if player == null:
		return

	if min_retrigger_interval_msec > 0:
		_last_play_msec[sfx_id] = now_msec

	var variance: float
	if pitch_variance < 0.0:
		if sfx_id.begins_with("ui_"):
			variance = minf(maxf(0.0, ui_pitch_variance), 0.03)
		else:
			variance = maxf(0.0, default_pitch_variance)
	else:
		variance = maxf(0.0, pitch_variance)

	player.stream = stream
	if variance <= 0.0:
		player.pitch_scale = 1.0
	else:
		var min_pitch: float = maxf(0.01, 1.0 - variance)
		var max_pitch: float = 1.0 + variance
		player.pitch_scale = randf_range(min_pitch, max_pitch)
	player.volume_db = linear_to_db(_sfx_volume)
	player.play()


## Plays the music track identified by [param track_id] with crossfade over [param fade_duration] seconds.
## Does not stop any currently playing music if the requested track slot is unassigned (null).
func play_music(track_id: StringName, fade_duration: float = 1.0) -> void:
	if _library == null:
		return

	var stream: AudioStream = _resolve_music_stream(track_id)
	if stream == null:
		return

	if _is_headless_audio():
		_current_music_id = track_id
		return

	if (
		_active_music_index >= 0
		and _active_music_index < _music_players.size()
		and _music_players[_active_music_index].playing
		and (_current_music_id == track_id or _music_players[_active_music_index].stream == stream)
	):
		_current_music_id = track_id
		return

	if _music_fade_tween != null and _music_fade_tween.is_valid():
		_music_fade_tween.kill()
	_music_fade_tween = null

	var old_player: AudioStreamPlayer = null
	if _active_music_index >= 0 and _active_music_index < _music_players.size():
		old_player = _music_players[_active_music_index]

	var next_index: int = 0 if _active_music_index != 0 else 1
	if next_index >= _music_players.size():
		return
	var new_player: AudioStreamPlayer = _music_players[next_index]

	_ensure_stream_loop(stream)
	new_player.stop()
	new_player.bus = _resolve_music_bus()
	new_player.stream = stream
	new_player.pitch_scale = 1.0
	new_player.volume_db = MUSIC_SILENT_DB

	_active_music_index = next_index
	_current_music_id = track_id

	if fade_duration <= 0.0:
		if old_player != null and old_player.playing:
			old_player.stop()
			old_player.volume_db = MUSIC_SILENT_DB
		new_player.volume_db = MUSIC_TARGET_DB
		new_player.play()
		return

	new_player.play()
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	_music_fade_tween = tween
	tween.tween_property(new_player, "volume_db", MUSIC_TARGET_DB, fade_duration)
	if old_player != null and old_player.playing:
		tween.tween_property(old_player, "volume_db", MUSIC_SILENT_DB, fade_duration)
		tween.chain().tween_callback(_stop_player_if_inactive.bind(old_player))


## Stops the active music with a fade out over [param fade_duration] seconds.
func stop_music(fade_duration: float = 0.8) -> void:
	if _music_fade_tween != null and _music_fade_tween.is_valid():
		_music_fade_tween.kill()
	_music_fade_tween = null

	_current_music_id = &""
	_active_music_index = -1

	if fade_duration <= 0.0:
		for player: AudioStreamPlayer in _music_players:
			player.stop()
			player.volume_db = MUSIC_SILENT_DB
		return

	var playing_players: Array[AudioStreamPlayer] = []
	for player: AudioStreamPlayer in _music_players:
		if player.playing:
			playing_players.append(player)

	if playing_players.is_empty():
		return

	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	_music_fade_tween = tween
	for player: AudioStreamPlayer in playing_players:
		tween.tween_property(player, "volume_db", MUSIC_SILENT_DB, fade_duration)
	tween.chain().tween_callback(_stop_all_inactive_music_players)


## Returns the currently playing music track ID, or &"" if no music is active.
func get_current_music_id() -> StringName:
	return _current_music_id


## Sets the Master bus linear volume clamped between 0.0 and 1.0.
func set_master_volume(linear_value: float) -> void:
	_master_volume = clampf(linear_value, 0.0, 1.0)
	var master_bus_idx: int = AudioServer.get_bus_index(MASTER_BUS_NAME)
	if master_bus_idx != -1:
		AudioServer.set_bus_volume_db(master_bus_idx, linear_to_db(_master_volume))
		AudioServer.set_bus_mute(master_bus_idx, _master_volume <= 0.0)


## Returns the current Master linear volume (0.0 to 1.0).
func get_master_volume() -> float:
	return _master_volume


## Sets the SFX linear volume clamped between 0.0 and 1.0 across the player pool.
func set_sfx_volume(linear_value: float) -> void:
	_sfx_volume = clampf(linear_value, 0.0, 1.0)
	var volume_db: float = linear_to_db(_sfx_volume)
	for player: AudioStreamPlayer in _sfx_pool:
		player.volume_db = volume_db


## Returns the current SFX linear volume (0.0 to 1.0).
func get_sfx_volume() -> float:
	return _sfx_volume


## Saves Master and SFX volumes into user://settings.cfg while preserving other sections.
func save_audio_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	var load_err: Error = config.load(SETTINGS_PATH)
	if load_err != OK and load_err != ERR_FILE_NOT_FOUND:
		push_warning("[AudioManager] Impossible de lire '%s' avant sauvegarde (erreur %d)." % [
			SETTINGS_PATH,
			load_err,
		])

	config.set_value(SETTINGS_SECTION, KEY_MASTER_VOLUME, _master_volume)
	config.set_value(SETTINGS_SECTION, KEY_SFX_VOLUME, _sfx_volume)

	var save_err: Error = config.save(SETTINGS_PATH)
	if save_err != OK:
		push_warning("[AudioManager] Échec de sauvegarde dans '%s' (erreur %d)." % [
			SETTINGS_PATH,
			save_err,
		])


## Loads Master and SFX volumes from user://settings.cfg, falling back to defaults if absent.
func load_audio_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	var err: Error = config.load(SETTINGS_PATH)
	if err != OK:
		if err != ERR_FILE_NOT_FOUND:
			push_warning("[AudioManager] Échec de chargement de '%s' (erreur %d)." % [
				SETTINGS_PATH,
				err,
			])
		set_master_volume(DEFAULT_VOLUME)
		set_sfx_volume(DEFAULT_VOLUME)
		return

	var raw_master: Variant = config.get_value(SETTINGS_SECTION, KEY_MASTER_VOLUME, DEFAULT_VOLUME)
	var master_val: float = float(raw_master) if (raw_master is float or raw_master is int) else DEFAULT_VOLUME

	var raw_sfx: Variant = config.get_value(SETTINGS_SECTION, KEY_SFX_VOLUME, DEFAULT_VOLUME)
	var sfx_val: float = float(raw_sfx) if (raw_sfx is float or raw_sfx is int) else DEFAULT_VOLUME

	set_master_volume(master_val)
	set_sfx_volume(sfx_val)


# ── Internal helpers ─────────────────────────────────────

func _load_library() -> void:
	if not ResourceLoader.exists(AUDIO_LIBRARY_PATH):
		return

	var loaded: Resource = ResourceLoader.load(AUDIO_LIBRARY_PATH)
	_library = loaded as AudioLibrary
	if _library == null:
		push_warning("[AudioManager] La ressource '%s' n'est pas de type AudioLibrary." % AUDIO_LIBRARY_PATH)


func _init_sfx_pool() -> void:
	for i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		player.bus = MASTER_BUS_NAME
		add_child(player)
		_sfx_pool.append(player)


func _acquire_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _sfx_pool:
		if not player.playing:
			player.pitch_scale = 1.0
			return player

	if _sfx_pool.is_empty():
		return null

	var stolen: AudioStreamPlayer = _sfx_pool[_next_steal_index]
	_next_steal_index = (_next_steal_index + 1) % _sfx_pool.size()
	stolen.stop()
	stolen.pitch_scale = 1.0
	return stolen


func _init_music_players() -> void:
	var bus_name: StringName = _resolve_music_bus()
	for i: int in range(2):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "MusicPlayer_%d" % i
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.bus = bus_name
		player.volume_db = MUSIC_SILENT_DB
		player.finished.connect(_on_music_player_finished.bind(player))
		add_child(player)
		_music_players.append(player)


func _resolve_music_stream(track_id: StringName) -> AudioStream:
	if _library == null:
		return null
	if track_id == &"floor_2":
		if _library.music_floor_2 != null:
			return _library.music_floor_2
		return _library.music_floor_1
	return _library.get_music_stream(track_id)


func _resolve_music_bus() -> StringName:
	if AudioServer.get_bus_index(MUSIC_BUS_NAME) != -1:
		return MUSIC_BUS_NAME
	return MASTER_BUS_NAME


func _ensure_stream_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true


func _on_music_player_finished(player: AudioStreamPlayer) -> void:
	if (
		_active_music_index >= 0
		and _active_music_index < _music_players.size()
		and _music_players[_active_music_index] == player
		and _current_music_id != &""
		and player.stream != null
	):
		player.play()


func _stop_player_if_inactive(player: AudioStreamPlayer) -> void:
	if (
		_active_music_index < 0
		or _active_music_index >= _music_players.size()
		or _music_players[_active_music_index] != player
	):
		player.stop()
		player.volume_db = MUSIC_SILENT_DB


func _stop_all_inactive_music_players() -> void:
	for player: AudioStreamPlayer in _music_players:
		_stop_player_if_inactive(player)


func _is_headless_audio() -> bool:
	return DisplayServer.get_name() == "headless"
