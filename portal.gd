## Scene transition portal triggered when the player enters the Area3D.
class_name Portal
extends Area3D

const SceneFaderScript := preload("res://scene_fader.gd")
const FloorSelectUIScene: PackedScene = preload("res://floor_select_ui.tscn")
const GameDataScript := preload("res://autoloads/game_data.gd")

# ── Inspector configuration ──────────────────────────────
@export_file("*.tscn") var target_scene_path: String = ""
@export var portal_label: String = "Portail"
@export var use_floor_selector: bool = false
@export var locked_until_floor: int = 0

# ── Node references ──────────────────────────────────────
@onready var _label_3d: Label3D = $Label3D
@onready var _portal_core: MeshInstance3D = get_node_or_null("VisualRoot/PortalCoreMesh") as MeshInstance3D
@onready var _inner_glow: MeshInstance3D = get_node_or_null("VisualRoot/InnerGlowMesh") as MeshInstance3D
@onready var _portal_light: OmniLight3D = get_node_or_null("VisualRoot/PortalLight") as OmniLight3D

# ── Internal state ───────────────────────────────────────
var _is_transitioning: bool = false
var _is_locked: bool = false
var _time: float = 0.0
var _core_base_scale: Vector3 = Vector3.ONE
var _light_base_energy: float = 1.6
var _floor_select_ui: FloorSelectUI = null
var _pending_body: Node3D = null


func _ready() -> void:
	if _label_3d != null:
		_label_3d.text = portal_label
	if _portal_core != null:
		_core_base_scale = _portal_core.scale
	if _portal_light != null:
		_light_base_energy = _portal_light.light_energy
	body_entered.connect(_on_body_entered)

	if locked_until_floor > 0:
		var player_state: Node = get_node_or_null("/root/PlayerState")
		var unlocked: bool = (
			player_state != null
			and player_state.has_method(&"is_floor_unlocked")
			and bool(player_state.call(&"is_floor_unlocked", locked_until_floor))
		)
		_set_portal_active(unlocked)
		if not unlocked and player_state != null and player_state.has_signal(&"floor_unlocked"):
			if not player_state.is_connected(&"floor_unlocked", _on_player_floor_unlocked):
				player_state.connect(&"floor_unlocked", _on_player_floor_unlocked)


func _exit_tree() -> void:
	var player_state: Node = get_node_or_null("/root/PlayerState")
	if player_state != null and player_state.is_connected(&"floor_unlocked", _on_player_floor_unlocked):
		player_state.disconnect(&"floor_unlocked", _on_player_floor_unlocked)
	if is_instance_valid(_floor_select_ui):
		_floor_select_ui.queue_free()
	_floor_select_ui = null
	_pending_body = null


func _process(delta: float) -> void:
	_time += delta
	var pulse: float = sin(_time * 2.4)
	if _portal_core != null:
		_portal_core.scale = _core_base_scale * (1.0 + pulse * 0.045)
		_portal_core.rotate_object_local(Vector3.UP, 0.6 * delta)
	if _inner_glow != null:
		_inner_glow.rotate_object_local(Vector3.UP, -0.9 * delta)
	if _portal_light != null:
		_portal_light.light_energy = _light_base_energy + pulse * 0.25


func _on_body_entered(body: Node3D) -> void:
	if _is_locked or _is_transitioning or SceneFaderScript.is_transitioning() or not body.is_in_group(&"player"):
		return

	var player_state: Node = get_node_or_null("/root/PlayerState")
	if player_state != null and bool(player_state.get(&"is_dead")):
		return

	if use_floor_selector:
		_open_floor_selector(body)
		return

	_perform_transition(target_scene_path, body)


func _open_floor_selector(body: Node3D) -> void:
	if is_instance_valid(_floor_select_ui):
		return

	var ui_instance: Node = FloorSelectUIScene.instantiate()
	var selector_ui: FloorSelectUI = ui_instance as FloorSelectUI
	if selector_ui == null:
		if ui_instance != null:
			ui_instance.queue_free()
		return

	_floor_select_ui = selector_ui
	_pending_body = body
	selector_ui.floor_selected.connect(_on_floor_selected)
	selector_ui.closed.connect(_on_floor_select_closed)
	add_child(selector_ui)

	var floors: Array[Dictionary] = []
	var game_data: Node = get_node_or_null("/root/GameData")
	if game_data != null and game_data.has_method(&"get_floors"):
		var raw_floors: Variant = game_data.call(&"get_floors")
		if raw_floors is Array:
			for entry: Variant in raw_floors as Array:
				if entry is Dictionary:
					floors.append(entry as Dictionary)

	if floors.is_empty():
		for raw_entry: Variant in GameDataScript.FLOOR_DEFINITIONS:
			if raw_entry is Dictionary:
				var entry_dict: Dictionary = (raw_entry as Dictionary).duplicate(true)
				if int(entry_dict.get("index", 0)) > 0:
					floors.append(entry_dict)
		floors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("index", 0)) < int(b.get("index", 0))
		)

	if floors.is_empty() and not target_scene_path.is_empty():
		floors.append({
			"index": 1,
			"id": "floor_1",
			"title": "[TODO: Etage 1]",
			"scene_path": target_scene_path,
		})

	var max_unlocked: int = 1
	var player_state: Node = get_node_or_null("/root/PlayerState")
	if player_state != null:
		var raw_max: Variant = player_state.get(&"max_unlocked_floor")
		if raw_max is int or raw_max is float:
			max_unlocked = maxi(1, int(raw_max))

	selector_ui.open(floors, max_unlocked)


func _on_floor_selected(scene_path: String) -> void:
	if is_instance_valid(_floor_select_ui):
		_floor_select_ui.queue_free()
	_floor_select_ui = null
	var body: Node3D = _pending_body
	_pending_body = null
	_perform_transition(scene_path, body)


func _on_floor_select_closed() -> void:
	if is_instance_valid(_floor_select_ui):
		_floor_select_ui.queue_free()
	_floor_select_ui = null
	_pending_body = null


func _perform_transition(destination_path: String, body: Node3D) -> void:
	if destination_path.is_empty():
		push_warning("[Portal] target_scene_path vide sur '%s'." % name)
		return

	var resolved_path: String = destination_path
	var save_manager: Node = get_node_or_null("/root/SaveManager")
	if save_manager != null and save_manager.has_method(&"sanitize_scene_path"):
		resolved_path = String(save_manager.call(&"sanitize_scene_path", destination_path))

	if resolved_path.is_empty() or not ResourceLoader.exists(resolved_path):
		push_warning("[Portal] Scène cible introuvable '%s' sur '%s'." % [resolved_path, name])
		return

	_is_transitioning = true
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false
	if is_instance_valid(body) and body.has_method(&"reset_transient_state"):
		body.call(&"reset_transient_state")

	print("[Portal] Transition '%s' -> %s" % [portal_label, resolved_path])
	if save_manager != null and save_manager.has_method(&"save_game"):
		save_manager.call(&"save_game")
	SceneFaderScript.change_scene(get_tree(), resolved_path)


func _set_portal_active(active: bool) -> void:
	_is_locked = not active
	visible = active
	set_deferred(&"monitoring", active)
	set_deferred(&"monitorable", active)
	for child: Node in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred(&"disabled", not active)


func _on_player_floor_unlocked(floor_index: int) -> void:
	if floor_index >= locked_until_floor:
		_set_portal_active(true)
		var player_state: Node = get_node_or_null("/root/PlayerState")
		if player_state != null and player_state.is_connected(&"floor_unlocked", _on_player_floor_unlocked):
			player_state.disconnect(&"floor_unlocked", _on_player_floor_unlocked)
