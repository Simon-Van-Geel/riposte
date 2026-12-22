## Anneau au sol qui montre qu'un ennemi porte la Marque de l'Assassin.
##
## Suit l'ennemi et disparaît seul à la fin de la Marque.
class_name MarkIndicator
extends MeshInstance3D

const GROUND_OFFSET_Y: float = 0.06
const RING_MARGIN: float = 0.35
const RING_WIDTH: float = 0.14
const DEFAULT_BODY_RADIUS: float = 0.5

var _enemy: Node3D = null
var _health: HealthComponent = null
var _ground_y: float = 0.0


## Ajoute l'anneau sous [param enemy], sauf s'il en a déjà un.
static func attach(enemy: Node3D, health: HealthComponent, color: Color, ground_y: float) -> void:
	for child: Node in enemy.get_children():
		if child is MarkIndicator and not child.is_queued_for_deletion():
			return
	var ring := MarkIndicator.new()
	ring.name = "MarkIndicator"
	ring._enemy = enemy
	ring._health = health
	ring._ground_y = ground_y
	ring._build(color)
	enemy.add_child(ring)
	ring._follow()


func _process(_delta: float) -> void:
	if not is_instance_valid(_health) or not _health.is_marked():
		queue_free()
		return
	_follow()


func _build(color: Color) -> void:
	# Indépendant de l'échelle et de la rotation de l'ennemi.
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var torus := TorusMesh.new()
	torus.inner_radius = _get_body_radius() + RING_MARGIN
	torus.outer_radius = torus.inner_radius + RING_WIDTH
	mesh = torus

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color.lightened(0.25)
	material_override = material


func _follow() -> void:
	var pos: Vector3 = _enemy.global_position
	global_position = Vector3(pos.x, _ground_y + GROUND_OFFSET_Y, pos.z)


func _get_body_radius() -> float:
	for child: Node in _enemy.get_children():
		var collision := child as CollisionShape3D
		if collision != null and collision.shape is CapsuleShape3D:
			return (collision.shape as CapsuleShape3D).radius
	return DEFAULT_BODY_RADIUS
