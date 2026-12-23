## Anneau au sol qui suit un ennemi. Base de [MarkIndicator] et de [SelectionRing].
class_name GroundRing
extends MeshInstance3D

const GROUND_OFFSET_Y: float = 0.06
const DEFAULT_BODY_RADIUS: float = 0.5

var _enemy: Node3D = null
var _ground_y: float = 0.0


func _process(_delta: float) -> void:
	_follow()


## Place l'anneau sous [param enemy], à [param margin] mètres de son corps.
func _setup(enemy: Node3D, color: Color, margin: float, width: float, ground_y: float) -> void:
	_enemy = enemy
	_ground_y = ground_y
	# Indépendant de l'échelle et de la rotation de l'ennemi.
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var torus := TorusMesh.new()
	torus.inner_radius = _get_body_radius() + margin
	torus.outer_radius = torus.inner_radius + width
	mesh = torus

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material_override = material

	enemy.add_child(self)
	_follow()


func _follow() -> void:
	var pos: Vector3 = _enemy.global_position
	global_position = Vector3(pos.x, _ground_y + GROUND_OFFSET_Y, pos.z)


func _get_body_radius() -> float:
	for child: Node in _enemy.get_children():
		var collision := child as CollisionShape3D
		if collision != null and collision.shape is CapsuleShape3D:
			return (collision.shape as CapsuleShape3D).radius
	return DEFAULT_BODY_RADIUS
