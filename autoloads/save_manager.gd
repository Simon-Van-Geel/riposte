## Global singleton managing local JSON save/load persistence across sessions.
##
## Register as an Autoload named "SaveManager" in project.godot (last autoload):
##   SaveManager="*res://autoloads/save_manager.gd"
extends Node

# ── Signals ──────────────────────────────────────────────
signal game_saved()
signal game_loaded()

# ── Constants ────────────────────────────────────────────
const SAVE_PATH: String = "user://savegame.save"
## Sauvegarde précédente, reprise si la dernière est illisible.
const BACKUP_PATH: String = "user://savegame.save.bak"
## Écriture en cours, qui ne remplace la sauvegarde qu'une fois complète.
const TEMP_PATH: String = "user://savegame.save.tmp"
const SAVE_VERSION: int = 2
const DEFAULT_SCENE_PATH: String = "res://scenes/village.tscn"
## Scene paths written by v0.1 saves, mapped to their current location.
const LEGACY_SCENE_PATHS: Dictionary = {
	"res://village.tscn": "res://scenes/village.tscn",
	"res://floor_1.tscn": "res://scenes/floor_1.tscn",
	"res://floor_2.tscn": "res://scenes/floor_2.tscn",
}
const DEFAULT_WEAPON_ID: String = "epee_basique"
const SETTINGS_PATH: String = "user://settings.cfg"
const SETTINGS_AUDIO_SECTION: String = "audio"
const KEY_MUSIC_VOLUME: String = "music_volume"
const MUSIC_BUS_NAME: StringName = &"Music"
const DEFAULT_MUSIC_VOLUME: float = 0.7

# ── State ────────────────────────────────────────────────
var last_scene_path: String = DEFAULT_SCENE_PATH
var owned_weapon_ids: Array[String] = []
var music_volume: float = DEFAULT_MUSIC_VOLUME


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	load_music_volume()
	call_deferred(&"load_game")


# ── Public API ───────────────────────────────────────────

## Validates [param scene_path], rejecting missing scenes or legacy world_test references.
func sanitize_scene_path(scene_path: String) -> String:
	var cleaned: String = scene_path.strip_edges()
	if cleaned.is_empty():
		return DEFAULT_SCENE_PATH

	cleaned = String(LEGACY_SCENE_PATHS.get(cleaned, cleaned))

	if cleaned.to_lower().contains("world_test") or cleaned.to_lower().contains("main_menu"):
		push_warning("[SaveManager] Scène obsolète '%s' rejetée — repli sur '%s'." % [
			cleaned,
			DEFAULT_SCENE_PATH,
		])
		return DEFAULT_SCENE_PATH

	if not cleaned.begins_with("res://") or not cleaned.ends_with(".tscn"):
		push_warning("[SaveManager] Chemin de scène invalide '%s' — repli sur '%s'." % [
			cleaned,
			DEFAULT_SCENE_PATH,
		])
		return DEFAULT_SCENE_PATH

	if not ResourceLoader.exists(cleaned):
		push_warning("[SaveManager] Scène introuvable '%s' — repli sur '%s'." % [
			cleaned,
			DEFAULT_SCENE_PATH,
		])
		return DEFAULT_SCENE_PATH

	return cleaned


## Returns the sanitized scene path to resume from (defaults to village.tscn).
func get_last_scene_path() -> String:
	return sanitize_scene_path(last_scene_path)


## Returns [code]true[/code] if a local save file, or its backup, currently exists on disk.
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_PATH)


## Sets the Music bus linear volume clamped between 0.0 and 1.0.
func set_music_volume(linear_value: float) -> void:
	music_volume = clampf(linear_value, 0.0, 1.0)
	var music_bus_idx: int = AudioServer.get_bus_index(MUSIC_BUS_NAME)
	if music_bus_idx != -1:
		AudioServer.set_bus_volume_db(music_bus_idx, linear_to_db(music_volume))
		AudioServer.set_bus_mute(music_bus_idx, music_volume <= 0.0)


## Returns the current Music linear volume (0.0 to 1.0).
func get_music_volume() -> float:
	return music_volume


## Saves Music volume into user://settings.cfg while preserving other keys/sections.
func save_music_volume() -> void:
	var config: ConfigFile = ConfigFile.new()
	var load_err: Error = config.load(SETTINGS_PATH)
	if load_err != OK and load_err != ERR_FILE_NOT_FOUND:
		push_warning("[SaveManager] Impossible de lire '%s' avant sauvegarde audio (erreur %d)." % [
			SETTINGS_PATH,
			load_err,
		])

	config.set_value(SETTINGS_AUDIO_SECTION, KEY_MUSIC_VOLUME, music_volume)

	var save_err: Error = config.save(SETTINGS_PATH)
	if save_err != OK:
		push_warning("[SaveManager] Échec de sauvegarde du volume musique dans '%s' (erreur %d)." % [
			SETTINGS_PATH,
			save_err,
		])


## Loads Music volume from user://settings.cfg, defaulting to DEFAULT_MUSIC_VOLUME (0.7).
func load_music_volume() -> void:
	var config: ConfigFile = ConfigFile.new()
	var err: Error = config.load(SETTINGS_PATH)
	if err == OK and config.has_section_key(SETTINGS_AUDIO_SECTION, KEY_MUSIC_VOLUME):
		var raw_music: Variant = config.get_value(SETTINGS_AUDIO_SECTION, KEY_MUSIC_VOLUME, DEFAULT_MUSIC_VOLUME)
		set_music_volume(_to_float(raw_music, DEFAULT_MUSIC_VOLUME))
	else:
		set_music_volume(DEFAULT_MUSIC_VOLUME)


## Serializes scene path, inventory, weapons, player state, SPs, and quests to JSON,
## while preserving persistent audio volumes in user://settings.cfg.
func save_game() -> void:
	last_scene_path = _get_current_scene_path()

	var data: Dictionary = {
		"version": SAVE_VERSION,
		"scene_path": last_scene_path,
		"max_unlocked_floor": PlayerState.max_unlocked_floor,
		"music_volume": music_volume,
		"inventory": _serialize_inventory(),
		"player": _serialize_player(),
		"sp": _serialize_sps(),
		"quests": _serialize_quests(),
	}

	_preserve_audio_settings()

	var json_text: String = JSON.stringify(data, "\t")
	if not _write_save_file(json_text):
		return

	print("[SaveManager] Partie sauvegardée (%s)." % SAVE_PATH)
	game_saved.emit()


## Loads the save file if present and restores all Autoload states safely.
func load_game() -> bool:
	if not has_save():
		last_scene_path = DEFAULT_SCENE_PATH
		return false

	var data: Dictionary = _read_save_file(SAVE_PATH)
	if data.is_empty():
		data = _read_save_file(BACKUP_PATH)
		if data.is_empty():
			push_warning("[SaveManager] Aucune sauvegarde lisible — nouvelle partie.")
			last_scene_path = DEFAULT_SCENE_PATH
			return false
		push_warning("[SaveManager] Sauvegarde illisible — reprise de la copie de secours.")

	var raw_scene: Variant = data.get(
		"scene_path",
		data.get("last_scene_path", data.get("current_scene", DEFAULT_SCENE_PATH))
	)
	last_scene_path = sanitize_scene_path(_as_string(raw_scene, DEFAULT_SCENE_PATH))
	PlayerState.max_unlocked_floor = maxi(1, _to_int(data.get("max_unlocked_floor", 1), 1))

	var raw_inventory: Variant = data.get("inventory", {})
	var inv_dict: Dictionary = raw_inventory as Dictionary if raw_inventory is Dictionary else {}
	_restore_inventory(inv_dict)

	var raw_player: Variant = data.get("player", {})
	var player_dict: Dictionary = raw_player as Dictionary if raw_player is Dictionary else {}
	_restore_player(player_dict)

	# Restore quests before SPs so SPManager._on_quest_completed / legacy fallback sees completed quests.
	var raw_quests: Variant = data.get("quests", {})
	var quests_dict: Dictionary = raw_quests as Dictionary if raw_quests is Dictionary else {}
	_restore_quests(quests_dict)
	if not player_dict.has("xp"):
		_grant_past_quest_xp()

	var raw_sps: Variant = data.get("sp", {})
	var sp_dict: Dictionary = raw_sps as Dictionary if raw_sps is Dictionary else {}
	_restore_sps(sp_dict)

	if not _has_music_volume_in_settings():
		var saved_music_vol: float = _to_float(data.get("music_volume", DEFAULT_MUSIC_VOLUME), DEFAULT_MUSIC_VOLUME)
		set_music_volume(saved_music_vol)

	print("[SaveManager] Partie chargée (%s | scène : %s)." % [SAVE_PATH, last_scene_path])
	game_loaded.emit()
	return true


## Deletes the local save file and its backup if they exist (preserves user://settings.cfg audio settings).
func delete_save() -> void:
	last_scene_path = DEFAULT_SCENE_PATH
	owned_weapon_ids.clear()

	if not has_save():
		print("[SaveManager] Aucune sauvegarde à supprimer (%s)." % SAVE_PATH)
		return

	for path: String in [SAVE_PATH, BACKUP_PATH, TEMP_PATH]:
		if not FileAccess.file_exists(path):
			continue
		var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if err == OK:
			print("[SaveManager] Sauvegarde supprimée (%s)." % path)
		else:
			push_warning("[SaveManager] Échec de suppression de '%s' (erreur %d)." % [path, err])


## Resets all in-memory progression for a New Game and removes any existing save file.
func reset_save() -> void:
	delete_save()

	InventoryManager.resources.clear()
	InventoryManager.resources["minerai"] = 0
	InventoryManager.resources["gold"] = 0
	InventoryManager.weapon_upgrade_level = 0

	InventoryManager.equip_weapon(_get_default_weapon())
	owned_weapon_ids = [DEFAULT_WEAPON_ID]

	InventoryManager.resource_changed.emit("minerai", 0)
	InventoryManager.resource_changed.emit("gold", 0)

	PlayerState.set_armor_level(0)
	PlayerState.restore_progression(1, 0, {})
	PlayerState.is_dead = false
	PlayerState.max_unlocked_floor = 1
	PlayerState.rest_at_fountain()

	if SPManager.is_sp_active():
		SPManager.deactivate_sp()
	SPManager.unlocked_sps.clear()
	SPManager.unannounced_sps.clear()
	SPManager.selected_sp_index = 0
	SPManager.restore_variant_choices({})
	SPManager.selected_sp_changed.emit(null)

	QuestManager.clear_all_quests()
	QuestManager.quests_restored.emit()

	print("[SaveManager] État réinitialisé pour une nouvelle partie.")
	game_loaded.emit()


# ── Fichiers ─────────────────────────────────────────────

## Écrit à côté, puis remplace : une coupure laisse toujours une sauvegarde complète.
func _write_save_file(json_text: String) -> bool:
	var file: FileAccess = FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("[SaveManager] Impossible d'ouvrir '%s' en écriture (erreur %d)." % [
			TEMP_PATH,
			FileAccess.get_open_error(),
		])
		return false

	file.store_string(json_text)
	file.flush()
	var write_err: Error = file.get_error()
	file.close()
	if write_err != OK:
		push_error("[SaveManager] Erreur d'écriture dans '%s' (erreur %d)." % [TEMP_PATH, write_err])
		return false

	# Une sauvegarde abîmée ne doit pas écraser une bonne copie de secours.
	if not _read_save_file(SAVE_PATH).is_empty():
		_move_file(SAVE_PATH, BACKUP_PATH)
	return _move_file(TEMP_PATH, SAVE_PATH)


func _move_file(from: String, to: String) -> bool:
	var err: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))
	if err != OK:
		push_error("[SaveManager] Impossible de renommer '%s' en '%s' (erreur %d)." % [from, to, err])
	return err == OK


## Contenu de la sauvegarde, vide si elle est absente ou illisible.
func _read_save_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		push_warning("[SaveManager] Fichier illisible (%s) ligne %d : %s." % [
			path,
			json.get_error_line(),
			json.get_error_message(),
		])
		return {}
	return json.data as Dictionary


# ── Serialization helpers ────────────────────────────────

func _serialize_inventory() -> Dictionary:
	var inv_dict: Dictionary = {
		"resources": InventoryManager.resources.duplicate(true),
		"weapon_upgrade_level": InventoryManager.weapon_upgrade_level,
	}

	var current_weapon: WeaponData = InventoryManager.equipped_weapon
	if current_weapon == null:
		current_weapon = _get_default_weapon()
	var equipped_id: String = _weapon_stem(current_weapon)
	inv_dict["equipped_weapon_id"] = equipped_id
	inv_dict["equipped_weapon_path"] = current_weapon.resource_path

	var merged_owned: Array[String] = []
	for id: String in owned_weapon_ids:
		var norm: String = _normalize_weapon_id(id)
		if not norm.is_empty() and not merged_owned.has(norm):
			merged_owned.append(norm)

	if not merged_owned.has(equipped_id):
		merged_owned.append(equipped_id)

	owned_weapon_ids = merged_owned.duplicate()
	inv_dict["owned_weapon_ids"] = merged_owned
	return inv_dict


func _serialize_player() -> Dictionary:
	return {
		"armor_level": PlayerState.armor_level,
		"max_hp": PlayerState.max_hp,
		"current_hp": PlayerState.current_hp,
		"max_potions": PlayerState.max_potions,
		"current_potions": PlayerState.current_potions,
		"level": PlayerState.level,
		"xp": PlayerState.xp,
		"stat_points": PlayerState.stat_points.duplicate(),
	}


func _serialize_sps() -> Dictionary:
	var saved_sps: Array[Dictionary] = []
	for sp: SPData in SPManager.unlocked_sps:
		if sp == null:
			continue
		saved_sps.append({
			"sp_id": sp.sp_id,
			"resource_path": sp.resource_path,
		})

	var selected_sp: SPData = SPManager.get_selected_sp()
	var selected_sp_id: String = selected_sp.sp_id if selected_sp != null else ""
	var active_sp_id: String = SPManager.active_sp.sp_id if SPManager.active_sp != null else ""

	return {
		"unlocked_sps": saved_sps,
		"selected_sp_index": SPManager.selected_sp_index,
		"selected_sp_id": selected_sp_id,
		"active_sp_id": active_sp_id,
		"variants": SPManager.get_variant_choices(),
	}


func _serialize_quests() -> Dictionary:
	var completed: Array[Dictionary] = []
	for quest: QuestData in QuestManager.get_completed_quests():
		if quest == null:
			continue
		completed.append({
			"quest_id": quest.quest_id,
			"resource_path": quest.resource_path,
		})

	var active: Array[Dictionary] = []
	for quest: QuestData in QuestManager.get_active_quests():
		if quest == null:
			continue
		active.append({
			"quest_id": quest.quest_id,
			"resource_path": quest.resource_path,
			"progress": QuestManager.get_quest_progress(quest.quest_id),
		})

	return {
		"completed": completed,
		"active": active,
	}


# ── Deserialization helpers ──────────────────────────────

func _restore_inventory(inv_data: Dictionary) -> void:
	var known_keys: Dictionary = {}
	for existing_key: Variant in InventoryManager.resources.keys():
		var key_str: String = _as_string(existing_key)
		if not key_str.is_empty():
			known_keys[key_str] = true

	InventoryManager.resources.clear()
	InventoryManager.resources["minerai"] = 0
	InventoryManager.resources["gold"] = 0
	known_keys["minerai"] = true
	known_keys["gold"] = true

	var saved_resources: Variant = inv_data.get("resources", {})
	if saved_resources is Dictionary:
		var res_dict: Dictionary = saved_resources as Dictionary
		for key_var: Variant in res_dict.keys():
			var res_id: String = _as_string(key_var)
			if res_id.is_empty():
				continue
			InventoryManager.resources[res_id] = maxi(0, _to_int(res_dict[key_var], 0))
			known_keys[res_id] = true

	InventoryManager.weapon_upgrade_level = maxi(0, _to_int(inv_data.get("weapon_upgrade_level", 0), 0))

	var weapon_id: String = _as_string(inv_data.get("equipped_weapon_id", ""))
	var weapon_path: String = _as_string(inv_data.get("equipped_weapon_path", ""))
	var restored_weapon: WeaponData = null
	if not weapon_id.is_empty() or not weapon_path.is_empty():
		restored_weapon = _resolve_weapon_entry(weapon_id, weapon_path)
		if restored_weapon == null:
			push_warning("[SaveManager] Arme équipée introuvable (id='%s', path='%s') — repli sur l'arme de départ." % [
				weapon_id,
				weapon_path,
			])
			restored_weapon = _get_default_weapon()
	else:
		restored_weapon = _get_default_weapon()

	InventoryManager.equip_weapon(restored_weapon)

	owned_weapon_ids.clear()
	var raw_owned: Variant = inv_data.get("owned_weapon_ids", inv_data.get("owned_weapons", []))
	if raw_owned is Array:
		for item: Variant in raw_owned as Array:
			var resolved_owned: WeaponData = _resolve_weapon_entry_variant(item)
			if resolved_owned == null:
				push_warning("[SaveManager] Arme possédée introuvable ignorée : '%s'." % str(item))
				continue
			var owned_stem: String = _weapon_stem(resolved_owned)
			if not owned_stem.is_empty() and not owned_weapon_ids.has(owned_stem):
				owned_weapon_ids.append(owned_stem)

	var equipped_stem: String = _weapon_stem(restored_weapon)
	if not owned_weapon_ids.has(equipped_stem):
		owned_weapon_ids.append(equipped_stem)

	for key_var: Variant in known_keys.keys():
		var res_id: String = _as_string(key_var)
		if not res_id.is_empty():
			InventoryManager.resource_changed.emit(res_id, InventoryManager.get_resource(res_id))


func _restore_player(player_data: Dictionary) -> void:
	PlayerState.set_armor_level(_to_int(player_data.get("armor_level", 0), 0))
	PlayerState.restore_progression(
		_to_int(player_data.get("level", 1), 1),
		_to_int(player_data.get("xp", 0), 0),
		_read_stat_points(player_data.get("stat_points", {}))
	)

	PlayerState.is_dead = false

	var max_hp_val: int = maxi(1, PlayerState.max_hp)
	var saved_hp: int = _to_int(player_data.get("current_hp", max_hp_val), max_hp_val)
	PlayerState.current_hp = clampi(saved_hp, 1, max_hp_val)

	var max_potions_val: int = maxi(0, PlayerState.max_potions)
	var saved_potions: int = _to_int(player_data.get("current_potions", max_potions_val), max_potions_val)
	PlayerState.current_potions = clampi(saved_potions, 0, max_potions_val)

	PlayerState.hp_changed.emit(PlayerState.current_hp, PlayerState.max_hp)
	PlayerState.potions_changed.emit(PlayerState.current_potions, PlayerState.max_potions)


func _read_stat_points(raw_points: Variant) -> Dictionary:
	var points: Dictionary = {}
	if raw_points is Dictionary:
		for stat: StringName in ProgressionData.STATS:
			points[stat] = _to_int((raw_points as Dictionary).get(String(stat), 0), 0)
	return points


## Une partie d'avant les niveaux n'a pas d'expérience : elle reçoit celle de ses quêtes rendues.
func _grant_past_quest_xp() -> void:
	var past_xp: int = 0
	for quest: QuestData in QuestManager.get_completed_quests():
		if quest != null:
			past_xp += maxi(0, quest.reward_xp)
	PlayerState.restore_progression(1, past_xp, {})


func _restore_quests(quest_data: Dictionary) -> void:
	QuestManager._active_quests.clear()
	QuestManager._quest_progress.clear()
	QuestManager._completed_quests.clear()

	# Do NOT emit quest_completed during restore: avoids re-granting rewards or triggering SPManager/UI toasts.
	var raw_completed: Variant = quest_data.get("completed", [])
	if raw_completed is Array:
		for item: Variant in raw_completed as Array:
			var quest: QuestData = _resolve_quest_entry(item)
			if quest == null or quest.quest_id.is_empty():
				continue
			QuestManager.register_quest(quest)
			QuestManager._completed_quests[quest.quest_id] = quest

	var raw_active: Variant = quest_data.get("active", [])
	if raw_active is Array:
		for item: Variant in raw_active as Array:
			var quest: QuestData = _resolve_quest_entry(item)
			if quest == null or quest.quest_id.is_empty():
				continue
			QuestManager.register_quest(quest)
			if QuestManager.is_quest_completed(quest.quest_id):
				continue

			var raw_progress: Variant = 0
			if item is Dictionary:
				raw_progress = (item as Dictionary).get("progress", 0)
			var progress: int = clampi(_to_int(raw_progress, 0), 0, maxi(0, quest.required_amount))

			QuestManager._active_quests[quest.quest_id] = quest
			QuestManager._quest_progress[quest.quest_id] = progress
			QuestManager.quest_started.emit(quest)
			QuestManager.quest_updated.emit(quest, progress, quest.required_amount)

	QuestManager.quests_restored.emit()


func _restore_sps(sp_data: Dictionary) -> void:
	if SPManager.is_sp_active():
		SPManager.deactivate_sp()

	SPManager.unlocked_sps.clear()
	SPManager.unannounced_sps.clear()
	SPManager.restore_variant_choices(_read_variant_choices(sp_data.get("variants", {})))

	var raw_unlocked: Variant = sp_data.get("unlocked_sps", [])
	if raw_unlocked is Array:
		for item: Variant in raw_unlocked as Array:
			var sp: SPData = _resolve_sp_entry(item)
			if sp == null or sp.sp_id.is_empty():
				continue
			if not SPManager.is_sp_unlocked(sp.sp_id):
				SPManager.unlocked_sps.append(sp)
				SPManager.sp_unlocked.emit(sp)

	# Une quête déjà rendue donne sa carte, même si la récompense a été ajoutée après la sauvegarde.
	for quest: QuestData in QuestManager.get_completed_quests():
		if quest == null or quest.reward_sp_id.is_empty():
			continue
		var reward_sp: SPData = _resolve_sp_entry(quest.reward_sp_id)
		if reward_sp != null and not SPManager.is_sp_unlocked(reward_sp.sp_id):
			SPManager.unlocked_sps.append(reward_sp)
			SPManager.sp_unlocked.emit(reward_sp)
			SPManager.announce_sp(reward_sp)

	var selected_sp_id: String = _as_string(sp_data.get("selected_sp_id", ""))
	if SPManager.unlocked_sps.is_empty():
		SPManager.selected_sp_index = 0
		SPManager.selected_sp_changed.emit(null)
		return

	var target_index: int = -1
	if not selected_sp_id.is_empty():
		for i: int in range(SPManager.unlocked_sps.size()):
			var candidate: SPData = SPManager.unlocked_sps[i]
			if candidate != null and candidate.sp_id == selected_sp_id:
				target_index = i
				break

	if target_index == -1:
		var saved_index: int = _to_int(sp_data.get("selected_sp_index", 0), 0)
		target_index = clampi(saved_index, 0, SPManager.unlocked_sps.size() - 1)

	SPManager.selected_sp_index = target_index
	SPManager.selected_sp_changed.emit(SPManager.unlocked_sps[SPManager.selected_sp_index])

	var active_sp_id: String = _as_string(sp_data.get("active_sp_id", ""))
	if SPManager.is_sp_unlocked(active_sp_id):
		SPManager.toggle_sp(active_sp_id)


## Une ancienne partie n'a pas ce champ : elle garde les versions de départ.
func _read_variant_choices(raw_choices: Variant) -> Dictionary[String, String]:
	var choices: Dictionary[String, String] = {}
	if raw_choices is Dictionary:
		for key: Variant in raw_choices as Dictionary:
			var variant_id: String = _as_string((raw_choices as Dictionary)[key])
			if not variant_id.is_empty():
				choices[_as_string(key)] = variant_id
	return choices


# ── Resolution & utility helpers ─────────────────────────

func _resolve_sp_entry(item: Variant) -> SPData:
	var sp_id: String = ""
	var res_path: String = ""

	if item is Dictionary:
		var entry: Dictionary = item as Dictionary
		sp_id = _as_string(entry.get("sp_id", entry.get("id", "")))
		res_path = _as_string(entry.get("resource_path", entry.get("path", "")))
	elif item is String or item is StringName:
		var text: String = _as_string(item)
		if text.begins_with("res://"):
			res_path = text
		else:
			sp_id = text

	if not sp_id.is_empty():
		var known_sp: SPData = SPManager.get_sp(sp_id)
		if known_sp != null:
			return known_sp

	if not res_path.is_empty() and ResourceLoader.exists(res_path):
		var loaded_sp: SPData = ResourceLoader.load(res_path) as SPData
		if loaded_sp != null:
			SPManager.register_sp(loaded_sp)
			return loaded_sp

	return null


func _resolve_quest_entry(item: Variant) -> QuestData:
	var quest_id: String = ""
	var res_path: String = ""

	if item is Dictionary:
		var entry: Dictionary = item as Dictionary
		quest_id = _as_string(entry.get("quest_id", entry.get("id", "")))
		res_path = _as_string(entry.get("resource_path", entry.get("path", "")))
	elif item is String or item is StringName:
		var text: String = _as_string(item)
		if text.begins_with("res://"):
			res_path = text
		else:
			quest_id = text

	if not quest_id.is_empty():
		var known_in_qm: QuestData = QuestManager.get_quest_data(quest_id)
		if known_in_qm != null:
			return known_in_qm


	if not res_path.is_empty() and ResourceLoader.exists(res_path):
		var loaded: QuestData = ResourceLoader.load(res_path) as QuestData
		if loaded != null and (quest_id.is_empty() or loaded.quest_id == quest_id):
			return loaded

	return null


func _resolve_weapon_entry_variant(item: Variant) -> WeaponData:
	if item is WeaponData:
		return item as WeaponData
	if item is Dictionary:
		var entry: Dictionary = item as Dictionary
		var w_id: String = _as_string(entry.get("weapon_id", entry.get("id", "")))
		var w_path: String = _as_string(entry.get("resource_path", entry.get("path", "")))
		return _resolve_weapon_entry(w_id, w_path)
	if item is String or item is StringName:
		var text: String = _as_string(item)
		if text.begins_with("res://"):
			return _resolve_weapon_entry("", text)
		return _resolve_weapon_entry(text, "")
	return null


## Cherche l'arme par identifiant, puis par chemin. Renvoie [code]null[/code] si elle n'existe plus.
func _resolve_weapon_entry(weapon_id: String, res_path: String) -> WeaponData:
	var weapon: WeaponData = GameData.get_weapon(_normalize_weapon_id(weapon_id))
	if weapon == null:
		weapon = GameData.get_weapon(res_path.strip_edges())
	return weapon


func _get_default_weapon() -> WeaponData:
	return GameData.get_weapon(DEFAULT_WEAPON_ID)


func _get_current_scene_path() -> String:
	var current_scene: Node = get_tree().current_scene
	if current_scene != null:
		var current_path: String = current_scene.scene_file_path
		if not current_path.is_empty():
			return sanitize_scene_path(current_path)
	return sanitize_scene_path(last_scene_path)


func _preserve_audio_settings() -> void:
	AudioManager.save_audio_settings()
	save_music_volume()


func _weapon_stem(weapon: WeaponData) -> String:
	if weapon == null:
		return ""
	if not weapon.resource_path.is_empty():
		return weapon.resource_path.get_file().get_basename()
	return String(weapon.name).strip_edges()


func _normalize_weapon_id(raw_id: String) -> String:
	var trimmed: String = raw_id.strip_edges()
	if trimmed.is_empty():
		return ""
	if trimmed.begins_with("res://") or trimmed.ends_with(".tres"):
		return trimmed.get_file().get_basename()
	return trimmed


func _to_int(value: Variant, default_val: int = 0) -> int:
	if value is int:
		return value as int
	if value is float:
		return int(value as float)
	if value is String:
		var text: String = (value as String).strip_edges()
		if text.is_valid_int():
			return text.to_int()
		if text.is_valid_float():
			return int(text.to_float())
	return default_val


func _as_string(value: Variant, default_val: String = "") -> String:
	if value is String:
		return value as String
	if value is StringName:
		return String(value as StringName)
	return default_val


func _has_music_volume_in_settings() -> bool:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return false
	return config.has_section_key(SETTINGS_AUDIO_SECTION, KEY_MUSIC_VOLUME)


func _to_float(value: Variant, default_val: float = 0.0) -> float:
	if value is float:
		return value as float
	if value is int:
		return float(value as int)
	if value is String:
		var text: String = (value as String).strip_edges()
		if text.is_valid_float():
			return text.to_float()
	return default_val
