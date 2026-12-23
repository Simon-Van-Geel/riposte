## Attache le bouclier rond à la main gauche d'un personnage KayKit (os `handslot.l`).
##
## À placer après VisualRoot dans la scène, comme [HeldSword].
class_name HeldShield
extends Node

const SHIELD_SCENE: PackedScene = preload("res://assets/models/players/shield_round.gltf")
const HAND_BONE: StringName = &"handslot.l"

@export var visual_root: Node3D
## Agrandit le bouclier pour qu'il se lise vu du dessus.
@export_range(0.5, 2.0, 0.05) var shield_scale: float = 1.2

var _mesh: MeshInstance3D = null


func _ready() -> void:
	_mesh = HeldSword.attach_mesh(visual_root, HAND_BONE)
	if _mesh == null:
		return
	var instance: Node = SHIELD_SCENE.instantiate()
	_mesh.mesh = (instance.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	_mesh.scale = Vector3.ONE * shield_scale
	instance.free()


func set_shown(is_shown: bool) -> void:
	if _mesh != null:
		_mesh.visible = is_shown


func is_shown() -> bool:
	return _mesh != null and _mesh.visible
