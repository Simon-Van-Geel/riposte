## Linear projectile fired by PROJECTILE-type skills.
class_name SkillProjectile
extends Area3D

@export var lifetime: float = 2.5
@export var knockback_force: float = 4.5
@export var hit_shake: float = 0.18

var direction: Vector3 = Vector3.FORWARD
var speed: float = 18.0
var damage: int = 20
var attacker: Node3D = null
## Agrandit le chiffre des dégâts.
var number_scale: float = 1.0
## Temps à terre de l'ennemi touché. 0 : il ne tombe pas.
var knockdown_duration: float = 0.0
## Les ennemis à cette distance de celui qui est touché tombent aussi. 0 : lui seul.
var wave_radius: float = 0.0
var wave_knockdown_duration: float = 0.0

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
	var timer: SceneTreeTimer = get_tree().create_timer(lifetime, false)
	timer.timeout.connect(_on_lifetime_expired)


func _physics_process(delta: float) -> void:
	if _has_hit:
		return
	global_position += direction * speed * delta


func _on_body_entered(body: Node3D) -> void:
	if _has_hit or not body.is_in_group(&"enemy"):
		return

	var health: HealthComponent = HealthComponent.find_on(body)
	if health == null or health.current_health <= 0:
		return

	_has_hit = true
	var target: Node3D = health.get_parent() as Node3D
	if target == null:
		target = body
	if is_instance_valid(target) and target.has_method("mark_next_hit_heavy"):
		target.mark_next_hit_heavy(number_scale)
	HitVFX.spawn(get_tree().current_scene, global_position, Color(0.55, 0.45, 1.0), 1.2)
	health.take_damage(damage, attacker)
	if is_instance_valid(target) and target.has_method("apply_knockback"):
		var knockback_dir: Vector3 = Vector3(direction.x, 0.0, direction.z)
		if knockback_dir.length_squared() <= 0.0001:
			knockback_dir = target.global_position - global_position
			knockback_dir.y = 0.0
		if knockback_dir.length_squared() > 0.0001:
			target.apply_knockback(knockback_dir.normalized(), knockback_force)
	if knockdown_duration > 0.0 and target.has_method("knock_down"):
		target.knock_down(knockdown_duration)
	KnockdownWave.release(attacker as PlayerController, target, wave_radius, wave_knockdown_duration)
	CombatJuice.shake(hit_shake)
	queue_free()


func _on_lifetime_expired() -> void:
	if is_instance_valid(self) and not is_queued_for_deletion():
		queue_free()
