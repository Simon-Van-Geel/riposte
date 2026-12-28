## Bouclier lancé en l'air : il suit sa cible, retombe dessus après un délai, puis revient en main (Enclume).
##
## Le cercle au sol se remplit jusqu'à l'impact. L'ennemi à terre à ce moment-là prend bien plus cher.
class_name FallingShield
extends Node3D

const RISE_DURATION: float = 0.45
const DROP_DURATION: float = 0.22
const SKY_HEIGHT: float = 9.0
const FLIGHT_SCALE: float = 2.6
const MARK_RADIUS: float = 1.3
const MARK_COLOR: Color = Color(1.0, 0.8, 0.25)
const READY_COLOR: Color = Color(0.45, 1.0, 0.55)
const STAY_DURATION: float = 0.25
const CATCH_DISTANCE: float = 0.5
const SHOCKWAVE_RADIUS: float = 3.0
## Vitesse du cercle quand il change d'ennemi.
const MARK_SPEED: float = 25.0

var _player: PlayerController = null
var _skill: SkillData = null
## Non typé : l'ennemi peut être libéré entre-temps.
var _target: Variant = null
var _landing: Vector3 = Vector3.ZERO
var _start: Vector3 = Vector3.ZERO
var _damage: float = 0.0
var _time: float = 0.0
var _has_landed: bool = false
var _model: MeshInstance3D = null
var _outline: MeshInstance3D = null
var _fill: MeshInstance3D = null


static func throw(player: PlayerController, skill: SkillData, target: HealthComponent) -> void:
	var shield := FallingShield.new()
	shield._player = player
	shield._skill = skill
	shield._target = target
	shield._damage = player.weapon_manager.get_skill_damage()
	shield._start = player.global_position + Vector3.UP
	shield._landing = (target.get_parent() as Node3D).global_position
	shield._add_visuals(player.held_shield.get_mesh())
	player.get_parent().add_child(shield)
	player.held_shield.set_thrown(true)
	shield._place_marks()
	shield._model.global_position = shield._start


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.held_shield.set_thrown(false)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or PlayerState.is_dead:
		queue_free()
		return
	_time += delta
	_model.rotate_y(TAU * 3.0 * delta)
	if _has_landed:
		_fly_home(delta)
		return
	_follow_fallen()
	if _is_target_alive():
		var enemy_position: Vector3 = ((_target as HealthComponent).get_parent() as Node3D).global_position
		_landing = _landing.move_toward(enemy_position, MARK_SPEED * delta)
	_place_marks()

	var time_left: float = _skill.fall_delay - _time
	var sky: Vector3 = _landing + Vector3.UP * SKY_HEIGHT
	if _time < RISE_DURATION:
		_model.global_position = _start.lerp(sky, ease(_time / RISE_DURATION, 0.6))
	elif time_left <= DROP_DURATION:
		_model.visible = true
		_model.global_position = sky.lerp(_landing + Vector3.UP * 0.6, 1.0 - maxf(time_left, 0.0) / DROP_DURATION)
	else:
		# Il cacherait le combat, vu du dessus.
		_model.visible = false
	if time_left <= 0.0:
		_land()


## Le bouclier préfère un ennemi à terre à celui qu'il visait, s'il est toujours debout.
func _follow_fallen() -> void:
	if _is_target_alive() and ((_target as HealthComponent).get_parent() as BaseEnemy).is_down():
		return
	var fallen: HealthComponent = _player.skills.find_grounded_target(_skill.dash_distance)
	if fallen != null:
		_target = fallen


func _land() -> void:
	_has_landed = true
	_time = 0.0
	_outline.queue_free()
	_fill.queue_free()
	if not _is_target_alive():
		AudioManager.play_sfx("guard_block")
		return
	var health := _target as HealthComponent
	var enemy := health.get_parent() as BaseEnemy
	var is_grounded: bool = enemy.is_down()
	var multiplier: float = _skill.grounded_multiplier if is_grounded else _skill.damage_multiplier
	var damage: int = roundi(_damage * multiplier)
	HitVFX.spawn(get_tree().current_scene, _landing + Vector3.UP, MARK_COLOR, 2.0 if is_grounded else 1.2)
	enemy.mark_next_hit_heavy(2.2 if is_grounded else 1.0)
	health.take_damage(damage, _player)
	AudioManager.play_sfx("boss_slam" if is_grounded else "guard_block")
	CombatJuice.shake(1.0 if is_grounded else 0.3)
	CombatJuice.hitstop(0.1 if is_grounded else 0.03)
	if is_grounded:
		var wave: MeshInstance3D = AttackVFX.create_disc(SHOCKWAVE_RADIUS, 0.04, Color(MARK_COLOR, 0.7))
		get_tree().current_scene.add_child(wave)
		wave.global_position = Vector3(_landing.x, _player.ground_height + 0.08, _landing.z)
		wave.scale = Vector3(0.2, 1.0, 0.2)
		AttackVFX.burst(wave, Vector3.ONE, 0.4)
	print("[Skill] %s : %d dégâts (à terre : %s)" % [_skill.skill_name, damage, is_grounded])


func _fly_home(delta: float) -> void:
	if _time < STAY_DURATION:
		return
	var home: Vector3 = _player.global_position + Vector3.UP
	_model.global_position = _model.global_position.move_toward(home, _skill.projectile_speed * delta)
	if _model.global_position.distance_to(home) <= CATCH_DISTANCE:
		queue_free()


func _is_target_alive() -> bool:
	return is_instance_valid(_target) and (_target as HealthComponent).current_health > 0


## Vert quand l'ennemi est à terre : le coup sera énorme.
func _place_marks() -> void:
	var ground := Vector3(_landing.x, _player.ground_height + 0.07, _landing.z)
	_outline.global_position = ground
	_fill.global_position = ground + Vector3.UP * 0.02
	var progress: float = clampf(_time / _skill.fall_delay, 0.02, 1.0)
	_fill.scale = Vector3(progress, 1.0, progress)
	var is_ready: bool = _is_target_alive() and ((_target as HealthComponent).get_parent() as BaseEnemy).is_down()
	(_fill.material_override as StandardMaterial3D).albedo_color = Color(READY_COLOR if is_ready else MARK_COLOR, 0.5)


func _add_visuals(held: MeshInstance3D) -> void:
	_model = MeshInstance3D.new()
	_model.mesh = held.mesh
	_model.material_override = held.material_override
	_model.scale = held.global_basis.get_scale() * FLIGHT_SCALE
	add_child(_model)
	_outline = AttackVFX.create_disc(MARK_RADIUS, 0.03, Color(MARK_COLOR, 0.25))
	add_child(_outline)
	_fill = AttackVFX.create_disc(MARK_RADIUS, 0.03, Color(MARK_COLOR, 0.5))
	add_child(_fill)
