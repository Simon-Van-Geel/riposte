## Bouclier lancé : touche sa cible, rebondit d'un ennemi à l'autre, puis revient en main.
##
## Il suit sa cible. Le joueur reste libre pendant le vol.
##
## Avec un temps d'attente ([member SkillData.recall_wait], variante Rappel), il reste au bout de son vol
## jusqu'à une deuxième pression, puis blesse les ennemis sur son retour.
class_name ThrownShield
extends Node3D

enum State { OUTBOUND, WAITING, RETURNING }

## Hauteur de vol au-dessus du sol, à la poitrine des personnages.
const HEIGHT: float = 1.0
const TURNS_PER_SECOND: float = 3.0
## Il est repris en main à cette distance du joueur.
const CATCH_DISTANCE: float = 0.5
const HIT_COLOR: Color = Color(1.0, 0.95, 0.7)
const HALO_COLOR: Color = Color(1.0, 0.8, 0.25, 0.45)
const HALO_RADIUS: float = 0.75
## Sous le bord du bouclier, sinon il le cache.
const HALO_DROP: float = 0.27
## Agrandi en vol, pour se lire vu du dessus.
const FLIGHT_SCALE: float = 1.8
const PUSH: float = 2.0
const SHAKE: float = 0.15
const RECALL_LABEL: String = "Rappeler"
## Au retour, il cherche des ennemis au moins tous les 0,2 m : aucun n'est sauté entre deux images.
const SWEEP_STEP: float = 0.2
## Battements du halo par seconde pendant l'attente, puis juste avant qu'il revienne seul.
const PULSE_RATE: float = 1.2
const LAST_PULSE_RATE: float = 4.0
const LAST_PULSES_TIME: float = 1.25

var _player: PlayerController = null
var _skill: SkillData = null
var _damage: int = 0
var _bounces_left: int = 0
## Non typé : l'ennemi peut être libéré pendant le vol, et vaut alors [code]null[/code].
var _target: Variant = null
## Dernière place connue de la cible.
var _target_point: Vector3 = Vector3.ZERO
var _state: State = State.OUTBOUND
var _wait_left: float = 0.0
var _pulse: float = 0.0
var _halo: MeshInstance3D = null
var _already_hit: Array[HealthComponent] = []


## Lance le bouclier que [param player] tient en main vers [param target].
static func throw(player: PlayerController, skill: SkillData, damage: int, target: HealthComponent,
		shield: ThrownShield = ThrownShield.new()) -> void:
	shield._player = player
	shield._skill = skill
	shield._damage = damage
	shield._bounces_left = skill.bounce_count
	shield._wait_left = skill.recall_wait
	shield._target = target
	shield._add_visuals(player.held_shield.get_mesh())
	player.get_parent().add_child(shield)
	shield.global_position = get_flight_point(player, player)
	player.held_shield.set_thrown(true)
	if shield._is_recallable():
		player.skills.expect_second_press(skill, RECALL_LABEL, shield.recall)
		SPManager.sp_toggled.connect(shield._on_skills_changed.unbind(2))
		SPManager.variants_changed.connect(shield._on_skills_changed)


## Point de passage du bouclier au-dessus de [param body].
static func get_flight_point(player: PlayerController, body: Node3D) -> Vector3:
	return Vector3(body.global_position.x, player.ground_height + HEIGHT, body.global_position.z)


## Le ramène au joueur, dès qu'il a touché s'il est encore à l'aller.
func recall() -> void:
	_bounces_left = 0
	_wait_left = 0.0


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.held_shield.set_thrown(false)
		_player.skills.forget_second_press(_skill)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or PlayerState.is_dead:
		queue_free()
		return
	rotate_y(TAU * TURNS_PER_SECOND * delta)

	# Une cible perdue en vol est remplacée, sans coûter de rebond. À rappeler, il finit son vol sans elle.
	if _state == State.OUTBOUND and not _is_target_alive() and not _is_recallable():
		_aim_at_next()
	if _state == State.WAITING:
		_wait(delta)

	var step: float = _skill.projectile_speed * delta
	if _state == State.OUTBOUND:
		_fly_out(step)
	elif _state == State.RETURNING and _fly_home(step):
		queue_free()


func _fly_out(step: float) -> void:
	if _is_target_alive():
		_target_point = get_flight_point(_player, (_target as HealthComponent).get_parent() as Node3D)
	if not _fly_to(_target_point, step, 0.0):
		return
	if _is_target_alive():
		_hit_target()
	else:
		_end_outbound()


## Attend sur place. Le halo bat jusqu'à la largeur que le retour touchera.
func _wait(delta: float) -> void:
	_wait_left -= delta
	_player.skills.show_second_press_time(_skill, _wait_left / _skill.recall_wait, _wait_left <= LAST_PULSES_TIME)
	_pulse += delta * (LAST_PULSE_RATE if _wait_left <= LAST_PULSES_TIME else PULSE_RATE)
	_halo.scale = Vector3.ONE * lerpf(1.0, _skill.recall_radius / HALO_RADIUS, 0.5 - 0.5 * cos(TAU * _pulse))
	if _wait_left <= 0.0:
		_start_return()


## Avance vers le joueur. Renvoie [code]true[/code] une fois à portée de main.
func _fly_home(step: float) -> bool:
	var home: Vector3 = get_flight_point(_player, _player)
	if not _is_recallable():
		return _fly_to(home, step, CATCH_DISTANCE)

	var push: Vector3 = home - global_position
	var sweeps: int = ceili(step / SWEEP_STEP)
	_hit_around(push)
	for i: int in sweeps:
		var is_home: bool = _fly_to(home, step / sweeps, CATCH_DISTANCE)
		_hit_around(push)
		if is_home:
			return true
	return false


## Avance vers [param destination]. Renvoie [code]true[/code] une fois à [param reach] mètres d'elle.
func _fly_to(destination: Vector3, step: float, reach: float) -> bool:
	global_position = global_position.move_toward(destination, step)
	return global_position.distance_to(destination) <= reach + 0.001


func _hit_target() -> void:
	var health := _target as HealthComponent
	_hit(health, (health.get_parent() as Node3D).global_position - _player.global_position)
	_play_impact()

	if _bounces_left > 0:
		_bounces_left -= 1
		_aim_at_next()
	else:
		_end_outbound()


## Blesse les ennemis à portée du retour, une fois chacun.
func _hit_around(push: Vector3) -> void:
	var has_hit: bool = false
	for health: HealthComponent in _player.skills.collect_enemies(_skill.recall_radius, global_position):
		if not _already_hit.has(health):
			_hit(health, push)
			has_hit = true
	if has_hit:
		_play_impact()


## Blesse un ennemi et le pousse un peu dans la direction [param push].
func _hit(health: HealthComponent, push: Vector3) -> void:
	var enemy := health.get_parent() as Node3D
	_already_hit.append(health)

	HitVFX.spawn(get_tree().current_scene, get_flight_point(_player, enemy), HIT_COLOR, 1.3)
	if enemy.has_method("mark_next_hit_heavy"):
		enemy.mark_next_hit_heavy(1.0)
	health.take_damage(_damage, _player)
	if is_instance_valid(enemy) and enemy.has_method("apply_knockback"):
		push.y = 0.0
		enemy.apply_knockback(push.normalized(), PUSH)


func _play_impact() -> void:
	AudioManager.play_sfx("guard_block")
	CombatJuice.shake(SHAKE)


func _aim_at_next() -> void:
	_target = _find_next_target()
	if _target == null:
		_end_outbound()


func _end_outbound() -> void:
	if _wait_left > 0.0:
		_state = State.WAITING
	else:
		_start_return()


func _start_return() -> void:
	_state = State.RETURNING
	if _is_recallable():
		_already_hit.clear()
		_halo.scale = Vector3.ONE
		_player.skills.forget_second_press(_skill)
		AudioManager.play_sfx("skill_projectile")


## Le joueur n'a plus cette compétence : le bouclier revient aussitôt, même à l'aller.
func _on_skills_changed() -> void:
	if _state != State.RETURNING and not _player.skills.get_skills().has(_skill):
		_start_return()


func _is_recallable() -> bool:
	return _skill.recall_wait > 0.0


## Ennemi le plus proche du bouclier, pas encore touché et sans mur entre les deux.
func _find_next_target() -> HealthComponent:
	var nearest: HealthComponent = null
	var nearest_distance: float = _skill.radius
	for health: HealthComponent in _player.skills.collect_enemies(_skill.radius, global_position):
		var enemy := health.get_parent() as Node3D
		var distance: float = PlayerSkills.get_flat_distance(enemy.global_position, global_position)
		if distance <= nearest_distance and not _already_hit.has(health) \
				and _player.skills.has_line_of_sight(global_position, get_flight_point(_player, enemy)):
			nearest = health
			nearest_distance = distance
	return nearest


func _is_target_alive() -> bool:
	return is_instance_valid(_target) and (_target as HealthComponent).current_health > 0


## Copie du bouclier tenu, à plat, avec un halo pour le suivre des yeux.
func _add_visuals(held: MeshInstance3D) -> void:
	if held != null:
		var mesh := MeshInstance3D.new()
		mesh.mesh = held.mesh
		mesh.material_override = held.material_override
		mesh.scale = held.global_basis.get_scale() * FLIGHT_SCALE
		mesh.rotation.x = -PI * 0.5
		add_child(mesh)

	_halo = AttackVFX.create_disc(HALO_RADIUS, 0.03, HALO_COLOR)
	_halo.position.y = -HALO_DROP
	add_child(_halo)
