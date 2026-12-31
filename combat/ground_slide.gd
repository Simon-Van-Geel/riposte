## Fait glisser un ennemi à terre : il percute les autres, et s'écrase contre les murs (Palet, Harpon).
##
## Il ne subit ses propres dégâts qu'à l'arrêt : il ne meurt pas en route.
class_name GroundSlide
extends Node

const FRICTION: float = 22.0
const IMPACT_RADIUS: float = 1.1
const IMPACT_PUSH: float = 9.0
## Vitesse gardée après chaque ennemi percuté.
const SPEED_KEPT: float = 0.85
const MIN_SPEED: float = 1.5
const TURNS: float = 0.9
## Il est contre un mur s'il avance moins que cette part du déplacement demandé.
const STUCK_RATIO: float = 0.35
## Écart toléré entre l'ennemi et le sol navigable.
const GROUND_MARGIN: float = 0.6
const TIME_DOWN_AFTER: float = 0.8
## Un ennemi tiré s'arrête à cette distance du joueur.
const PULL_REACH: float = 1.5
const HIT_COLOR: Color = Color(1.0, 0.95, 0.7)

## Ennemis en train de glisser : un seul glissement à la fois.
static var _sliding: Dictionary[int, GroundSlide] = {}

var _player: PlayerController = null
var _skill: SkillData = null
## Non typé : l'ennemi peut être libéré pendant le glissement.
var _health: Variant = null
var _health_id: int = 0
var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 0.0
## Tiré vers le joueur, à vitesse constante.
var _is_pulled: bool = false
var _previous: Vector3 = Vector3.ZERO
var _asked: float = 0.0
var _already_hit: Array[HealthComponent] = []


static func start(player: PlayerController, skill: SkillData, health: HealthComponent, direction: Vector3, speed: float) -> void:
	if _sliding.has(health.get_instance_id()):
		return
	var slide := GroundSlide.new()
	slide._player = player
	slide._skill = skill
	slide._health = health
	slide._direction = direction
	slide._speed = speed
	slide._already_hit.append(health)
	slide._health_id = health.get_instance_id()
	_sliding[slide._health_id] = slide
	player.get_tree().current_scene.add_child(slide)


## Tire l'ennemi jusqu'aux pieds du joueur, même s'il glissait déjà ailleurs.
static func pull(player: PlayerController, skill: SkillData, health: HealthComponent) -> void:
	start(player, skill, health, Vector3.ZERO, skill.slide_speed)
	var slide: GroundSlide = _sliding[health.get_instance_id()]
	slide._skill = skill
	slide._speed = skill.slide_speed
	slide._asked = 0.0
	slide._is_pulled = true


static func is_sliding(health: HealthComponent) -> bool:
	return _sliding.has(health.get_instance_id())


func _exit_tree() -> void:
	_sliding.erase(_health_id)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_health) or not is_instance_valid(_player) or (_health as HealthComponent).current_health <= 0:
		queue_free()
		return
	var enemy := (_health as HealthComponent).get_parent() as BaseEnemy
	if not enemy.is_down():
		queue_free()
		return
	var is_stuck: bool = _asked > 0.0 and PlayerSkills.get_flat_distance(enemy.global_position, _previous) < _asked * STUCK_RATIO
	var to_player: Vector3 = _player.global_position - enemy.global_position
	to_player.y = 0.0
	if _is_pulled:
		_direction = to_player.normalized()
	_hit_others(enemy)
	if _is_pulled:
		if to_player.length() <= PULL_REACH:
			_stop(enemy, false)
			return
	else:
		_speed -= FRICTION * delta
	if is_stuck or _speed <= MIN_SPEED or _is_leaving_ground(enemy, delta):
		_stop(enemy, is_stuck)
		return

	_previous = enemy.global_position
	_asked = _speed * delta
	enemy.keep_down(TIME_DOWN_AFTER)
	enemy.slide(_direction * _speed)
	if not _is_pulled:
		enemy.rotation.y += TAU * TURNS * delta * _speed / 6.0


func _hit_others(enemy: BaseEnemy) -> void:
	for health: HealthComponent in _player.skills.collect_enemies(IMPACT_RADIUS, enemy.global_position):
		if _already_hit.has(health):
			continue
		_already_hit.append(health)
		var other := health.get_parent() as BaseEnemy
		var push: Vector3 = _get_push(other.global_position - enemy.global_position)
		HitVFX.spawn(get_tree().current_scene, other.global_position + Vector3.UP, HIT_COLOR, 1.5)
		other.mark_next_hit_heavy(1.3)
		# Comme au billard : un ennemi déjà à terre part à son tour.
		if other.is_down() and not other is BaseBoss:
			GroundSlide.start(_player, _skill, health, push, _speed * SPEED_KEPT)
		else:
			other.apply_knockback(push, IMPACT_PUSH)
			health.take_damage(_get_damage(_skill.slide_impact_multiplier), _player)
		if not _is_pulled:
			_speed *= SPEED_KEPT
		AudioManager.play_sfx("guard_block")
		CombatJuice.shake(0.35)


## Un ennemi percuté part dans le sens du glissement. Devant un ennemi tiré, il s'écarte sur le côté :
## sinon, il serait projeté sur le joueur.
func _get_push(to_other: Vector3) -> Vector3:
	to_other.y = 0.0
	if not _is_pulled:
		return (to_other.normalized() + _direction).normalized()
	var side: Vector3 = _direction.cross(Vector3.UP)
	return side if side.dot(to_other) >= 0.0 else -side


## Ses propres dégâts : ceux du coup, plus un choc par ennemi percuté ou contre un mur.
func _stop(enemy: BaseEnemy, is_wall: bool) -> void:
	enemy.slide(Vector3.ZERO)
	if _is_pulled:
		enemy.keep_down(_skill.knockdown_duration)
	var shocks: float = _already_hit.size() - 1 + (1 if is_wall else 0)
	HitVFX.spawn(get_tree().current_scene, enemy.global_position + Vector3.UP * 0.5, HIT_COLOR, 1.3)
	if is_wall:
		AudioManager.play_sfx("boss_slam")
		CombatJuice.shake(0.6)
	enemy.mark_next_hit_heavy(1.0 + 0.2 * shocks)
	print("[Skill] %s : %d ennemis percutés, mur : %s" % [_skill.skill_name, _already_hit.size() - 1, is_wall])
	(_health as HealthComponent).take_damage(_get_damage(_skill.damage_multiplier + 0.5 * shocks), _player)
	queue_free()


func _get_damage(multiplier: float) -> int:
	return roundi(_player.weapon_manager.get_skill_damage() * multiplier)


func _is_leaving_ground(enemy: BaseEnemy, delta: float) -> bool:
	var map: RID = _player.nav_agent.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	var next: Vector3 = enemy.global_position + _direction * _speed * delta
	return PlayerSkills.get_flat_distance(NavigationServer3D.map_get_closest_point(map, next), next) > GROUND_MARGIN
