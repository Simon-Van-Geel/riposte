## Quest-giver NPC with an Area3D interaction zone ([E] to talk).
class_name QuestNPC
extends StaticBody3D

const DEFAULT_IDLE_ANIM_PATH: String = "res://assets/models/players/anims/Idle_A.res"
const FLOOR1_QUEST_CHAIN_PATHS: PackedStringArray = [
	"res://data/quests/quest_f1_mushnub.tres",
	"res://data/quests/quest_f1_orc.tres",
	"res://data/quests/quest_f1_boss.tres",
]
const FLOOR2_QUEST_CHAIN_PATHS: PackedStringArray = [
	"res://data/quests/quest_f2_warrior.tres",
	"res://data/quests/quest_f2_mage.tres",
	"res://data/quests/quest_f2_boss.tres",
]

# ── Inspector configuration ──────────────────────────────
@export var npc_name: String = "Maître des Quêtes"
@export var quest_to_give: QuestData
@export var quest_chain: Array[QuestData] = []
@export var assigned_quest_ids: Array[String] = []

@export_group("Animations")
@export var anim_idle: StringName = &"Idle_A"
@export var idle_anim_resource: Animation

# ── Node references ──────────────────────────────────────
@onready var _label_3d: Label3D = $Label3D
@onready var _interaction_zone: Area3D = $InteractionZone
@onready var _visual_root: Node3D = get_node_or_null("VisualRoot") as Node3D
@onready var _quest_indicator: Node3D = get_node_or_null("QuestIndicator") as Node3D

# ── Internal state ───────────────────────────────────────
var _player_in_zone: bool = false


func _ready() -> void:
	_setup_idle_animation()
	_refresh_label()
	_refresh_quest_indicator()

	if _interaction_zone != null:
		_interaction_zone.body_entered.connect(_on_interaction_zone_body_entered)
		_interaction_zone.body_exited.connect(_on_interaction_zone_body_exited)

	if not QuestManager.quest_started.is_connected(_on_quest_state_changed):
		QuestManager.quest_started.connect(_on_quest_state_changed)
	if not QuestManager.quest_updated.is_connected(_on_quest_progress_changed):
		QuestManager.quest_updated.connect(_on_quest_progress_changed)
	if not QuestManager.quest_completed.is_connected(_on_quest_state_changed):
		QuestManager.quest_completed.connect(_on_quest_state_changed)
	if not QuestManager.quests_restored.is_connected(_on_quests_restored):
		QuestManager.quests_restored.connect(_on_quests_restored)
	if not PlayerState.floor_unlocked.is_connected(_on_floor_unlocked):
		PlayerState.floor_unlocked.connect(_on_floor_unlocked)

	await get_tree().physics_frame
	if _interaction_zone != null:
		for body: Node3D in _interaction_zone.get_overlapping_bodies():
			if body.is_in_group(&"player"):
				_player_in_zone = true
				_refresh_label()
				break


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_zone:
		return

	var key_event := event as InputEventKey
	if key_event != null \
			and key_event.pressed \
			and not key_event.echo \
			and (key_event.keycode == KEY_E or key_event.physical_keycode == KEY_E):
		_interact()
		get_viewport().set_input_as_handled()


func _interact() -> void:
	var pool: Array[QuestData] = _get_quest_pool()
	if pool.is_empty():
		print("[%s] Je n'ai aucune quête disponible pour le moment." % npc_name)
		return

	for quest: QuestData in pool:
		QuestManager.register_quest(quest)

	for quest: QuestData in pool:
		if QuestManager.is_quest_ready_to_turn_in(quest.quest_id):
			if QuestManager.turn_in_quest(quest.quest_id):
				print("[%s] Quête '%s' validée ! Voici ta récompense." % [npc_name, quest.title])
				var save_manager: Node = get_node_or_null("/root/SaveManager")
				if save_manager != null and save_manager.has_method(&"save_game"):
					save_manager.call(&"save_game")
				_refresh_label()
				_refresh_quest_indicator()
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
		_refresh_label()
		_refresh_quest_indicator()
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
	var pool: Array[QuestData] = []
	var seen_ids: Dictionary = {}

	if not assigned_quest_ids.is_empty():
		var game_data: Node = get_node_or_null("/root/GameData")
		for raw_id: String in assigned_quest_ids:
			var quest_id: String = raw_id.strip_edges()
			if quest_id.is_empty() or seen_ids.has(quest_id):
				continue
			var quest: QuestData = null
			if game_data != null and game_data.has_method(&"get_quest"):
				quest = game_data.call(&"get_quest", quest_id) as QuestData
			if quest == null:
				quest = QuestManager.get_quest_data(quest_id)
			if quest == null or quest.quest_id.is_empty():
				continue
			seen_ids[quest.quest_id] = true
			pool.append(quest)
		return pool

	if not quest_chain.is_empty():
		for quest: QuestData in quest_chain:
			if quest == null or quest.quest_id.is_empty() or seen_ids.has(quest.quest_id):
				continue
			seen_ids[quest.quest_id] = true
			pool.append(quest)
		return pool

	for chain_quest: QuestData in _get_default_progression_chain():
		if chain_quest == null or chain_quest.quest_id.is_empty() or seen_ids.has(chain_quest.quest_id):
			continue
		seen_ids[chain_quest.quest_id] = true
		pool.append(chain_quest)

	if not pool.is_empty():
		return pool

	if quest_to_give != null and not quest_to_give.quest_id.is_empty() and not seen_ids.has(quest_to_give.quest_id):
		seen_ids[quest_to_give.quest_id] = true
		pool.append(quest_to_give)

	return pool


func _get_default_progression_chain() -> Array[QuestData]:
	var game_data: Node = get_node_or_null("/root/GameData")
	if game_data != null and game_data.has_method(&"get_progression_quests"):
		var gd_chain: Variant = game_data.call(&"get_progression_quests")
		if gd_chain is Array:
			var typed_chain: Array[QuestData] = []
			for entry: Variant in gd_chain as Array:
				if entry is QuestData:
					typed_chain.append(entry as QuestData)
			if not typed_chain.is_empty():
				return typed_chain

	var combined: Array[QuestData] = []
	var seen_ids: Dictionary = {}
	if game_data != null:
		for method_name: StringName in [&"get_floor1_quest_chain", &"get_floor2_quest_chain"]:
			if not game_data.has_method(method_name):
				continue
			var gd_floor_chain: Variant = game_data.call(method_name)
			if gd_floor_chain is Array:
				for entry: Variant in gd_floor_chain as Array:
					var q: QuestData = entry as QuestData
					if q == null or q.quest_id.is_empty() or seen_ids.has(q.quest_id):
						continue
					seen_ids[q.quest_id] = true
					combined.append(q)
	if not combined.is_empty():
		return combined

	var fallback: Array[QuestData] = []
	var all_paths: PackedStringArray = PackedStringArray()
	all_paths.append_array(FLOOR1_QUEST_CHAIN_PATHS)
	all_paths.append_array(FLOOR2_QUEST_CHAIN_PATHS)
	for path: String in all_paths:
		var quest_id: String = path.get_file().get_basename()
		var quest: QuestData = QuestManager.get_quest_data(quest_id)
		if quest == null and ResourceLoader.exists(path):
			quest = load(path) as QuestData
		if quest != null and not quest.quest_id.is_empty() and not seen_ids.has(quest.quest_id):
			seen_ids[quest.quest_id] = true
			fallback.append(quest)
	return fallback


func _on_quest_state_changed(_quest: QuestData) -> void:
	_refresh_label()
	_refresh_quest_indicator()


func _on_quest_progress_changed(_quest: QuestData, _current: int, _required: int) -> void:
	_refresh_label()
	_refresh_quest_indicator()


func _on_quests_restored() -> void:
	_refresh_label()
	_refresh_quest_indicator()


func _on_floor_unlocked(_floor_index: int) -> void:
	_refresh_label()
	_refresh_quest_indicator()


func _refresh_quest_indicator() -> void:
	if _quest_indicator == null:
		return
	if _quest_indicator.has_method(&"refresh"):
		_quest_indicator.call(&"refresh", _compute_quest_indicator_state())


func _compute_quest_indicator_state() -> StringName:
	var pool: Array[QuestData] = _get_quest_pool()
	if pool.is_empty():
		return &"none"

	for quest: QuestData in pool:
		QuestManager.register_quest(quest)

	for quest: QuestData in pool:
		if QuestManager.is_quest_ready_to_turn_in(quest.quest_id):
			return &"ready"

	for quest: QuestData in pool:
		if QuestManager.is_quest_active(quest.quest_id):
			return &"in_progress"

	if QuestManager.get_next_available_quest(pool) != null:
		return &"available"

	return &"none"


func _on_interaction_zone_body_entered(body: Node3D) -> void:
	if not body.is_in_group(&"player"):
		return
	_player_in_zone = true
	_refresh_label()


func _on_interaction_zone_body_exited(body: Node3D) -> void:
	if not body.is_in_group(&"player"):
		return
	_player_in_zone = false
	_refresh_label()


func _refresh_label() -> void:
	if _label_3d == null:
		return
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


func _setup_idle_animation() -> void:
	if _visual_root == null or anim_idle.is_empty():
		return

	var anim_player: AnimationPlayer = _visual_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player == null:
		var model_node: Node = _visual_root.get_node_or_null("Model")
		if model_node == null:
			return
		anim_player = AnimationPlayer.new()
		anim_player.name = "AnimationPlayer"
		model_node.add_child(anim_player)

	if not anim_player.has_animation(anim_idle):
		var source_anim: Animation = idle_anim_resource
		if source_anim == null and ResourceLoader.exists(DEFAULT_IDLE_ANIM_PATH):
			source_anim = load(DEFAULT_IDLE_ANIM_PATH) as Animation
		if source_anim == null:
			return

		var anim_copy: Animation = source_anim.duplicate() as Animation
		anim_copy.loop_mode = Animation.LOOP_LINEAR
		var lib: AnimationLibrary = _get_or_create_global_library(anim_player)
		if lib.has_animation(anim_idle):
			lib.remove_animation(anim_idle)
		lib.add_animation(anim_idle, anim_copy)
	else:
		var existing: Animation = anim_player.get_animation(anim_idle)
		if existing != null and existing.loop_mode != Animation.LOOP_LINEAR:
			var anim_copy: Animation = existing.duplicate() as Animation
			anim_copy.loop_mode = Animation.LOOP_LINEAR
			var lib: AnimationLibrary = _get_or_create_global_library(anim_player)
			if lib.has_animation(anim_idle):
				lib.remove_animation(anim_idle)
			lib.add_animation(anim_idle, anim_copy)

	anim_player.play(anim_idle)
	var anim: Animation = anim_player.get_animation(anim_idle)
	if anim != null and anim.length > 0.0:
		anim_player.seek(randf() * anim.length, true)


func _get_or_create_global_library(anim_player: AnimationPlayer) -> AnimationLibrary:
	if anim_player.has_animation_library(&""):
		return anim_player.get_animation_library(&"")
	var lib := AnimationLibrary.new()
	anim_player.add_animation_library(&"", lib)
	return lib
