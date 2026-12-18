## Global singleton managing active and completed quests.
##
## Register as an Autoload named "QuestManager" in:
##   Project → Project Settings → Globals → Autoload
##   Path: res://autoloads/quest_manager.gd
extends Node

# ── Signals ──────────────────────────────────────────────
signal quest_started(quest: QuestData)
signal quest_updated(quest: QuestData, current: int, required: int)
signal quest_completed(quest: QuestData)
signal quests_restored

# ── Constants ────────────────────────────────────────────
const QUEST_FOLDER: String = "res://data/quests/"
const DEFAULT_QUEST_PATHS: PackedStringArray = [
	"res://data/quests/test_mannequin.tres",
	"res://data/quests/quest_brutes.tres",
	"res://data/quests/quest_f1_mushnub.tres",
	"res://data/quests/quest_f1_orc.tres",
	"res://data/quests/quest_f1_boss.tres",
	"res://data/quests/quest_f2_warrior.tres",
	"res://data/quests/quest_f2_mage.tres",
	"res://data/quests/quest_f2_boss.tres",
]

# ── Internal state ───────────────────────────────────────
## quest_id (String) -> QuestData (catalog of known quests for save/load lookup)
var _known_quests: Dictionary = {}
## quest_id (String) -> QuestData
var _active_quests: Dictionary = {}
## quest_id (String) -> int
var _quest_progress: Dictionary = {}
## quest_id (String) -> QuestData
var _completed_quests: Dictionary = {}


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	_load_known_quests()


# ── Public API ───────────────────────────────────────────

## Registers a [QuestData] asset in the known catalog for save/load resolution.
func register_quest(quest: QuestData) -> void:
	if quest == null or quest.quest_id.is_empty():
		return
	_known_quests[quest.quest_id] = quest


## Returns the registered [QuestData] for [param quest_id], or [code]null[/code].
func get_quest_data(quest_id: String) -> QuestData:
	if _known_quests.has(quest_id):
		return _known_quests[quest_id] as QuestData
	return null


## Starts tracking [param quest] if valid and not already active or completed.
func start_quest(quest: QuestData) -> void:
	if quest == null:
		push_warning("[QuestManager] Impossible de démarrer une quête null.")
		return

	if quest.quest_id.is_empty():
		push_warning("[QuestManager] Quête '%s' ignorée : quest_id vide." % quest.title)
		return

	register_quest(quest)

	if is_quest_completed(quest.quest_id):
		print("[QuestManager] Quête déjà terminée : %s (%s)" % [quest.title, quest.quest_id])
		return

	if _active_quests.has(quest.quest_id):
		print("[QuestManager] Quête déjà active : %s (%s)" % [quest.title, quest.quest_id])
		return

	if not is_quest_unlocked(quest.quest_id):
		push_warning("[QuestManager] Quête '%s' verrouillée : étage requis %d ou prérequis '%s' non terminé." % [
			quest.title,
			quest.required_floor,
			quest.prerequisite_quest_id,
		])
		return

	_active_quests[quest.quest_id] = quest
	_quest_progress[quest.quest_id] = 0

	print("[QuestManager] Quête démarrée : '%s' — Objectif : %s (0/%d)" % [
		quest.title,
		quest.target_id,
		quest.required_amount,
	])
	quest_started.emit(quest)


## Notifies all active quests that an enemy with [param enemy_id] was killed.
func notify_enemy_killed(enemy_id: String) -> void:
	if enemy_id.is_empty():
		return

	# Snapshot des clés car une mise à jour peut itérer sur plusieurs quêtes actives.
	var active_ids: Array = _active_quests.keys()
	for id_variant: Variant in active_ids:
		var quest_id: String = id_variant as String
		var quest: QuestData = _active_quests[quest_id] as QuestData
		if quest.target_id != enemy_id:
			continue

		var previous: int = _quest_progress[quest_id] as int
		if previous >= quest.required_amount:
			continue

		var current: int = mini(previous + 1, quest.required_amount)
		_quest_progress[quest_id] = current

		print("[QuestManager] Progression '%s' : %d/%d (%s)" % [
			quest.title,
			current,
			quest.required_amount,
			enemy_id,
		])
		quest_updated.emit(quest, current, quest.required_amount)

		if current >= quest.required_amount:
			print("[QuestManager] Objectifs atteints pour '%s' — retourne voir le PNJ pour valider !" % quest.title)


## Returns [code]true[/code] if the quest matching [param quest_id] has been completed.
func is_quest_completed(quest_id: String) -> bool:
	return _completed_quests.has(quest_id)


## Returns [code]true[/code] if the quest matching [param quest_id] is currently active.
func is_quest_active(quest_id: String) -> bool:
	return _active_quests.has(quest_id)


## Returns [code]true[/code] if [param quest_id] is active and has reached its required kill count.
func is_quest_ready_to_turn_in(quest_id: String) -> bool:
	if not _active_quests.has(quest_id):
		return false
	var quest: QuestData = _active_quests[quest_id] as QuestData
	if quest == null:
		return false
	return get_quest_progress(quest_id) >= quest.required_amount


## Completes [param quest_id] and grants its rewards if it is ready to turn in.
func turn_in_quest(quest_id: String) -> bool:
	if not is_quest_ready_to_turn_in(quest_id):
		return false
	var quest: QuestData = _active_quests[quest_id] as QuestData
	_complete_quest(quest)
	return true


## Returns [code]true[/code] if [param quest_id]'s required floor is unlocked and its prerequisite (if any) is completed.
func is_quest_unlocked(quest_id: String) -> bool:
	if quest_id.is_empty():
		return false
	var quest: QuestData = get_quest_data(quest_id)
	if quest == null:
		return false
	if not PlayerState.is_floor_unlocked(quest.required_floor):
		return false
	if quest.prerequisite_quest_id.is_empty():
		return true
	return is_quest_completed(quest.prerequisite_quest_id)


## Filters [param quest_pool] to unlocked quests that are neither active nor completed.
func get_available_quests(quest_pool: Array[QuestData]) -> Array[QuestData]:
	var result: Array[QuestData] = []
	for quest: QuestData in quest_pool:
		if quest == null or quest.quest_id.is_empty():
			continue
		register_quest(quest)
		if is_quest_unlocked(quest.quest_id) \
				and not is_quest_completed(quest.quest_id) \
				and not is_quest_active(quest.quest_id):
			result.append(quest)
	return result


## Returns the first available (unlocked, not active, not completed) quest in [param quest_pool], or [code]null[/code].
func get_next_available_quest(quest_pool: Array[QuestData]) -> QuestData:
	var available: Array[QuestData] = get_available_quests(quest_pool)
	if available.is_empty():
		return null
	return available[0]


## Returns all unlocked quests from [param quest_pool], or from all known quests if [param quest_pool] is empty.
func get_unlocked_quests(quest_pool: Array[QuestData] = []) -> Array[QuestData]:
	var result: Array[QuestData] = []
	if quest_pool.is_empty():
		for quest_variant: Variant in _known_quests.values():
			var quest: QuestData = quest_variant as QuestData
			if quest != null and is_quest_unlocked(quest.quest_id):
				result.append(quest)
		return result

	for quest: QuestData in quest_pool:
		if quest == null or quest.quest_id.is_empty():
			continue
		register_quest(quest)
		if is_quest_unlocked(quest.quest_id):
			result.append(quest)
	return result


## Returns the current kill count for an active quest, or 0 if not active.
func get_quest_progress(quest_id: String) -> int:
	if _quest_progress.has(quest_id):
		return _quest_progress[quest_id] as int
	return 0


## Returns a snapshot array of all currently active [QuestData] quests.
func get_active_quests() -> Array[QuestData]:
	var result: Array[QuestData] = []
	for quest_variant: Variant in _active_quests.values():
		var quest: QuestData = quest_variant as QuestData
		if quest != null:
			result.append(quest)
	return result


## Returns a snapshot array of all completed [QuestData] quests.
func get_completed_quests() -> Array[QuestData]:
	var result: Array[QuestData] = []
	for quest_variant: Variant in _completed_quests.values():
		var quest: QuestData = quest_variant as QuestData
		if quest != null:
			result.append(quest)
	return result


## Returns a snapshot array of active quest IDs (useful for SaveManager).
func get_active_quest_ids() -> Array[String]:
	var result: Array[String] = []
	for id_variant: Variant in _active_quests.keys():
		result.append(id_variant as String)
	return result


## Returns a snapshot array of completed quest IDs (useful for SaveManager).
func get_completed_quest_ids() -> Array[String]:
	var result: Array[String] = []
	for id_variant: Variant in _completed_quests.keys():
		result.append(id_variant as String)
	return result


## Returns a copy of quest_id -> progress dictionary (useful for SaveManager).
func get_quest_progress_map() -> Dictionary:
	return _quest_progress.duplicate()


## Clears all active and completed quest states.
func clear_all_quests() -> void:
	_active_quests.clear()
	_quest_progress.clear()
	_completed_quests.clear()


## Restores active and completed quests from saved data without re-granting completion rewards.
## [param active_list] accepts entries as Dictionary ({"quest_id": String, "progress": int, ...}),
## String (quest_id), or QuestData.
## [param completed_ids] accepts entries as String (quest_id), Dictionary, or QuestData.
func restore_quest_state(active_list: Array, completed_ids: Array) -> void:
	clear_all_quests()

	for entry: Variant in completed_ids:
		var quest: QuestData = _resolve_quest_entry(entry)
		if quest != null and not quest.quest_id.is_empty():
			_completed_quests[quest.quest_id] = quest

	for entry: Variant in active_list:
		var quest: QuestData = _resolve_quest_entry(entry)
		if quest == null or quest.quest_id.is_empty():
			continue
		if _completed_quests.has(quest.quest_id):
			continue

		var progress: int = 0
		if entry is Dictionary:
			var entry_dict: Dictionary = entry as Dictionary
			progress = int(entry_dict.get("progress", 0))
		progress = clampi(progress, 0, quest.required_amount)

		_active_quests[quest.quest_id] = quest
		_quest_progress[quest.quest_id] = progress
		quest_started.emit(quest)
		quest_updated.emit(quest, progress, quest.required_amount)

	quests_restored.emit()


# ── Internals ────────────────────────────────────────────

func _complete_quest(quest: QuestData) -> void:
	_active_quests.erase(quest.quest_id)
	_quest_progress.erase(quest.quest_id)
	_completed_quests[quest.quest_id] = quest

	if quest.reward_sp_id.is_empty():
		print("[QuestManager] Quête terminée : '%s' !" % quest.title)
	else:
		print("[QuestManager] Quête terminée : '%s' ! SP débloquée : '%s'" % [
			quest.title,
			quest.reward_sp_id,
		])

	if quest.reward_mineral_amount > 0:
		InventoryManager.add_resource("minerai", quest.reward_mineral_amount)
		print("[QuestManager] Récompense de quête : +%d minerai(s) pour '%s' !" % [
			quest.reward_mineral_amount,
			quest.title,
		])

	if quest.reward_gold > 0:
		var inv_manager: Node = get_node_or_null("/root/InventoryManager")
		var player_state: Node = get_node_or_null("/root/PlayerState")
		if inv_manager != null and inv_manager.has_method(&"add_gold"):
			inv_manager.call(&"add_gold", quest.reward_gold)
		elif player_state != null and player_state.has_method(&"add_gold"):
			player_state.call(&"add_gold", quest.reward_gold)
		elif inv_manager != null and inv_manager.has_method(&"add_resource"):
			inv_manager.call(&"add_resource", "gold", quest.reward_gold)
		print("[QuestManager] Récompense de quête : +%d or pour '%s' !" % [
			quest.reward_gold,
			quest.title,
		])

	if quest.reward_xp > 0:
		var player_state: Node = get_node_or_null("/root/PlayerState")
		if player_state != null and player_state.has_method(&"add_xp"):
			player_state.call(&"add_xp", quest.reward_xp)
		elif player_state != null and player_state.has_method(&"gain_xp"):
			player_state.call(&"gain_xp", quest.reward_xp)
		else:
			print("[QuestManager] Récompense de quête : +%d XP pour '%s' !" % [
				quest.reward_xp,
				quest.title,
			])

	quest_completed.emit(quest)


func _resolve_quest_entry(entry: Variant) -> QuestData:
	if entry is QuestData:
		var q: QuestData = entry as QuestData
		register_quest(q)
		return q

	if entry is String or entry is StringName:
		var q_id: String = String(entry)
		return get_quest_data(q_id)

	if entry is Dictionary:
		var dict: Dictionary = entry as Dictionary
		var q_id: String = String(dict.get("quest_id", dict.get("id", "")))
		var res_path: String = String(dict.get("resource_path", dict.get("path", "")))
		if not q_id.is_empty():
			var known: QuestData = get_quest_data(q_id)
			if known != null:
				return known
		if not res_path.is_empty() and ResourceLoader.exists(res_path):
			var loaded: QuestData = load(res_path) as QuestData
			if loaded != null:
				register_quest(loaded)
				return loaded

	return null


func _load_known_quests() -> void:
	for path: String in DEFAULT_QUEST_PATHS:
		if ResourceLoader.exists(path):
			var quest: QuestData = load(path) as QuestData
			register_quest(quest)

	var dir: DirAccess = DirAccess.open(QUEST_FOLDER)
	if dir == null:
		return

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir():
			var clean_name: String = file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres"):
				var quest: QuestData = load(QUEST_FOLDER + clean_name) as QuestData
				register_quest(quest)
		file_name = dir.get_next()
	dir.list_dir_end()
