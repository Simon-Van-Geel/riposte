## Garde courte : bloque le premier coup reçu et le rend plus fort à celui qui l'a donné (Riposte).
extends SkillAction

const PROJECTILE_SCENE: PackedScene = preload("res://combat/skill_projectile.tscn")
const BLOCK_COLOR: Color = Color(1.0, 0.95, 0.7)
const HIT_COLOR: Color = Color(1.0, 0.85, 0.35)
const FRONT_DISTANCE: float = 0.7
const CHEST_HEIGHT: float = 0.3
const NUMBER_SCALE: float = 1.7
## Un ennemi qui tombe recule moins : il reste à portée.
const KNOCKDOWN_PUSH: float = 0.4

var _health: HealthComponent = null
var _glow: GuardGlow = null
var _time_left: float = 0.0
var _attacker: HealthComponent = null
var _blocked_damage: int = 0
## Temps avant l'impact du contre-coup.
var _strike_delay: float = 0.0
var _has_strike: bool = false


func execute() -> void:
	player.begin_guard()
	_time_left = skill.guard_duration
	_health = player.health_component
	_health.is_blocking = true
	_health.damage_blocked.connect(_on_damage_blocked)

	player.play_action(skills.anim_guard)
	_glow = GuardGlow.attach(player, skill.guard_duration)
	AudioManager.play_sfx("guard")
	print("[Skill] %s ! (garde de %.1fs)" % [skill.skill_name, skill.guard_duration])


func update(delta: float) -> bool:
	_time_left -= delta
	if _has_strike:
		_strike_delay -= delta
		if _strike_delay <= 0.0:
			_has_strike = false
			_strike()
	return _time_left <= 0.0


## Continue d'attaquer l'ennemi, s'il a survécu et que le joueur n'en a pas sélectionné un autre.
func finish() -> void:
	if _health.is_blocking:
		player.stop_action()
	_end()
	if not _is_attacker_alive():
		return
	var selected: HealthComponent = player.get_selected_health()
	if selected == null or selected == _attacker:
		player.set_target(_attacker.get_parent() as Node3D, _attacker)


func cancel() -> void:
	_end()


func _end() -> void:
	_health.is_blocking = false
	_health.is_invulnerable = false
	if _health.damage_blocked.is_connected(_on_damage_blocked):
		_health.damage_blocked.disconnect(_on_damage_blocked)
	if is_instance_valid(_glow):
		_glow.fade()


## Un seul coup : les suivants sont ignorés pendant le contre-coup.
func _on_damage_blocked(amount: int, attacker: Node3D) -> void:
	_health.is_blocking = false
	_health.is_invulnerable = true
	_blocked_damage = amount
	_time_left = skill.guard_protection
	_attacker = HealthComponent.find_on(attacker) if attacker != null else null

	if _is_attacker_alive():
		var step: AttackStep = skills.riposte_attack
		_has_strike = true
		_strike_delay = step.get_hit_delay(1.0)
		_time_left = maxf(_time_left, _strike_delay)
		player.face_now(_get_direction())
		player.play_action(step.animation, step.get_anim_speed(1.0))
	else:
		player.play_action(skills.anim_block)
	_show_block()


func _show_block() -> void:
	if is_instance_valid(_glow):
		_glow.burst()
	var front: Vector3 = player.global_position + player.get_facing_direction() * FRONT_DISTANCE
	HitVFX.spawn(player.get_tree().current_scene, front + Vector3(0.0, CHEST_HEIGHT, 0.0), BLOCK_COLOR, 1.6)
	player.show_text("Bloqué !", BLOCK_COLOR)
	AudioManager.play_sfx("guard_block")
	CombatJuice.shake(skills.block_shake)
	CombatJuice.hitstop(skills.block_hitstop)


## Rend le coup : au corps à corps si l'ennemi est près, sinon comme un projectile.
func _strike() -> void:
	if not _is_attacker_alive():
		return
	var enemy := _attacker.get_parent() as Node3D
	var step: AttackStep = skills.riposte_attack
	var direction: Vector3 = _get_direction()
	var damage: int = roundi(_blocked_damage + player.weapon_manager.get_skill_damage() * skill.damage_multiplier)
	player.face_now(direction)
	_delay_next_hit(step.interval_mult)
	AudioManager.play_sfx("swing")

	if PlayerSkills.get_flat_distance(enemy.global_position, player.global_position) > skill.radius:
		_throw_back(direction, damage)
	else:
		_spawn_hit_vfx(enemy, HIT_COLOR, 1.8)
		_mark_heavy(enemy, NUMBER_SCALE)
		_attacker.take_damage(damage, player)
		var push: float = player.melee_knockback_force * step.knockback_mult
		_push(enemy, direction, push * KNOCKDOWN_PUSH if skill.knockdown_duration > 0.0 else push)
		_knock_down(enemy, skill.knockdown_duration)
		KnockdownWave.release(player, enemy, skill.wave_radius, skill.wave_knockdown_duration)
	CombatJuice.shake(step.shake)
	CombatJuice.hitstop(step.hitstop)
	print("[Skill] %s : %d dégâts bloqués, %d rendus" % [skill.skill_name, _blocked_damage, damage])


func _throw_back(direction: Vector3, damage: int) -> void:
	var projectile := PROJECTILE_SCENE.instantiate() as SkillProjectile
	player.get_parent().add_child(projectile)
	projectile.global_position = player.global_position + direction * FRONT_DISTANCE
	projectile.number_scale = NUMBER_SCALE
	projectile.knockdown_duration = skill.knockdown_duration
	projectile.wave_radius = skill.wave_radius
	projectile.wave_knockdown_duration = skill.wave_knockdown_duration
	projectile.setup(direction, skill.projectile_speed, damage, player)


func _is_attacker_alive() -> bool:
	return is_instance_valid(_attacker) and _attacker.current_health > 0


func _get_direction() -> Vector3:
	var to_enemy: Vector3 = _get_push_from_player(_attacker.get_parent() as Node3D)
	return to_enemy.normalized() if to_enemy.length_squared() > 0.001 else player.get_facing_direction()
