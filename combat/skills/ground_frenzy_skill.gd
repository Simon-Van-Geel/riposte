## Monte sur un ennemi à terre et le frappe tant que le joueur ose (Acharnement).
##
## Rappuyer sur la touche donne un coup final, d'autant plus fort qu'il a frappé longtemps, et le fait descendre.
## Si l'ennemi se relève avant, il rejette le joueur, le blesse, et le coup final est perdu.
extends SkillAction

enum Phase { LEAP, HITTING, LEAVING }

const HIT_COLOR: Color = Color(1.0, 0.85, 0.35)
const THROWN_COLOR: Color = Color("#ff5a4d")
const LEAVE_LABEL: String = "Sauter !"
## En dessous, l'ennemi se relève déjà ou presque.
const MIN_TIME_LEFT: float = 0.35
const LEAP_SPEED: float = 22.0
const LEAP_DURATION: float = 0.3
## Hauteur du modèle, debout sur l'ennemi.
const MOUNT_HEIGHT: float = 0.45
const LEAVE_DISTANCE: float = 1.8
const THROWN_DISTANCE: float = 3.2
const LEAVE_DURATION: float = 0.22
## L'ennemi tremble pendant ce temps avant de se relever.
const WARNING_TIME: float = 0.7
const TREMBLE: float = 0.07
const TIMER_RADIUS: float = 1.9

var _target: HealthComponent = null
var _phase: Phase = Phase.LEAP
var _damage: float = 0.0
var _hits: int = 0
var _time_left: float = LEAP_DURATION
var _wants_to_leave: bool = false
var _first_time_down: float = 1.0
var _timer_disc: MeshInstance3D = null
var _leave_velocity: Vector3 = Vector3.ZERO


func get_blocker() -> String:
	_target = skills.find_grounded_target(skill.dash_distance, MIN_TIME_LEFT)
	if _target == null:
		player.show_text("Personne à terre", Color(0.85, 0.85, 0.85))
		return "personne à terre à portée"
	return ""


func execute() -> void:
	_damage = player.weapon_manager.get_skill_damage()
	player.begin_cast()
	player.collision_mask &= ~player.enemy_mask
	player.selection.select(_target)
	player.play_action(skills.anim_guard)
	_first_time_down = _get_enemy().get_down_time_left()
	_timer_disc = AttackVFX.create_disc(TIMER_RADIUS, 0.03, Color(HIT_COLOR, 0.4))
	player.get_tree().current_scene.add_child(_timer_disc)
	_update_timer()
	AudioManager.play_sfx("skill_dash")
	print("[Skill] %s ! (%.1f s à terre)" % [skill.skill_name, _first_time_down])


func update(delta: float) -> bool:
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	_time_left -= delta
	if _phase == Phase.LEAVING:
		if _time_left <= 0.0:
			return true
		player.velocity.x = _leave_velocity.x
		player.velocity.z = _leave_velocity.z
		player.visual_root.position.y = move_toward(player.visual_root.position.y, 0.0, MOUNT_HEIGHT * delta / LEAVE_DURATION)
		return false
	if not _is_alive(_target):
		_leave(LEAVE_DISTANCE)
		return false
	var enemy: BaseEnemy = _get_enemy()
	if enemy.get_down_time_left() <= 0.0:
		_get_thrown(enemy)
		return false
	_update_timer()

	var offset: Vector3 = _get_push_from_player(enemy)
	var velocity: Vector3 = offset.normalized() * minf(LEAP_SPEED, offset.length() / delta)
	player.velocity.x = velocity.x
	player.velocity.z = velocity.z
	if _phase == Phase.LEAP:
		if offset.length() < 0.15 or _time_left <= 0.0:
			_phase = Phase.HITTING
			player.visual_root.position.y = MOUNT_HEIGHT
			_raise_sword()
		return false

	if _wants_to_leave:
		_finish_him(enemy)
	elif _time_left <= 0.0:
		_hits += 1
		if _hits == 1:
			# Pas avant le premier coup : marteler la touche ferait descendre aussitôt.
			skills.expect_second_press(skill, LEAVE_LABEL, func() -> void: _wants_to_leave = true)
		_strike(enemy, _damage * skill.damage_multiplier, 1.0 + 0.08 * _hits)
		_raise_sword()
	return false


func finish() -> void:
	_clean_up()
	_keep_attacking(_target)


func cancel() -> void:
	_clean_up()


func _get_enemy() -> BaseEnemy:
	return _target.get_parent() as BaseEnemy


## L'épée remonte et s'abat le temps d'un coup.
func _raise_sword() -> void:
	_time_left = skill.frenzy_interval
	var step: AttackStep = skills.execution_attack
	player.play_action(step.animation, step.anim_hit_time / skill.frenzy_interval)


func _strike(enemy: BaseEnemy, damage: float, number_scale: float) -> void:
	_spawn_hit_vfx(enemy, HIT_COLOR, 1.1)
	_mark_heavy(enemy, number_scale)
	_target.take_damage(roundi(damage), player)
	AudioManager.play_sfx("swing")
	CombatJuice.shake(0.15 + 0.04 * _hits)


func _finish_him(enemy: BaseEnemy) -> void:
	player.play_strike(skills.execution_attack)
	if _hits > 0:
		_strike(enemy, _damage * skill.frenzy_final_multiplier * _hits, 2.0)
		AudioManager.play_sfx("boss_slam")
		CombatJuice.shake(0.8)
		CombatJuice.hitstop(0.08)
	print("[Skill] %s : descend après %d coups" % [skill.skill_name, _hits])
	_leave(LEAVE_DISTANCE)


func _get_thrown(enemy: BaseEnemy) -> void:
	print("[Skill] %s : rejeté après %d coups" % [skill.skill_name, _hits])
	player.show_text("Rejeté !", THROWN_COLOR)
	player.play_action(player.anim_hurt)
	AudioManager.play_sfx("boss_slam")
	CombatJuice.shake(0.7)
	_leave(THROWN_DISTANCE)
	# En dernier : la mort du joueur annule la compétence.
	player.health_component.take_damage(enemy.attack_damage, enemy)


## Recule vers là d'où vient le joueur.
func _leave(distance: float) -> void:
	_phase = Phase.LEAVING
	_time_left = LEAVE_DURATION
	_leave_velocity = -player.get_facing_direction() * (distance / LEAVE_DURATION)
	skills.forget_second_press(skill)
	_remove_timer()


## Le cercle rétrécit jusqu'au moment où l'ennemi se relève, puis il tremble.
func _update_timer() -> void:
	var enemy: BaseEnemy = _get_enemy()
	var time_down: float = enemy.get_down_time_left()
	var size: float = maxf(0.02, time_down / maxf(_first_time_down, 0.01))
	_timer_disc.global_position = Vector3(enemy.global_position.x, player.ground_height + 0.07, enemy.global_position.z)
	_timer_disc.scale = Vector3(size, 1.0, size)
	skills.show_second_press_time(skill, size, time_down <= WARNING_TIME)
	if time_down <= WARNING_TIME:
		(_timer_disc.material_override as StandardMaterial3D).albedo_color = Color(THROWN_COLOR, 0.6)
		enemy.visual_root.position.x = randf_range(-TREMBLE, TREMBLE)


func _remove_timer() -> void:
	if is_instance_valid(_timer_disc):
		_timer_disc.queue_free()
	_timer_disc = null
	if is_instance_valid(_target):
		_get_enemy().visual_root.position.x = 0.0


func _clean_up() -> void:
	skills.forget_second_press(skill)
	_remove_timer()
	player.visual_root.position.y = 0.0
	player.end_dash()
