## Scene transition portal triggered when the player enters the Area3D.
class_name Portal
extends Area3D

const SceneFaderScript := preload("res://ui/scene_fader.gd")
const FloorSelectUIScene: PackedScene = preload("res://ui/floor_select_ui.tscn")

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
		var unlocked: bool = PlayerState.is_floor_unlocked(locked_until_floor)
		_set_portal_active(unlocked)
		if not unlocked:
			PlayerState.floor_unlocked.connect(_on_player_floor_unlocked)


func _exit_tree() -> void:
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
	if PlayerState.is_dead:
		return

	if use_floor_selector:
		_open_floor_selector(body)
		return

	_perform_transition(target_scene_path, body)


func _open_floor_selector(body: Node3D) -> void:
	if is_instance_valid(_floor_select_ui):
		return

	_floor_select_ui = FloorSelectUIScene.instantiate() as FloorSelectUI
	_pending_body = body
	_floor_select_ui.floor_selected.connect(_on_floor_selected)
	_floor_select_ui.closed.connect(_on_floor_select_closed)
	add_child(_floor_select_ui)
	_floor_select_ui.open(GameData.get_floors(), PlayerState.max_unlocked_floor)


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

	var resolved_path: String = SaveManager.sanitize_scene_path(destination_path)
	if not ResourceLoader.exists(resolved_path):
		push_warning("[Portal] Scène cible introuvable '%s' sur '%s'." % [resolved_path, name])
		return

	_is_transitioning = true
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(body) and body.has_method(&"reset_transient_state"):
		body.call(&"reset_transient_state")

	print("[Portal] Transition '%s' -> %s" % [portal_label, resolved_path])
	SaveManager.save_game()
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
		PlayerState.floor_unlocked.disconnect(_on_player_floor_unlocked)
