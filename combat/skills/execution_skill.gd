## Coup lent sur l'ennemi visé, bien plus fort s'il est à terre (Exécution).
extends SkillAction

const HIT_COLOR: Color = Color(1.0, 0.85, 0.35)
## Temps où la lame reste plantée après l'impact.
const RECOVERY: float = 0.25
## Le pas en avant commence quand l'épée s'abat.
const LUNGE_TIME: float = 0.15
const LUNGE_SPEED: float = 14.0
## Portée en plus à l'impact, pour une cible qui recule pendant l'élan.
const RANGE_TOLERANCE: float = 0.5
## Onde au sol quand l'ennemi est exécuté à terre.
const SHOCKWAVE_RADIUS: float = 2.2
const SHOCKWAVE_DURATION: float = 0.35
## Clair, pour se distinguer du chiffre doré des dégâts.
const RECHARGE_COLOR: Color = Color(0.75, 0.92, 1.0)
const RECHARGE_TEXT_OFFSET: float = 1.2

var _target: HealthComponent = null
var _damage: float = 0.0
var _time_to_hit: float = 0.0
var _has_swung: bool = false
var _has_hit: bool = false
var _glow: BladeGlow = null


## Un ennemi sélectionné mais trop loin n'est pas remplacé par celui sous le curseur.
func get_blocker() -> String:
	_target = skills.find_target(skill.dash_distance)
	var selected: HealthComponent = player.get_selected_health()
	if selected != null and _target != selected:
		_target = null
	return "aucune cible à portée" if _target == null else ""


func execute() -> void:
	var step: AttackStep = skills.execution_attack
	_damage = player.weapon_manager.get_skill_damage()
	_time_to_hit = step.get_hit_delay(1.0)
	player.begin_cast()
	player.selection.select(_target)
	_face_target()
	player.play_action(step.animation, step.get_anim_speed(1.0))
	_glow = BladeGlow.attach(player.held_sword.get_mesh(), _time_to_hit)
	print("[Skill] %s ! (impact dans %.1fs)" % [skill.skill_name, _time_to_hit])


func update(delta: float) -> bool:
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	_time_to_hit -= delta
	if _has_hit:
		return _time_to_hit <= -RECOVERY

	if _is_alive(_target):
		_face_target()
		if _time_to_hit <= LUNGE_TIME:
			_step_forward(delta)
	if _time_to_hit <= LUNGE_TIME and not _has_swung:
		_has_swung = true
		AudioManager.play_sfx("swing")
	if _time_to_hit <= 0.0:
		_has_hit = true
		_fade_glow()
		_strike()
	return false


func finish() -> void:
	_keep_attacking(_target)


func cancel() -> void:
	_fade_glow()


func _strike() -> void:
	var step: AttackStep = skills.execution_attack
	_delay_next_hit(step.interval_mult)
	if not _is_alive(_target):
		return
	var enemy := _target.get_parent() as Node3D
	if _get_push_from_player(enemy).length() > skill.dash_distance + RANGE_TOLERANCE:
		return

	var is_grounded: bool = enemy.has_method("is_down") and enemy.is_down()
	var damage: int = roundi(_damage * (skill.grounded_multiplier if is_grounded else skill.damage_multiplier))
	_spawn_hit_vfx(enemy, HIT_COLOR, 1.7 if is_grounded else 1.3)
	_mark_heavy(enemy, 2.0 if is_grounded else 1.3)
	_target.take_damage(damage, player)
	_push(enemy, _get_push_from_player(enemy), player.melee_knockback_force * step.knockback_mult)
	AudioManager.play_sfx("skill_aoe")
	if is_grounded:
		AudioManager.play_sfx("boss_slam")
		_spawn_shockwave(enemy.global_position)
	CombatJuice.shake(step.shake if is_grounded else step.shake * 0.6)
	CombatJuice.hitstop(step.hitstop if is_grounded else step.hitstop * 0.5)
	print("[Skill] %s : %d dégâts (à terre : %s)" % [skill.skill_name, damage, is_grounded])
	if is_grounded and skill.recharges_on_grounded_kill and not _is_alive(_target):
		skills.recharge(skill)
		_show_recharge(enemy)


func _spawn_shockwave(at: Vector3) -> void:
	var wave: MeshInstance3D = AttackVFX.create_disc(SHOCKWAVE_RADIUS, 0.04, Color(HIT_COLOR, 0.7))
	player.get_tree().current_scene.add_child(wave)
	wave.global_position = Vector3(at.x, player.ground_height + 0.08, at.z)
	wave.scale = Vector3(0.2, 1.0, 0.2)
	AttackVFX.burst(wave, Vector3.ONE, SHOCKWAVE_DURATION)


## Du côté opposé à l'ennemi : au-dessus du joueur, le grand chiffre des dégâts le couvrirait.
func _show_recharge(enemy: Node3D) -> void:
	var text: FloatingDamage = PlayerController.FLOATING_DAMAGE_SCENE.instantiate()
	player.get_tree().current_scene.add_child(text)
	text.global_position = player.global_position + Vector3(0.0, PlayerController.FLOATING_TEXT_HEIGHT, 0.0) \
		- _get_push_from_player(enemy).normalized() * RECHARGE_TEXT_OFFSET
	text.show_text("Rechargée !", RECHARGE_COLOR, false)


func _fade_glow() -> void:
	if is_instance_valid(_glow):
		_glow.fade()
	_glow = null


func _face_target() -> void:
	var direction: Vector3 = _get_push_from_player(_target.get_parent() as Node3D)
	if direction.length_squared() > 0.001:
		player.face_now(direction.normalized())


func _step_forward(delta: float) -> void:
	var offset: Vector3 = _get_push_from_player(_target.get_parent() as Node3D)
	var gap: float = offset.length() - player.get_reach()
	if gap > 0.0:
		var velocity: Vector3 = offset.normalized() * minf(LUNGE_SPEED, gap / delta)
		player.velocity.x = velocity.x
		player.velocity.z = velocity.z
