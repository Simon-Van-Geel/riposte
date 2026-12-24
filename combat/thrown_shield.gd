## Bouclier lancé : touche sa cible, rebondit d'un ennemi à l'autre, puis revient en main.
##
## Il suit sa cible. Le joueur reste libre pendant le vol.
class_name ThrownShield
extends Node3D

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

var _player: PlayerController = null
var _skill: SkillData = null
var _damage: int = 0
var _bounces_left: int = 0
## Non typé : l'ennemi peut être libéré pendant le vol, et vaut alors [code]null[/code].
var _target: Variant = null
var _is_returning: bool = false
var _already_hit: Array[HealthComponent] = []


## Lance le bouclier que [param player] tient en main vers [param target].
static func throw(player: PlayerController, skill: SkillData, damage: int, target: HealthComponent) -> void:
	var shield := ThrownShield.new()
	shield._player = player
	shield._skill = skill
	shield._damage = damage
	shield._bounces_left = skill.bounce_count
	shield._target = target
	shield._add_visuals(player.held_shield.get_mesh())
	player.get_parent().add_child(shield)
	shield.global_position = get_flight_point(player, player)
	player.held_shield.set_thrown(true)


## Point de passage du bouclier au-dessus de [param body].
static func get_flight_point(player: PlayerController, body: Node3D) -> Vector3:
	return Vector3(body.global_position.x, player.ground_height + HEIGHT, body.global_position.z)


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.held_shield.set_thrown(false)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or PlayerState.is_dead:
		queue_free()
		return
	rotate_y(TAU * TURNS_PER_SECOND * delta)

	# Une cible perdue en vol est remplacée, sans coûter de rebond.
	if not _is_returning and not _is_target_alive():
		_aim_at_next()
	var step: float = _skill.projectile_speed * delta
	if _is_returning:
		if _fly_to(_player, step, CATCH_DISTANCE):
			queue_free()
	elif _fly_to((_target as HealthComponent).get_parent() as Node3D, step, 0.0):
		_hit_target()


## Avance vers [param body]. Renvoie [code]true[/code] une fois à [param reach] mètres de lui.
func _fly_to(body: Node3D, step: float, reach: float) -> bool:
	var destination: Vector3 = get_flight_point(_player, body)
	global_position = global_position.move_toward(destination, step)
	return global_position.distance_to(destination) <= reach + 0.001


func _hit_target() -> void:
	var health := _target as HealthComponent
	var enemy := health.get_parent() as Node3D
	_already_hit.append(health)

	HitVFX.spawn(get_tree().current_scene, global_position, HIT_COLOR, 1.3)
	if enemy.has_method("mark_next_hit_heavy"):
		enemy.mark_next_hit_heavy(1.0)
	health.take_damage(_damage, _player)
	if is_instance_valid(enemy) and enemy.has_method("apply_knockback"):
		var push: Vector3 = enemy.global_position - _player.global_position
		push.y = 0.0
		enemy.apply_knockback(push.normalized(), PUSH)
	AudioManager.play_sfx("guard_block")
	CombatJuice.shake(SHAKE)

	if _bounces_left > 0:
		_bounces_left -= 1
		_aim_at_next()
	else:
		_is_returning = true


func _aim_at_next() -> void:
	_target = _find_next_target()
	_is_returning = _target == null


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

	var halo: MeshInstance3D = AttackVFX.create_disc(HALO_RADIUS, 0.03, HALO_COLOR)
	halo.position.y = -HALO_DROP
	add_child(halo)
