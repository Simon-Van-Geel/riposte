## Quest-giver NPC with an Area3D interaction zone ([E] to talk).
class_name QuestNPC
extends StaticBody3D

const DEFAULT_IDLE_ANIM_PATH: String = "res://assets/models/players/anims/Idle_A.res"

# ── Inspector configuration ──────────────────────────────
@export var npc_name: String = "Maître des Quêtes"
@export var quest_to_give: QuestData

@export_group("Animations")
@export var anim_idle: StringName = &"Idle_A"
@export var idle_anim_resource: Animation

# ── Node references ──────────────────────────────────────
@onready var _label_3d: Label3D = $Label3D
@onready var _interaction_zone: Area3D = $InteractionZone
@onready var _visual_root: Node3D = get_node_or_null("VisualRoot") as Node3D

# ── Internal state ───────────────────────────────────────
var _player_in_zone: bool = false


func _ready() -> void:
	_setup_idle_animation()
	_refresh_label()

	if _interaction_zone != null:
		_interaction_zone.body_entered.connect(_on_interaction_zone_body_entered)
		_interaction_zone.body_exited.connect(_on_interaction_zone_body_exited)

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
	if quest_to_give == null:
		print("[%s] Je n'ai aucune quête disponible pour le moment." % npc_name)
		return

	if QuestManager.is_quest_completed(quest_to_give.quest_id):
		print("[%s] Bravo ! Tu as déjà terminé la quête '%s'." % [
			npc_name,
			quest_to_give.title,
		])
	elif QuestManager.is_quest_active(quest_to_give.quest_id):
		var progress: int = QuestManager.get_quest_progress(quest_to_give.quest_id)
		print("[%s] Quête '%s' déjà active (%d/%d). Va dans le donjon !" % [
			npc_name,
			quest_to_give.title,
			progress,
			quest_to_give.required_amount,
		])
	else:
		print("[%s] Je te confie la quête '%s' !" % [npc_name, quest_to_give.title])
		QuestManager.start_quest(quest_to_give)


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
	_label_3d.text = "%s\n[E] Parler" % npc_name if _player_in_zone else npc_name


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
