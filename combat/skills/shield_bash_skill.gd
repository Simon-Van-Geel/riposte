## Bond bouclier en avant sur l'ennemi visé, qui le fragilise (Coup de bouclier).
extends SkillAction

const HIT_COLOR: Color = Color(1.0, 0.95, 0.7)
## Pas la couleur de la SP : le rouge du Guerrier se confondrait avec les zones de danger.
const RING_COLOR: Color = Color(1.0, 0.8, 0.25)
const SPEED: float = 32.0
const MAX_DURATION: float = 0.3
const ARRIVAL_GAP: float = 0.05
## Écart encore accepté si un obstacle a freiné le bond.
const MAX_HIT_GAP: float = 0.8
const PUSH: float = 2.0

var _target: HealthComponent = null
var _damage: int = 0
var _time_left: float = MAX_DURATION


func get_blocker() -> String:
	_target = skills.find_target(skill.dash_distance)
	if _target == null:
		return "aucune cible à portée"
	return "" if player.has_clear_path(_target.get_parent() as Node3D) else "cible inatteignable"


func execute() -> void:
	_damage = _get_damage()
	player.interrupt()
	player.selection.select(_target)
	player.begin_dash(true)
	player.play_action(skills.anim_guard)
	AudioManager.play_sfx("skill_dash")
	print("[Skill] %s ! (%d dégâts)" % [skill.skill_name, _damage])


func update(delta: float) -> bool:
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	if not _is_alive(_target):
		return true
	_time_left -= delta

	var offset: Vector3 = _get_push_from_player(_target.get_parent() as Node3D)
	var direction: Vector3 = offset.normalized() if offset.length_squared() > 0.001 else player.get_facing_direction()
	var gap: float = offset.length() - player.get_reach()
	player.face_now(direction)
	if gap <= ARRIVAL_GAP or _time_left <= 0.0:
		if gap <= MAX_HIT_GAP:
			_hit(direction)
		return true

	var velocity: Vector3 = direction * minf(SPEED, gap / delta)
	player.velocity.x = velocity.x
	player.velocity.z = velocity.z
	return false


func finish() -> void:
	player.end_dash()
	_keep_attacking(_target)


func cancel() -> void:
	player.end_dash()


func _hit(direction: Vector3) -> void:
	_strike(_target)
	_push(_target.get_parent() as Node3D, direction, PUSH)
	CombatJuice.shake(skills.bash_attack.shake)
	CombatJuice.hitstop(skills.bash_attack.hitstop)


## Blesse [param health] d'un coup de bouclier, puis le fragilise.
func _strike(health: HealthComponent) -> void:
	var enemy := health.get_parent() as Node3D
	var step: AttackStep = skills.bash_attack
	player.play_strike(step)
	_delay_next_hit(step.interval_mult)
	_spawn_hit_vfx(enemy, HIT_COLOR, 1.5)
	_mark_heavy(enemy)
	health.take_damage(_damage, player)
	# Après les dégâts : le coup lui-même n'est pas augmenté.
	if _is_alive(health):
		health.apply_mark(skill.mark_bonus, skill.mark_duration)
		MarkIndicator.attach(enemy, health, RING_COLOR, player.ground_height)
	AudioManager.play_sfx("guard_block")
