## Attache l'épée, ou une autre arme, à la main droite d'un personnage KayKit (os `handslot.r`).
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
var _model: PackedScene = null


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
	_mesh = attach_mesh(visual_root, HAND_BONE)
	if _mesh != null:
		set_model(null)


## Ajoute un modèle vide sur [param bone], ou renvoie [code]null[/code] si l'os manque.
static func attach_mesh(root: Node3D, bone: StringName) -> MeshInstance3D:
	if root == null:
		return null
	var skeletons: Array[Node] = root.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var skeleton := skeletons[0] as Skeleton3D
	if skeleton.find_bone(bone) < 0:
		push_warning("[HeldSword] Os %s introuvable sur %s." % [bone, root.get_path()])
		return null

	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var mesh := MeshInstance3D.new()
	mesh.name = "HeldItem"
	attachment.add_child(mesh)
	return mesh


## Change l'arme tenue ; [code]null[/code] remet l'épée. Le nœud reste le même :
## le personnage le recense une seule fois pour le flash et la spécialisation.
func set_model(scene: PackedScene) -> void:
	var wanted: PackedScene = scene if scene != null else SWORD_SCENE
	if _mesh == null or wanted == _model:
		return
	var instance: Node = wanted.instantiate()
	var meshes: Array[Node] = instance.find_children("*", "MeshInstance3D", true, false)
	if instance is MeshInstance3D:
		meshes.push_front(instance)
	if not meshes.is_empty():
		_model = wanted
		_use_mesh((meshes[0] as MeshInstance3D).mesh)
	instance.free()


func _use_mesh(mesh: Mesh) -> void:
	_mesh.mesh = mesh
	# Agrandie vers la pointe : le pommeau reste en place et ne traverse pas la cape.
	_mesh.scale = Vector3.ONE * sword_scale
	_mesh.position.y = mesh.get_aabb().position.y * (1.0 - sword_scale)
	_material = null
	_mesh.set_surface_override_material(0, null)
	var source := mesh.surface_get_material(0) as BaseMaterial3D
	if source != null:
		# Copie propre à ce personnage : le matériau importé est partagé.
		_material = source.duplicate() as BaseMaterial3D
		_material.emission_enabled = glow > 0.0
		_material.emission_energy_multiplier = glow
		_mesh.set_surface_override_material(0, _material)
	set_tint(tint)


## Godot perd la trace de ce matériau sous un `material_override` (SP, flash) : le retirer avant la destruction.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_mesh):
		_mesh.set_surface_override_material(0, null)
