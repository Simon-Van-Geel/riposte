## Quest-giver NPC with an Area3D interaction zone ([E] to talk).
class_name QuestNPC
extends BaseNPC

## Quêtes de ce PNJ. Vide : toutes celles de la progression, dans l'ordre des étages.
@export var assigned_quest_ids: Array[String] = []

@onready var _quest_indicator: QuestIndicator = $QuestIndicator


func _ready() -> void:
	super()
	_key_actions = {KEY_E: _interact}
	_refresh_quest_indicator()
	QuestManager.quest_started.connect(_on_quest_state_changed)
	QuestManager.quest_updated.connect(_on_quest_progress_changed)
	QuestManager.quest_completed.connect(_on_quest_state_changed)
	QuestManager.quests_restored.connect(_refresh)
	PlayerState.floor_unlocked.connect(_on_floor_unlocked)


func _interact() -> void:
	var pool: Array[QuestData] = _get_quest_pool()
	if pool.is_empty():
		print("[%s] Je n'ai aucune quête disponible pour le moment." % npc_name)
		return

	for quest: QuestData in pool:
		if QuestManager.is_quest_ready_to_turn_in(quest.quest_id):
			if QuestManager.turn_in_quest(quest.quest_id):
				print("[%s] Quête '%s' validée ! Voici ta récompense." % [npc_name, quest.title])
				SaveManager.save_game()
				_refresh()
			return

	for quest: QuestData in pool:
		if QuestManager.is_quest_active(quest.quest_id):
			var progress: int = QuestManager.get_quest_progress(quest.quest_id)
			print("[%s] Quête '%s' déjà active (%d/%d). Va dans le donjon !" % [
				npc_name,
				quest.title,
				progress,
				quest.required_amount,
			])
			return

	var next_quest: QuestData = QuestManager.get_next_available_quest(pool)
	if next_quest != null:
		print("[%s] Je te confie la quête '%s' !" % [npc_name, next_quest.title])
		QuestManager.start_quest(next_quest)
		_refresh()
		return

	var all_completed: bool = true
	for quest: QuestData in pool:
		if not QuestManager.is_quest_completed(quest.quest_id):
			all_completed = false
			break

	if all_completed:
		print("[%s] Bravo ! Tu as terminé toutes mes quêtes." % npc_name)
	else:
		print("[%s] Termine d'abord les prérequis pour débloquer la suite." % npc_name)
	_refresh_quest_indicator()


func _get_quest_pool() -> Array[QuestData]:
	if assigned_quest_ids.is_empty():
		return GameData.get_progression_quests()
	var pool: Array[QuestData] = []
	for quest_id: String in assigned_quest_ids:
		var quest: QuestData = GameData.get_quest(quest_id)
		if quest != null:
			pool.append(quest)
	return pool


func _on_quest_state_changed(_quest: QuestData) -> void:
	_refresh()


func _on_quest_progress_changed(_quest: QuestData, _current: int, _required: int) -> void:
	_refresh()


func _on_floor_unlocked(_floor_index: int) -> void:
	_refresh()


func _refresh() -> void:
	_refresh_label()
	_refresh_quest_indicator()


func _refresh_quest_indicator() -> void:
	_quest_indicator.refresh(_compute_quest_indicator_state())


func _compute_quest_indicator_state() -> StringName:
	var pool: Array[QuestData] = _get_quest_pool()
	if pool.is_empty():
		return &"none"

	for quest: QuestData in pool:
		if QuestManager.is_quest_ready_to_turn_in(quest.quest_id):
			return &"ready"

	for quest: QuestData in pool:
		if QuestManager.is_quest_active(quest.quest_id):
			return &"in_progress"

	if QuestManager.get_next_available_quest(pool) != null:
		return &"available"

	return &"none"


func _refresh_label() -> void:
	if not _player_in_zone:
		_label_3d.text = npc_name
		return
	if _has_ready_quest():
		_label_3d.text = "%s\n[E] Rendre la quête" % npc_name
	else:
		_label_3d.text = "%s\n[E] Parler" % npc_name


func _has_ready_quest() -> bool:
	for quest: QuestData in _get_quest_pool():
		if QuestManager.is_quest_ready_to_turn_in(quest.quest_id):
			return true
	return false
