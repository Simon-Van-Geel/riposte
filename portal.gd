## Scene transition portal triggered when the player enters the Area3D.
class_name Portal
extends Area3D

const SceneFaderScript := preload("res://scene_fader.gd")

# ── Inspector configuration ──────────────────────────────
@export_file("*.tscn") var target_scene_path: String = ""
@export var portal_label: String = "Portail"

# ── Node references ──────────────────────────────────────
@onready var _label_3d: Label3D = $Label3D
@onready var _portal_core: MeshInstance3D = get_node_or_null("VisualRoot/PortalCoreMesh") as MeshInstance3D
@onready var _inner_glow: MeshInstance3D = get_node_or_null("VisualRoot/InnerGlowMesh") as MeshInstance3D
@onready var _portal_light: OmniLight3D = get_node_or_null("VisualRoot/PortalLight") as OmniLight3D

# ── Internal state ───────────────────────────────────────
var _is_transitioning: bool = false
var _time: float = 0.0
var _core_base_scale: Vector3 = Vector3.ONE
var _light_base_energy: float = 1.6


func _ready() -> void:
	if _label_3d != null:
		_label_3d.text = portal_label
	if _portal_core != null:
		_core_base_scale = _portal_core.scale
	if _portal_light != null:
		_light_base_energy = _portal_light.light_energy
	body_entered.connect(_on_body_entered)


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
	if _is_transitioning or SceneFaderScript.is_transitioning() or not body.is_in_group(&"player"):
		return

	var player_state: Node = get_node_or_null("/root/PlayerState")
	if player_state != null and bool(player_state.get(&"is_dead")):
		return

	if target_scene_path.is_empty():
		push_warning("[Portal] target_scene_path vide sur '%s'." % name)
		return

	var resolved_path: String = target_scene_path
	var save_manager: Node = get_node_or_null("/root/SaveManager")
	if save_manager != null and save_manager.has_method(&"sanitize_scene_path"):
		resolved_path = String(save_manager.call(&"sanitize_scene_path", target_scene_path))

	if resolved_path.is_empty() or not ResourceLoader.exists(resolved_path):
		push_warning("[Portal] Scène cible introuvable '%s' sur '%s'." % [resolved_path, name])
		return

	_is_transitioning = true
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false
	if body.has_method(&"reset_transient_state"):
		body.call(&"reset_transient_state")

	print("[Portal] Transition '%s' -> %s" % [portal_label, resolved_path])
	if save_manager != null and save_manager.has_method(&"save_game"):
		save_manager.call(&"save_game")
	SceneFaderScript.change_scene(get_tree(), resolved_path)
