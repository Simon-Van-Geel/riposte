## Tourne en se déplaçant et frappe tout autour à intervalle régulier (Tourbillon).
extends SkillAction

const HIT_COLOR: Color = Color(0.45, 0.85, 1.0)
## Pas la couleur de la SP : le rouge du Guerrier se confondrait avec les zones de danger.
const TRAIL_COLOR: Color = Color(0.85, 0.95, 1.0)

var _trail: SpinTrail = null
var _damage: int = 0
var _time_left: float = 0.0
var _time_to_hit: float = 0.0
var _hits_left: int = 0


func execute() -> void:
	_damage = _get_damage()
	_time_left = skill.spin_duration
	_hits_left = roundi(skill.spin_duration / skill.spin_interval)
	# Un demi-tour d'élan : le premier coup suit de près la touche.
	_time_to_hit = skill.spin_interval * 0.5

	player.begin_spin(skills.anim_spin, skill.spin_interval)
	_trail = SpinTrail.attach(player.visual_root, skill.radius, skill.spin_interval, TRAIL_COLOR)
	AudioManager.play_sfx("swing")
	print("[Skill] %s ! (%d coups de %d dégâts, rayon %.1fm)" % [skill.skill_name, _hits_left, _damage, skill.radius])


func update(delta: float) -> bool:
	_time_left -= delta
	_time_to_hit -= delta
	if _time_to_hit <= 0.0 and _hits_left > 0:
		_time_to_hit += skill.spin_interval
		_hits_left -= 1
		_hit_around(_hits_left == 0)
	return _time_left <= 0.0


func finish() -> void:
	player.end_spin()
	if is_instance_valid(_trail):
		_trail.fade()


func cancel() -> void:
	finish()


## Le dernier coup repousse fort ; les autres gardent les ennemis dans la zone.
func _hit_around(is_last: bool) -> void:
	var targets: Array[HealthComponent] = skills.collect_enemies(skill.radius, player.global_position)
	for health: HealthComponent in targets:
		var enemy := health.get_parent() as Node3D
		if is_last:
			_mark_heavy(enemy)
		_spawn_hit_vfx(enemy, HIT_COLOR, 1.4 if is_last else 0.8)
		health.take_damage(_damage, player)
		_push(enemy, _get_push_from_player(enemy), skills.knockback_force if is_last else skills.spin_push)

	AudioManager.play_sfx("skill_aoe" if is_last else "swing")
	if is_last:
		SkillVFX.spawn_ring(player, skill.radius, TRAIL_COLOR)
	if not targets.is_empty():
		CombatJuice.shake(skills.hit_shake if is_last else skills.spin_shake)
		CombatJuice.hitstop(skills.hitstop_duration if is_last else skills.spin_hitstop)
