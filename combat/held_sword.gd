## Attache l'épée à la main droite d'un personnage KayKit (os `handslot.r`).
##
## À placer après VisualRoot dans la scène : l'épée existe alors avant que le
## personnage recense ses modèles pour le flash d'impact et la spécialisation.
class_name HeldSword
extends Node

const SWORD_SCENE: PackedScene = preload("res://assets/models/players/sword_1handed.gltf")
const HAND_BONE: StringName = &"handslot.r"

@export var visual_root: Node3D
## Couleur de l'épée. `material_override` reste libre pour le flash et la spécialisation.
@export var tint: Color = Color.WHITE
## Agrandit l'épée pour qu'elle se lise vue du dessus.
@export_range(0.5, 2.0, 0.05) var sword_scale: float = 1.3
## Éclaire légèrement la lame avec sa couleur, y compris dans l'ombre.
@export_range(0.0, 1.0, 0.05) var glow: float = 0.35

var _mesh: MeshInstance3D = null
var _material: BaseMaterial3D = null


func _ready() -> void:
	_attach_sword()
	set_tint(tint)


func set_tint(color: Color) -> void:
	tint = color
	if _material != null:
		_material.albedo_color = color
		_material.emission = color


func get_mesh() -> MeshInstance3D:
	return _mesh


func _attach_sword() -> void:
	if visual_root == null:
		return
	var skeletons: Array[Node] = visual_root.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	if skeleton.find_bone(HAND_BONE) < 0:
		push_warning("[HeldSword] Os %s introuvable sur %s." % [HAND_BONE, visual_root.get_path()])
		return

	var attachment := BoneAttachment3D.new()
	attachment.name = "SwordAttachment"
	attachment.bone_name = HAND_BONE
	skeleton.add_child(attachment)
	var sword := SWORD_SCENE.instantiate() as Node3D
	attachment.add_child(sword)

	var meshes: Array[Node] = attachment.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty():
		return
	_mesh = meshes[0] as MeshInstance3D
	# Agrandie vers la pointe : le pommeau reste en place et ne traverse pas la cape.
	var pommel_y: float = _mesh.get_aabb().position.y
	sword.scale = Vector3.ONE * sword_scale
	sword.position.y = pommel_y * (1.0 - sword_scale)
	var source := _mesh.get_active_material(0) as BaseMaterial3D
	if source != null:
		# Copie propre à ce personnage : le matériau importé est partagé.
		_material = source.duplicate() as BaseMaterial3D
		_material.emission_enabled = glow > 0.0
		_material.emission_energy_multiplier = glow
		_mesh.set_surface_override_material(0, _material)
