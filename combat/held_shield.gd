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
var _is_carried: bool = true
var _is_thrown: bool = false


func _ready() -> void:
	_mesh = HeldSword.attach_mesh(visual_root, HAND_BONE)
	if _mesh == null:
		return
	var instance: Node = SHIELD_SCENE.instantiate()
	_mesh.mesh = (instance.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	_mesh.scale = Vector3.ONE * shield_scale
	instance.free()


func get_mesh() -> MeshInstance3D:
	return _mesh


## La spécialisation active porte un bouclier, ou non.
func set_shown(is_shown: bool) -> void:
	_is_carried = is_shown
	_refresh()


## La main est vide tant que le bouclier vole.
func set_thrown(is_thrown: bool) -> void:
	_is_thrown = is_thrown
	_refresh()


func is_shown() -> bool:
	return _mesh != null and _mesh.visible


func _refresh() -> void:
	if _mesh != null:
		_mesh.visible = _is_carried and not _is_thrown
