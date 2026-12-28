## Ennemi de mêlée : frappe rapide annoncée au sol, ou onde de choc circulaire.
class_name Enemy
extends BaseEnemy

@export_group("Strike")
## Temps entre le début de l'animation et l'impact.
@export_range(0.0, 3.0, 0.01, "suffix:s") var attack_hit_delay: float = 0.2
@export var show_telegraph: bool = true
@export var telegraph_radius: float = 1.4
@export var telegraph_forward_offset: float = 0.7
@export var telegraph_color: Color = Color(1.0, 0.22, 0.15, 0.55)

@export_group("Telegraphed Slam")
## Remplace la frappe par une onde de choc autour de l'ennemi.
@export var has_telegraphed_slam: bool = false
@export_range(0.2, 3.0, 0.05, "suffix:s") var slam_windup: float = 0.65
@export_range(0.5, 10.0, 0.1, "suffix:m") var slam_radius: float = 2.5

var _slam_origin: Vector3 = Vector3.ZERO


func _start_attack() -> void:
	if has_telegraphed_slam:
		_start_slam()
	else:
		_perform_attack()


func _perform_attack() -> void:
	_cancel_attack()
	_attack_cooldown_left = attack_cooldown
	_play_action_anim(anim_attack, anim_attack_speed)
	if show_telegraph:
		var forward: Vector3 = -global_transform.basis.z.normalized()
		_telegraph = AttackTelegraph.spawn(get_tree().current_scene, global_position + forward * telegraph_forward_offset,
			telegraph_radius, attack_hit_delay, telegraph_color)

	await get_tree().create_timer(attack_hit_delay, false).timeout
	if is_inside_tree() and not _state in [State.DEAD, State.RETURNING, State.DOWN, State.HELD]:
		_damage_target_around(global_position, attack_range + attack_range_leeway)


func _start_slam() -> void:
	_slam_origin = global_position
	var outline: MeshInstance3D = AttackVFX.create_disc(slam_radius, 0.03, Color(0.95, 0.12, 0.1, 0.28))
	var fill: MeshInstance3D = AttackVFX.create_disc(slam_radius, 0.04, Color(1.0, 0.18, 0.1, 0.58))
	fill.scale = Vector3(0.05, 1.0, 0.05)
	_charge_ground_attack(slam_windup, 0.0, outline, fill, _finish_slam)


func _finish_slam() -> void:
	_cancel_attack()
	var shockwave: MeshInstance3D = AttackVFX.create_disc(slam_radius, 0.1, Color(1.0, 0.35, 0.15, 0.75))
	_show_impact(shockwave, _slam_origin, Vector3(0.6, 1.0, 0.6), Vector3(1.15, 1.0, 1.15), 0.22)
	_damage_target_around(_slam_origin, slam_radius)
