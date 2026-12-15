## Linear projectile fired by PROJECTILE-type skills.
class_name SkillProjectile
extends Area3D

@export var lifetime: float = 2.5

var direction: Vector3 = Vector3.FORWARD
var speed: float = 18.0
var damage: int = 20
var attacker: Node3D = null

var _has_hit: bool = false


func setup(p_direction: Vector3, p_speed: float, p_damage: int, p_attacker: Node3D = null) -> void:
	var flat_dir: Vector3 = Vector3(p_direction.x, 0.0, p_direction.z)
	if flat_dir.length_squared() > 0.0001:
		direction = flat_dir.normalized()
	else:
		direction = Vector3.FORWARD
	speed = p_speed
	damage = p_damage
	attacker = p_attacker


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var timer: SceneTreeTimer = get_tree().create_timer(lifetime)
	timer.timeout.connect(_on_lifetime_expired)


func _physics_process(delta: float) -> void:
	if _has_hit:
		return
	global_position += direction * speed * delta


func _on_body_entered(body: Node3D) -> void:
	if _has_hit or not body.is_in_group(&"enemy"):
		return

	var health: HealthComponent = _find_health_component(body)
	if health == null or health.current_health <= 0:
		return

	_has_hit = true
	health.take_damage(damage, attacker)
	queue_free()


func _on_lifetime_expired() -> void:
	if is_instance_valid(self) and not is_queued_for_deletion():
		queue_free()


func _find_health_component(node: Node) -> HealthComponent:
	for candidate: Node in [node, node.get_parent()]:
		if candidate == null:
			continue
		for child: Node in candidate.get_children():
			if child is HealthComponent:
				return child as HealthComponent
	return null
