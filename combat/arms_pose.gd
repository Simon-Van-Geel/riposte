## Garde les bras d'un personnage KayKit dans la pose d'une animation, pendant que le reste du corps en joue une autre.
class_name ArmsPose
extends SkeletonModifier3D

const ARM_BONES: Array[StringName] = [
	&"upperarm.l", &"lowerarm.l", &"wrist.l", &"hand.l",
	&"upperarm.r", &"lowerarm.r", &"wrist.r", &"hand.r",
]

## Os -> rotation imposée.
var _rotations: Dictionary[int, Quaternion] = {}


## Prend la pose de [param animation] à l'instant [param time], jusqu'à ce que le nœud soit supprimé.
static func attach(visual_root: Node3D, animation: Animation, time: float) -> ArmsPose:
	var skeleton: Skeleton3D = visual_root.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null or animation == null:
		return null
	var pose := ArmsPose.new()
	for track: int in animation.get_track_count():
		var bone_name: StringName = animation.track_get_path(track).get_concatenated_subnames()
		if animation.track_get_type(track) == Animation.TYPE_ROTATION_3D and ARM_BONES.has(bone_name):
			pose._rotations[skeleton.find_bone(bone_name)] = animation.rotation_track_interpolate(track, time)
	skeleton.add_child(pose)
	return pose


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	for bone: int in _rotations:
		skeleton.set_bone_pose_rotation(bone, _rotations[bone])
