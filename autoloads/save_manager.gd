## Global singleton managing local JSON save/load persistence across sessions.
##
## Register as an Autoload named "SaveManager" in project.godot:
##   SaveManager="*res://autoloads/save_manager.gd"
extends Node

# ── Signals ──────────────────────────────────────────────
signal game_saved()
signal game_loaded()

# ── Constants ────────────────────────────────────────────
const SAVE_PATH: String = "user://savegame.save"
const QUEST_FOLDER: String = "res://data/quests/"
const WEAPON_FOLDER: String = "res://data/weapons/"


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	call_deferred(&"load_game")


# ── Public API ───────────────────────────────────────────

## Serializes inventory, weapon upgrade, player state, SPs, and quests to JSON.
func save_game() -> void:
	var data: Dictionary = {
		"version": 1,
		"inventory": _serialize_inventory(),
		"player": _serialize_player(),
		"sp": _serialize_sps(),
		"quests": _serialize_quests(),
	}

	var json_text: String = JSON.stringify(data, "\t")
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("[SaveManager] Impossible d'ouvrir '%s' en écriture (erreur %d)." % [
			SAVE_PATH,
			FileAccess.get_open_error(),
		])
		return

	file.store_string(json_text)
	file.close()
	print("[SaveManager] Partie sauvegardée (%s)." % SAVE_PATH)
	game_saved.emit()


## Loads the save file if present and restores all Autoload states.
func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("[SaveManager] Impossible d'ouvrir '%s' en lecture (erreur %d)." % [
			SAVE_PATH,
			FileAccess.get_open_error(),
		])
		return false

	var content: String = file.get_as_text()
	file.close()

	if content.strip_edges().is_empty():
		push_warning("[SaveManager] Fichier de sauvegarde vide : %s" % SAVE_PATH)
		return false

	var parsed: Variant = JSON.parse_string(content)
	if not (parsed is Dictionary):
		push_warning("[SaveManager] Sauvegarde corrompue ou format JSON invalide : %s" % SAVE_PATH)
		return false

	var data: Dictionary = parsed as Dictionary

	if data.has("inventory") and data["inventory"] is Dictionary:
		_restore_inventory(data["inventory"] as Dictionary)

	if data.has("player") and data["player"] is Dictionary:
		_restore_player(data["player"] as Dictionary)

	# Restore quests before SPs so SPManager._on_quest_completed does not alter saved SP order.
	if data.has("quests") and data["quests"] is Dictionary:
		_restore_quests(data["quests"] as Dictionary)

	if data.has("sp") and data["sp"] is Dictionary:
		_restore_sps(data["sp"] as Dictionary)

	print("[SaveManager] Partie chargée (%s)." % SAVE_PATH)
	game_loaded.emit()
	return true


## Deletes the local save file if it exists.
func delete_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		print("[SaveManager] Aucune sauvegarde à supprimer (%s)." % SAVE_PATH)
		return

	var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if err == OK:
		print("[SaveManager] Sauvegarde supprimée (%s)." % SAVE_PATH)
	else:
		push_warning("[SaveManager] Échec de suppression de '%s' (erreur %d)." % [SAVE_PATH, err])


# ── Serialization helpers ────────────────────────────────

func _serialize_inventory() -> Dictionary:
	var inv_dict: Dictionary = {
		"resources": InventoryManager.resources.duplicate(true),
		"weapon_upgrade_level": InventoryManager.weapon_upgrade_level,
	}
	var current_weapon: WeaponData = _get_current_equipped_weapon()
	if current_weapon != null:
		inv_dict["equipped_weapon_id"] = current_weapon.resource_path.get_file().get_basename()
		inv_dict["equipped_weapon_path"] = current_weapon.resource_path
	return inv_dict


func _serialize_player() -> Dictionary:
	var raw_armor: Variant = PlayerState.get(&"armor_level")
	var armor_level: int = int(raw_armor) if raw_armor != null else 0
	return {
		"armor_level": armor_level,
		"current_hp": PlayerState.current_hp,
		"current_potions": PlayerState.current_potions,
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

	return {
		"unlocked_sps": saved_sps,
		"selected_sp_index": SPManager.selected_sp_index,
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
		known_keys[str(existing_key)] = true

	InventoryManager.resources.clear()
	InventoryManager.resources["minerai"] = 0
	InventoryManager.resources["gold"] = 0
	known_keys["minerai"] = true
	known_keys["gold"] = true

	var saved_resources: Variant = inv_data.get("resources", {})
	if saved_resources is Dictionary:
		var res_dict: Dictionary = saved_resources as Dictionary
		for key_var: Variant in res_dict.keys():
			var res_id: String = str(key_var)
			if res_id.is_empty():
				continue
			InventoryManager.resources[res_id] = maxi(0, int(res_dict[key_var]))
			known_keys[res_id] = true

	InventoryManager.weapon_upgrade_level = maxi(0, int(inv_data.get("weapon_upgrade_level", 0)))

	var weapon_id: String = str(inv_data.get("equipped_weapon_id", ""))
	var weapon_path: String = str(inv_data.get("equipped_weapon_path", ""))
	if not weapon_id.is_empty() or not weapon_path.is_empty():
		var restored_weapon: WeaponData = _resolve_weapon_entry(weapon_id, weapon_path)
		if restored_weapon != null:
			_apply_restored_weapon(restored_weapon)

	for key_var: Variant in known_keys.keys():
		var res_id: String = str(key_var)
		InventoryManager.resource_changed.emit(res_id, InventoryManager.get_resource(res_id))


func _restore_player(player_data: Dictionary) -> void:
	var saved_armor_level: int = maxi(0, int(player_data.get("armor_level", 0)))
	if PlayerState.has_method(&"set_armor_level"):
		PlayerState.call(&"set_armor_level", saved_armor_level)
	elif PlayerState.get(&"armor_level") != null:
		PlayerState.set(&"armor_level", saved_armor_level)

	PlayerState.is_dead = false

	var max_hp_val: int = maxi(1, PlayerState.max_hp)
	var saved_hp: int = int(player_data.get("current_hp", max_hp_val))
	PlayerState.current_hp = clampi(saved_hp, 1, max_hp_val)

	var max_potions_val: int = maxi(0, PlayerState.max_potions)
	var saved_potions: int = int(player_data.get("current_potions", max_potions_val))
	PlayerState.current_potions = clampi(saved_potions, 0, max_potions_val)

	PlayerState.hp_changed.emit(PlayerState.current_hp, PlayerState.max_hp)
	PlayerState.potions_changed.emit(PlayerState.current_potions, PlayerState.max_potions)


func _restore_quests(quest_data: Dictionary) -> void:
	QuestManager._active_quests.clear()
	QuestManager._quest_progress.clear()
	QuestManager._completed_quests.clear()

	var raw_completed: Variant = quest_data.get("completed", [])
	if raw_completed is Array:
		for item: Variant in raw_completed as Array:
			var quest: QuestData = _resolve_quest_entry(item)
			if quest == null or quest.quest_id.is_empty():
				continue
			QuestManager.register_quest(quest)
			QuestManager._completed_quests[quest.quest_id] = quest
			QuestManager.quest_completed.emit(quest)

	var raw_active: Variant = quest_data.get("active", [])
	if raw_active is Array:
		for item: Variant in raw_active as Array:
			if not (item is Dictionary):
				continue
			var entry: Dictionary = item as Dictionary
			var quest: QuestData = _resolve_quest_entry(entry)
			if quest == null or quest.quest_id.is_empty():
				continue
			QuestManager.register_quest(quest)
			if QuestManager.is_quest_completed(quest.quest_id):
				continue

			var progress: int = clampi(int(entry.get("progress", 0)), 0, maxi(0, quest.required_amount))
			QuestManager._active_quests[quest.quest_id] = quest
			QuestManager._quest_progress[quest.quest_id] = progress
			QuestManager.quest_started.emit(quest)
			QuestManager.quest_updated.emit(quest, progress, quest.required_amount)

	QuestManager.quests_restored.emit()


func _restore_sps(sp_data: Dictionary) -> void:
	if SPManager.is_sp_active():
		SPManager.deactivate_sp()

	SPManager.unlocked_sps.clear()

	var raw_unlocked: Variant = sp_data.get("unlocked_sps", [])
	if raw_unlocked is Array:
		for item: Variant in raw_unlocked as Array:
			var sp: SPData = _resolve_sp_entry(item)
			if sp == null or sp.sp_id.is_empty():
				continue
			if not SPManager.is_sp_unlocked(sp.sp_id):
				SPManager.unlocked_sps.append(sp)
				SPManager.sp_unlocked.emit(sp)

	var saved_index: int = int(sp_data.get("selected_sp_index", 0))
	if SPManager.unlocked_sps.is_empty():
		SPManager.selected_sp_index = 0
		SPManager.selected_sp_changed.emit(null)
	else:
		SPManager.selected_sp_index = clampi(saved_index, 0, SPManager.unlocked_sps.size() - 1)
		SPManager.selected_sp_changed.emit(SPManager.unlocked_sps[SPManager.selected_sp_index])


func _resolve_sp_entry(item: Variant) -> SPData:
	var sp_id: String = ""
	var res_path: String = ""

	if item is Dictionary:
		var entry: Dictionary = item as Dictionary
		sp_id = str(entry.get("sp_id", ""))
		res_path = str(entry.get("resource_path", ""))
	elif item is String:
		var text: String = item as String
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
		quest_id = str(entry.get("quest_id", ""))
		res_path = str(entry.get("resource_path", ""))
	elif item is String:
		var text: String = item as String
		if text.begins_with("res://"):
			res_path = text
		else:
			quest_id = text

	if not res_path.is_empty() and ResourceLoader.exists(res_path):
		var loaded: QuestData = ResourceLoader.load(res_path) as QuestData
		if loaded != null and (quest_id.is_empty() or loaded.quest_id == quest_id):
			return loaded

	if quest_id.is_empty():
		return null

	var dir: DirAccess = DirAccess.open(QUEST_FOLDER)
	if dir == null:
		return null

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir():
			var clean_name: String = file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres"):
				var candidate: QuestData = ResourceLoader.load(QUEST_FOLDER + clean_name) as QuestData
				if candidate != null and candidate.quest_id == quest_id:
					dir.list_dir_end()
					return candidate
		file_name = dir.get_next()
	dir.list_dir_end()
	return null


func _get_current_equipped_weapon() -> WeaponData:
	var tree: SceneTree = get_tree()
	if tree != null:
		var player: Node = tree.get_first_node_in_group(&"player")
		if player != null:
			for child: Node in player.get_children():
				if child is WeaponManager:
					var wm: WeaponManager = child as WeaponManager
					var wm_current: Variant = wm.get(&"current_weapon")
					if wm_current is WeaponData:
						return wm_current as WeaponData
					var wm_weapon: Variant = wm.get(&"weapon_data")
					if wm_weapon is WeaponData:
						return wm_weapon as WeaponData
					var wm_equipped: Variant = wm.get(&"equipped_weapon")
					if wm_equipped is WeaponData:
						return wm_equipped as WeaponData

	var inv_weapon: Variant = InventoryManager.get(&"equipped_weapon")
	if inv_weapon is WeaponData:
		return inv_weapon as WeaponData

	var game_data: Node = get_node_or_null("/root/GameData")
	if game_data != null:
		var gd_weapon: Variant = game_data.get(&"equipped_weapon")
		if gd_weapon is WeaponData:
			return gd_weapon as WeaponData

	return null


func _resolve_weapon_entry(weapon_id: String, res_path: String) -> WeaponData:
	var game_data: Node = get_node_or_null("/root/GameData")

	if not weapon_id.is_empty():
		if game_data != null and game_data.has_method(&"get_weapon"):
			var known: Variant = game_data.call(&"get_weapon", weapon_id)
			if known is WeaponData:
				return known as WeaponData

		var candidate_path: String = WEAPON_FOLDER + weapon_id + ".tres"
		if ResourceLoader.exists(candidate_path):
			var loaded_by_id: WeaponData = ResourceLoader.load(candidate_path) as WeaponData
			if loaded_by_id != null:
				return loaded_by_id

	if not res_path.is_empty():
		if game_data != null and game_data.has_method(&"get_weapon"):
			var by_path: Variant = game_data.call(&"get_weapon", res_path)
			if by_path is WeaponData:
				return by_path as WeaponData
		if ResourceLoader.exists(res_path):
			var loaded: WeaponData = ResourceLoader.load(res_path) as WeaponData
			if loaded != null:
				return loaded

	return null


func _apply_restored_weapon(weapon: WeaponData) -> void:
	if weapon == null:
		return

	var game_data: Node = get_node_or_null("/root/GameData")
	if game_data != null:
		game_data.set(&"equipped_weapon", weapon)

	if InventoryManager.has_method(&"equip_weapon"):
		InventoryManager.call(&"equip_weapon", weapon)
	elif InventoryManager.get(&"equipped_weapon") != null:
		InventoryManager.set(&"equipped_weapon", weapon)

	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var player: Node = tree.get_first_node_in_group(&"player")
	if player == null:
		return
	for child: Node in player.get_children():
		if child is WeaponManager:
			var wm: WeaponManager = child as WeaponManager
			if wm.has_method(&"equip_weapon"):
				wm.call(&"equip_weapon", weapon)
			elif wm.get(&"weapon_data") != null:
				wm.set(&"weapon_data", weapon)
			elif wm.get(&"equipped_weapon") != null:
				wm.set(&"equipped_weapon", weapon)
			break
