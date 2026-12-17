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


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_library()
	_init_sfx_pool()
	load_audio_settings()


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
