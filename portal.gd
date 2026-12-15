## Scene transition portal triggered when the player enters the Area3D.
class_name Portal
extends Area3D

# ── Inspector configuration ──────────────────────────────
@export_file("*.tscn") var target_scene_path: String = ""
@export var portal_label: String = "Portail"

# ── Node references ──────────────────────────────────────
@onready var _label_3d: Label3D = $Label3D

# ── Internal state ───────────────────────────────────────
var _is_transitioning: bool = false


func _ready() -> void:
	if _label_3d != null:
		_label_3d.text = portal_label
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _is_transitioning or not body.is_in_group(&"player"):
		return

	if target_scene_path.is_empty():
		push_warning("[Portal] target_scene_path vide sur '%s'." % name)
		return

	_is_transitioning = true
	print("[Portal] Transition '%s' -> %s" % [portal_label, target_scene_path])
	SaveManager.save_game()
	get_tree().call_deferred("change_scene_to_file", target_scene_path)
