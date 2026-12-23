## Ennemi à distance : garde ses distances, vise pendant l'incantation, puis tire un projectile.
class_name EnemyRanged
extends BaseEnemy

@export_group("Casting")
@export_range(0.1, 5.0, 0.05, "suffix:s") var cast_time: float = 0.75
@export var projectile_scene: PackedScene = preload("res://combat/enemy_projectile.tscn")
@export_range(1.0, 50.0, 0.5, "suffix:m/s") var projectile_speed: float = 13.5

@export_group("Retreat")
## Recule si le joueur est plus près que cette distance.
@export_range(0.0, 20.0, 0.1, "suffix:m") var retreat_range: float = 4.5
## Part de la vitesse normale gardée en reculant.
@export_range(0.1, 1.0, 0.05) var retreat_speed_ratio: float = 0.65

## La visée se fige à la fin de l'incantation, pour laisser une chance d'esquiver.
const AIM_LOCK_WINDOW: float = 0.18
const PROJECTILE_HEIGHT: float = 1.2
const PROJECTILE_FORWARD: float = 0.6
const HIT_COLOR: Color = Color(0.65, 0.45, 1.0)
const CHARGE_COLOR: Color = Color(0.58, 0.28, 1.0, 0.85)
const LOCKED_COLOR: Color = Color(0.75, 0.96, 1.0, 0.98)

var _cast_elapsed: float = 0.0
var _aim_direction: Vector3 = Vector3.FORWARD
var _charge_orb: MeshInstance3D = null
var _aim_line: MeshInstance3D = null


## Remarque aussi un joueur resté dans sa zone, sans attendre qu'il y entre de nouveau.
func _update_idle() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as PlayerController
	if player != null and HealthComponent.find_on(player).current_health > 0 \
			and _flat_distance_to(player.global_position) <= aggro_range:
		_lock_target(player)


## S'approche ou recule en regardant le joueur, et tire entre les deux distances.
func _update_chase(delta: float) -> Vector3:
	if not _keep_target():
		return Vector3.ZERO
	var direction: Vector3 = _direction_to_target()
	var distance: float = _flat_distance_to(_target.global_position)
	_face_direction(direction, delta)
	if distance > leash_distance:
		_give_up_target()
	elif distance > attack_range:
		return _get_path_direction(_target.global_position, direction) * move_speed
	elif distance < retreat_range:
		return -direction * (move_speed * retreat_speed_ratio)
	elif _attack_cooldown_left <= 0.0:
		_start_attack()
	return Vector3.ZERO


func _start_attack() -> void:
	_state = State.ATTACK
	_cast_elapsed = 0.0
	_aim_direction = _direction_to_target()
	_play_action_anim(anim_attack, anim_attack_speed)
	_spawn_charge_vfx()
	_update_charge_vfx(0.0, false)


func _update_attack(delta: float) -> void:
	if not _keep_target():
		return
	_cast_elapsed += delta
	var is_aim_locked: bool = _cast_elapsed >= cast_time - AIM_LOCK_WINDOW
	if not is_aim_locked:
		_aim_direction = _direction_to_target()
	_face_direction(_aim_direction, delta)
	_update_charge_vfx(minf(_cast_elapsed / cast_time, 1.0), is_aim_locked)
	if _cast_elapsed >= cast_time:
		_fire_projectile()


func _fire_projectile() -> void:
	_cancel_attack()
	_attack_cooldown_left = attack_cooldown
	_shoot(projectile_scene, _get_cast_origin(), _aim_direction, attack_damage, projectile_speed)
	AudioManager.play_sfx("skill_projectile")
	_state = State.CHASE


func _cancel_attack() -> void:
	super()
	_action_anim = &""


func _clear_target() -> void:
	_cancel_attack()
	super()


func _is_busy() -> bool:
	return _state == State.ATTACK


func _on_damage_taken(amount: int, attacker: Node3D) -> void:
	super(amount, attacker)
	HitVFX.spawn(get_tree().current_scene, global_position + Vector3(0.0, 1.0, 0.0), HIT_COLOR)


# ── Effets de l'incantation ──────────────────────────────

func _get_cast_origin() -> Vector3:
	return global_position + Vector3(0.0, PROJECTILE_HEIGHT, 0.0) + _aim_direction * PROJECTILE_FORWARD


func _spawn_charge_vfx() -> void:
	_attack_vfx = Node3D.new()
	_attack_vfx.name = "CastTelegraph"
	get_tree().current_scene.add_child(_attack_vfx)

	_charge_orb = AttackVFX.create_orb(0.32, CHARGE_COLOR, 12, 6)
	_charge_orb.add_child(AttackVFX.create_light(Color(0.65, 0.5, 1.0), 1.4, 3.5))
	_attack_vfx.add_child(_charge_orb)

	var line_length: float = maxf(attack_range, 10.0)
	_aim_line = AttackVFX.create_box(Vector3(0.09, 0.04, line_length), CHARGE_COLOR)
	_aim_line.position = Vector3(0.0, 0.0, -line_length * 0.5)
	_attack_vfx.add_child(_aim_line)


func _update_charge_vfx(progress: float, is_aim_locked: bool) -> void:
	_attack_vfx.global_position = _get_cast_origin()
	_attack_vfx.rotation.y = _yaw_of(_aim_direction)
	_charge_orb.scale = Vector3.ONE * lerpf(0.22, 1.15, progress)
	var color: Color = LOCKED_COLOR if is_aim_locked else CHARGE_COLOR
	(_charge_orb.material_override as StandardMaterial3D).albedo_color = color
	(_aim_line.material_override as StandardMaterial3D).albedo_color = Color(color, 0.68 if is_aim_locked else 0.32)
