## Relève un ennemi à terre et le tient devant soi : il prend les coups venus de devant (Otage).
##
## Le joueur marche plus lentement et l'oriente avec la souris. Rappuyer repousse l'ennemi, qui retombe à terre.
## Trop attendre le laisse se libérer, debout.
extends "res://combat/skills/ground_bash_skill.gd"

const SHOVE_LABEL: String = "Repousser !"
const HOLD_DISTANCE: float = 0.95
## Pas avant : marteler la touche le repousserait aussitôt.
const MIN_HOLD: float = 0.35
const WARNING_TIME: float = 1.0
const SHOVE_FORCE: float = 6.0
const FREED_COLOR: Color = Color("#ff5a4d")
## Moment de la garde dont le joueur garde la pose des bras.
const POSE_TIME: float = 0.5

var _is_holding: bool = false
var _can_shove: bool = false
var _wants_to_shove: bool = false
var _hold_left: float = 0.0
var _arc: HostageArc = null
var _pose: ArmsPose = null


func update(delta: float) -> bool:
	if not _is_holding:
		# La fin du bond peut commencer la prise.
		return super(delta) and not _is_holding
	if not _is_alive(_target):
		return true
	_hold_left -= delta
	if _wants_to_shove:
		_shove()
		return true
	# Changer de SP ou de version le fait lâcher aussi.
	if _hold_left <= 0.0 or not skills.get_skills().has(skill):
		player.show_text("Libéré !", FREED_COLOR)
		return true
	if not _can_shove and _hold_left <= skill.hold_duration - MIN_HOLD:
		_can_shove = true
		skills.expect_second_press(skill, SHOVE_LABEL, func() -> void: _wants_to_shove = true)

	player.turn_towards(skills.get_cursor_direction(), delta)
	_place()
	return false


func finish() -> void:
	_let_go()
	super()


func cancel() -> void:
	_let_go()
	super()


func _use_body(enemy: BaseEnemy, direction: Vector3) -> void:
	_is_holding = true
	_hold_left = skill.hold_duration
	player.end_dash()
	player.begin_hold(skill.hold_speed_ratio)
	player.face_now(direction)
	player.health_component.interceptor = _take_instead
	enemy.seize()
	_arc = HostageArc.attach(player, skill.hold_arc)
	_pose = ArmsPose.attach(player.visual_root, player.anim_player.get_animation(skills.anim_guard), POSE_TIME)
	_place()
	AudioManager.play_sfx("guard")
	CombatJuice.shake(0.3)
	print("[Skill] %s : tenu %.1f s au plus" % [skill.skill_name, skill.hold_duration])


## Pose l'ennemi devant le joueur, sans le faire entrer dans un mur ni passer au-dessus du vide.
func _place() -> void:
	var direction: Vector3 = player.get_facing_direction()
	var point: Vector3 = player.global_position + direction * HOLD_DISTANCE
	var map: RID = player.nav_agent.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(map) != 0:
		point = NavigationServer3D.map_get_closest_point(map, point)
	var is_struggling: bool = _hold_left <= WARNING_TIME
	(_target.get_parent() as BaseEnemy).hold_at(point, direction, is_struggling)
	_arc.show_time(_hold_left / skill.hold_duration, is_struggling)


## Un coup allait toucher le joueur. Renvoie [code]true[/code] si l'ennemi tenu le prend.
func _take_instead(amount: int, attacker: Node3D) -> bool:
	if not _is_alive(_target) or not _is_covered(attacker):
		return false
	var enemy := _target.get_parent() as Node3D
	_spawn_hit_vfx(enemy, HIT_COLOR, 1.5)
	_mark_heavy(enemy, 1.3)
	AudioManager.play_sfx("guard_block")
	CombatJuice.shake(0.3)
	_target.take_damage(roundi(amount * skill.hostage_damage_multiplier), attacker)
	return true


## Vrai si le coup vient de devant. Un tireur déjà disparu compte comme devant.
func _is_covered(attacker: Node3D) -> bool:
	if attacker == null:
		return true
	var offset: Vector3 = _get_push_from_player(attacker)
	return offset.length_squared() < 0.001 \
		or player.get_facing_direction().angle_to(offset) <= deg_to_rad(skill.hold_arc * 0.5)


## Le repousse d'un coup de bouclier : il retombe à terre, à portée des autres compétences.
func _shove() -> void:
	var enemy := _target.get_parent() as BaseEnemy
	var direction: Vector3 = player.get_facing_direction()
	_let_go()
	player.play_strike(skills.bash_attack)
	_delay_next_hit(skills.bash_attack.interval_mult)
	_spawn_hit_vfx(enemy, HIT_COLOR, 1.8)
	_mark_heavy(enemy, 1.3)
	_push(enemy, direction, SHOVE_FORCE)
	_knock_down(enemy, skill.knockdown_duration)
	_target.take_damage(_damage, player)
	AudioManager.play_sfx("guard_block")
	CombatJuice.shake(0.5)
	CombatJuice.hitstop(0.06)


func _let_go() -> void:
	if not _is_holding:
		return
	_is_holding = false
	skills.forget_second_press(skill)
	player.health_component.interceptor = Callable()
	player.end_hold()
	if is_instance_valid(_arc):
		_arc.queue_free()
	if is_instance_valid(_pose):
		_pose.queue_free()
	if is_instance_valid(_target):
		(_target.get_parent() as BaseEnemy).release()
