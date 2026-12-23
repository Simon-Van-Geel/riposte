## Seigneur Squelette : alterne une frappe circulaire et une volée de projectiles en éventail.
## De loin, il tire sans s'approcher. Sous la moitié de ses PV, il attaque plus souvent.
class_name BossSkeletonLord
extends BaseBoss

enum AttackPattern { NONE, MELEE_SLAM, ARCANE_VOLLEY }

@export_group("Melee Slam")
@export_range(0.2, 3.0, 0.05, "suffix:s") var melee_windup: float = 0.85
@export var melee_telegraph_color: Color = Color(0.68, 0.22, 0.95, 0.65)
@export var melee_hit_shake: float = 0.28
## Instant de l'impact dans l'animation, calé sur la fin de [member melee_windup].
@export var anim_melee_hit_time: float = 0.60

@export_group("Arcane Volley")
@export var anim_cast: StringName = &"Spellcast_Shoot"
@export_range(0.2, 3.0, 0.05, "suffix:s") var ranged_windup: float = 0.8
## Distances entre lesquelles il tire au lieu de s'approcher.
@export var ranged_trigger_distance: float = 6.5
@export var ranged_max_range: float = 18.0
@export var projectile_scene: PackedScene = preload("res://combat/enemy_projectile.tscn")
@export_range(1, 500, 1) var projectile_damage: int = 24
@export_range(1, 50, 1) var projectile_count: int = 5
@export var projectile_spread_deg: float = 55.0
@export var projectile_speed: float = 13.0
@export var projectile_spawn_height: float = 1.25
@export var projectile_forward_offset: float = 1.05

@export_group("Enrage")
## Multiplie la recharge sous la moitié des PV.
@export_range(0.3, 1.0, 0.01) var enraged_cooldown_scale: float = 0.72

const MAX_VOLLEYS_IN_A_ROW: int = 2

var _last_pattern: AttackPattern = AttackPattern.NONE
var _same_pattern_count: int = 0
var _melee_origin: Vector3 = Vector3.ZERO
var _aim_direction: Vector3 = Vector3.FORWARD


func _update_chase(delta: float) -> Vector3:
	if not _keep_target():
		return Vector3.ZERO
	if _can_shoot_from_afar():
		_state = State.ATTACK
		_face_direction(_direction_to_target(), delta)
		_use_pattern(AttackPattern.ARCANE_VOLLEY)
		return Vector3.ZERO
	return super(delta)


## Comme les autres ennemis, mais il peut tirer au lieu de reprendre la poursuite.
func _update_attack(delta: float) -> void:
	if _is_winding_up and not _is_too_far_from_spawn():
		return
	if not _keep_target():
		return
	_face_direction(_direction_to_target(), delta)
	if _can_shoot_from_afar():
		_use_pattern(AttackPattern.ARCANE_VOLLEY)
	elif _flat_distance_to(_target.global_position) > attack_range + attack_range_leeway:
		_state = State.CHASE
	elif _attack_cooldown_left <= 0.0:
		_start_attack()


func _finish_return_to_spawn() -> void:
	super()
	_last_pattern = AttackPattern.NONE
	_same_pattern_count = 0


# ── Choix de l'attaque ───────────────────────────────────

func _start_attack() -> void:
	_use_pattern(AttackPattern.ARCANE_VOLLEY if _last_pattern == AttackPattern.MELEE_SLAM else AttackPattern.MELEE_SLAM)


func _can_shoot_from_afar() -> bool:
	var distance: float = _flat_distance_to(_target.global_position)
	return distance > ranged_trigger_distance and distance <= ranged_max_range and _attack_cooldown_left <= 0.0 \
		and not (_last_pattern == AttackPattern.ARCANE_VOLLEY and _same_pattern_count >= MAX_VOLLEYS_IN_A_ROW)


func _use_pattern(pattern: AttackPattern) -> void:
	_same_pattern_count = _same_pattern_count + 1 if pattern == _last_pattern else 1
	_last_pattern = pattern
	if pattern == AttackPattern.MELEE_SLAM:
		_start_melee_slam()
	else:
		_start_arcane_volley()


func _get_effective_cooldown() -> float:
	var is_enraged: bool = health_component.current_health < health_component.max_health * 0.5
	return attack_cooldown * (enraged_cooldown_scale if is_enraged else 1.0)


## Commence la charge d'une attaque de [param windup] secondes, tourné vers la cible.
func _start_windup(windup: float) -> void:
	_cancel_attack()
	_is_winding_up = true
	_attack_cooldown_left = windup + _get_effective_cooldown()
	_aim_at_target()


func _aim_at_target() -> void:
	var direction: Vector3 = _direction_to_target()
	if direction != Vector3.ZERO:
		_aim_direction = direction
		rotation.y = _yaw_of(direction)


# ── Frappe circulaire ────────────────────────────────────

func _start_melee_slam() -> void:
	_start_windup(melee_windup)
	_melee_origin = global_position
	_play_action_anim(anim_attack, anim_melee_hit_time / melee_windup)
	_telegraph = AttackTelegraph.spawn(get_tree().current_scene, _melee_origin + Vector3(0.0, 0.03, 0.0),
		attack_range, melee_windup, melee_telegraph_color)
	_attack_tween = create_tween()
	_attack_tween.tween_interval(melee_windup)
	_attack_tween.tween_callback(_finish_melee_slam)


func _finish_melee_slam() -> void:
	# La zone au sol finit seule, avec son éclair.
	_telegraph = null
	_cancel_attack()
	AudioManager.play_sfx("boss_slam")
	CombatJuice.shake(melee_hit_shake)
	var shockwave: MeshInstance3D = AttackVFX.create_disc(attack_range, 0.1, Color(0.72, 0.28, 1.0, 0.78))
	_show_impact(shockwave, _melee_origin, Vector3(0.5, 1.0, 0.5), Vector3(1.12, 1.0, 1.12), 0.24)
	HitVFX.spawn(get_tree().current_scene, _melee_origin + Vector3(0.0, 0.35, 0.0), Color(0.75, 0.32, 1.0), 1.4)
	_damage_target_around(_melee_origin, attack_range)


# ── Volée de projectiles ─────────────────────────────────

func _start_arcane_volley() -> void:
	_start_windup(ranged_windup)
	_play_action_anim(anim_cast, anim_attack_speed)

	_attack_vfx = Node3D.new()
	get_tree().current_scene.add_child(_attack_vfx)
	_attack_vfx.global_position = _get_volley_origin() + _aim_direction * projectile_forward_offset
	var orb: MeshInstance3D = AttackVFX.create_orb(0.36, Color(0.68, 0.24, 1.0, 0.88), 16, 8)
	orb.scale = Vector3.ONE * 0.25
	_attack_vfx.add_child(orb)
	var light: OmniLight3D = AttackVFX.create_light(Color(0.72, 0.32, 1.0), 2.0, 4.5)
	_attack_vfx.add_child(light)

	_attack_tween = create_tween()
	_attack_tween.set_parallel(true)
	_attack_tween.tween_property(orb, "scale", Vector3.ONE * 1.15, ranged_windup) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_attack_tween.tween_property(light, "light_energy", 3.6, ranged_windup)
	_attack_tween.chain().tween_callback(_finish_arcane_volley)


func _finish_arcane_volley() -> void:
	_cancel_attack()
	_aim_at_target()
	AudioManager.play_sfx("skill_projectile")
	for i: int in projectile_count:
		var progress: float = float(i) / float(projectile_count - 1) if projectile_count > 1 else 0.5
		var angle: float = deg_to_rad(lerpf(-projectile_spread_deg * 0.5, projectile_spread_deg * 0.5, progress))
		var direction: Vector3 = _aim_direction.rotated(Vector3.UP, angle).normalized()
		_shoot(projectile_scene, _get_volley_origin() + direction * projectile_forward_offset, direction, projectile_damage, projectile_speed)


func _get_volley_origin() -> Vector3:
	return global_position + Vector3(0.0, projectile_spawn_height, 0.0)
