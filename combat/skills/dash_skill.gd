## Ruée vers le curseur, qui touche chaque ennemi une seule fois (Charge).
extends SkillAction

const DURATION: float = 0.15
const HIT_COLOR: Color = Color(1.0, 0.55, 0.25)

var _time_left: float = DURATION
var _direction: Vector3 = Vector3.FORWARD
var _damage: int = 0
var _already_hit: Array[HealthComponent] = []


func execute() -> void:
	_direction = skills.get_cursor_direction()
	_damage = _get_damage()
	player.interrupt()
	player.begin_dash()
	player.face_now(_direction)

	AudioManager.play_sfx("skill_dash")
	CombatJuice.shake(0.1)
	_hit_new_enemies()
	print("[Skill] %s ! (Dash %.1fm, %d dégâts d'impact)" % [skill.skill_name, skill.dash_distance, _damage])


func update(delta: float) -> bool:
	_time_left -= delta
	var velocity: Vector3 = _direction * (skill.dash_distance / DURATION)
	player.velocity.x = velocity.x
	player.velocity.z = velocity.z
	_hit_new_enemies()
	return _time_left <= 0.0


func _hit_new_enemies() -> void:
	if _damage <= 0:
		return

	var has_hit: bool = false
	for health: HealthComponent in skills.collect_enemies(skill.radius, player.global_position):
		if _already_hit.has(health):
			continue
		_already_hit.append(health)
		var enemy := health.get_parent() as Node3D
		_mark_heavy(enemy)
		_spawn_hit_vfx(enemy, HIT_COLOR, 1.25)
		health.take_damage(_damage, player)
		_push(enemy, _direction, skills.knockback_force)
		has_hit = true

	if has_hit:
		CombatJuice.shake(skills.hit_shake * 0.85)
		CombatJuice.hitstop(skills.hitstop_duration * 0.75)
