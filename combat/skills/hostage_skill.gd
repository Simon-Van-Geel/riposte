## Relève un ennemi à terre et le tient devant soi : il prend les coups venus de devant (Otage).
##
## Le joueur reste sur place et tourne l'ennemi avec la souris. Chaque coup pris renforce la poussée :
## rappuyer le repousse, blessé d'autant, et il retombe à terre. Trop attendre le laisse se libérer,
## debout, et la force gagnée est perdue.
extends "res://combat/skills/ground_bash_skill.gd"

const SHOVE_LABEL: String = "Repousser"
const HOLD_DISTANCE: float = 0.95
## Pas avant : marteler la touche le repousserait aussitôt.
const MIN_HOLD: float = 0.35
const WARNING_TIME: float = 1.0
const SHOVE_FORCE: float = 6.0
const CHARGE_COLOR: Color = Color(1.0, 0.85, 0.35)
const FREED_COLOR: Color = Color("#ff5a4d")

var _is_holding: bool = false
var _can_shove: bool = false
var _wants_to_shove: bool = false
var _hold_left: float = 0.0
## Coups pris à la place du joueur, jusqu'à [member SkillData.hostage_max_blows].
var _blows: int = 0
var _arc: HostageArc = null


func update(delta: float) -> bool:
	if not _is_holding:
		# La fin du bond peut commencer la prise.
		return super(delta) and not _is_holding
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	if not _is_alive(_target):
		return true
	_hold_left -= delta
	if _wants_to_shove:
		_shove()
		return true
	# Changer de SP ou de version le fait lâcher aussi.
	if _hold_left <= 0.0 or not skills.get_skills().has(skill):
		player.show_text("Libéré !", FREED_COLOR)
		print("[Skill] %s : libéré après %d coups pris" % [skill.skill_name, _blows])
		return true
	if not _can_shove and _hold_left <= skill.hold_duration - MIN_HOLD:
		_can_shove = true
		_offer_shove()

	player.turn_towards(skills.get_cursor_direction(), delta)
	if player.anim_player.current_animation != skills.anim_guard:
		player.play_action(skills.anim_guard)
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
	player.turn_dash_into_cast()
	player.face_now(direction)
	player.health_component.interceptor = _take_instead
	enemy.seize()
	_arc = HostageArc.attach(player, skill.hold_arc)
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
	skills.show_second_press_time(skill, _hold_left / skill.hold_duration, is_struggling)


## Un coup allait toucher le joueur. Renvoie [code]true[/code] si l'ennemi tenu le prend.
## Il n'est blessé qu'à la poussée : sinon il mourrait souvent avant.
func _take_instead(_amount: int, attacker: Node3D) -> bool:
	if not _is_alive(_target) or not _is_covered(attacker):
		return false
	var enemy := _target.get_parent() as BaseEnemy
	enemy.show_blow()
	_spawn_hit_vfx(enemy, HIT_COLOR, 1.5)
	AudioManager.play_sfx("guard_block")
	CombatJuice.shake(0.3)
	_blows = mini(_blows + 1, skill.hostage_max_blows)
	_arc.show_charge(float(_blows) / skill.hostage_max_blows)
	player.show_text(_get_force_text(), CHARGE_COLOR)
	if _can_shove and not _wants_to_shove:
		_offer_shove()
	return true


## Vrai si le coup vient de devant. Un tireur déjà disparu compte comme devant.
func _is_covered(attacker: Node3D) -> bool:
	if attacker == null:
		return true
	var offset: Vector3 = _get_push_from_player(attacker)
	return offset.length_squared() < 0.001 \
		or player.get_facing_direction().angle_to(offset) <= deg_to_rad(skill.hold_arc * 0.5)


func _get_force() -> float:
	return 1.0 + skill.hostage_blow_bonus * _blows


## Force de la poussée, sans décimale inutile : « ×2 », « ×2,5 ».
func _get_force_text() -> String:
	return "×" + ("%.1f" % _get_force()).trim_suffix(".0").replace(".", ",")


func _offer_shove() -> void:
	var label: String = SHOVE_LABEL + " " + _get_force_text()
	if _blows == 0:
		label = SHOVE_LABEL + " !"
	elif _blows == skill.hostage_max_blows:
		label = SHOVE_LABEL + " MAX"
	skills.expect_second_press(skill, label, func() -> void: _wants_to_shove = true)


## Le repousse d'un coup de bouclier : il retombe à terre, à portée des autres compétences.
func _shove() -> void:
	var enemy := _target.get_parent() as BaseEnemy
	var direction: Vector3 = player.get_facing_direction()
	var charge: float = float(_blows) / skill.hostage_max_blows
	var damage: int = roundi(_damage * _get_force())
	_let_go()
	player.play_strike(skills.bash_attack)
	_delay_next_hit(skills.bash_attack.interval_mult)
	_spawn_hit_vfx(enemy, HIT_COLOR, 1.8 + charge)
	_mark_heavy(enemy, 1.3 + 0.9 * charge)
	_push(enemy, direction, SHOVE_FORCE)
	_knock_down(enemy, skill.knockdown_duration)
	_target.take_damage(damage, player)
	AudioManager.play_sfx("guard_block" if _blows == 0 else "boss_slam")
	CombatJuice.shake(0.5 + 0.4 * charge)
	CombatJuice.hitstop(0.06 + 0.04 * charge)
	print("[Skill] %s : repoussé après %d coups pris (%d dégâts)" % [skill.skill_name, _blows, damage])


func _let_go() -> void:
	if not _is_holding:
		return
	_is_holding = false
	skills.forget_second_press(skill)
	player.health_component.interceptor = Callable()
	player.stop_action()
	if is_instance_valid(_arc):
		_arc.queue_free()
	if is_instance_valid(_target):
		(_target.get_parent() as BaseEnemy).release()
