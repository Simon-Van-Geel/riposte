## Bouclier accroché à un ennemi à terre : il le cloue au sol, puis une deuxième pression le tire
## jusqu'au joueur (Harpon).
##
## Un ennemi debout ou un boss, trop lourd, est seulement touché : le bouclier revient en main.
class_name HarpoonShield
extends ThrownShield

const PULL_LABEL: String = "Tirer !"
## Posé sur le corps de l'ennemi.
const HOOK_HEIGHT: float = 0.45
const ROPE_WIDTH: float = 0.12
const ROPE_COLOR: Color = Color(1.0, 0.82, 0.35, 0.85)
const ROPE_ENDING_COLOR: Color = Color(1.0, 0.36, 0.3, 0.9)
const ENDING_TIME: float = 1.0
const PULL_SHAKE: float = 0.3

## Temps à terre de l'ennemi au moment où il est accroché.
var _hook_time: float = 0.0
var _is_pulling: bool = false
var _rope: MeshInstance3D = null


## Lance le bouclier que [param player] tient en main vers [param target].
static func hook(player: PlayerController, skill: SkillData, damage: int, target: HealthComponent) -> void:
	throw(player, skill, damage, target, HarpoonShield.new())


func _hit_target() -> void:
	var enemy := (_target as HealthComponent).get_parent() as BaseEnemy
	super()
	if enemy == null or not enemy.is_down():
		return
	if enemy is BaseBoss:
		_player.show_text("Trop lourd !", HIT_COLOR)
	elif _player.skills.get_skills().has(_skill):
		_attach_to(enemy)


func _attach_to(enemy: BaseEnemy) -> void:
	_state = State.WAITING
	enemy.keep_down(_skill.hook_duration)
	_hook_time = enemy.get_down_time_left()
	_rope = AttackVFX.create_box(Vector3(ROPE_WIDTH, ROPE_WIDTH, 1.0), ROPE_COLOR)
	_rope.top_level = true
	add_child(_rope)
	_player.skills.expect_second_press(_skill, PULL_LABEL, _pull)
	SPManager.sp_toggled.connect(_on_skills_changed.unbind(2))
	SPManager.variants_changed.connect(_on_skills_changed)


## Reste sur l'ennemi tant qu'il est à terre, puis pendant qu'il est tiré.
func _wait(_delta: float) -> void:
	if not _is_still_hooked():
		_start_return()
		return
	var enemy := (_target as HealthComponent).get_parent() as BaseEnemy
	rotation.y = 0.0
	global_position = Vector3(enemy.global_position.x, _player.ground_height + HOOK_HEIGHT, enemy.global_position.z)
	var is_ending: bool = not _is_pulling and enemy.get_down_time_left() <= ENDING_TIME
	_player.skills.show_second_press_time(_skill, enemy.get_down_time_left() / _hook_time, is_ending)
	_stretch_rope(ROPE_ENDING_COLOR if is_ending else ROPE_COLOR)


func _is_still_hooked() -> bool:
	if not _is_target_alive():
		return false
	var health := _target as HealthComponent
	if _is_pulling:
		return GroundSlide.is_sliding(health)
	return (health.get_parent() as BaseEnemy).get_down_time_left() > 0.0


## La corde va de la main du joueur au bouclier.
func _stretch_rope(color: Color) -> void:
	var hand: Vector3 = get_flight_point(_player, _player)
	var length: float = hand.distance_to(global_position)
	_rope.visible = length > CATCH_DISTANCE
	if not _rope.visible:
		return
	_rope.look_at_from_position(hand.lerp(global_position, 0.5), global_position)
	_rope.scale = Vector3(1.0, 1.0, length)
	(_rope.material_override as StandardMaterial3D).albedo_color = color


func _pull() -> void:
	if not _is_still_hooked():
		return
	_is_pulling = true
	GroundSlide.pull(_player, _skill, _target as HealthComponent)
	if not _player.is_busy() and not _player.is_spinning():
		var direction: Vector3 = global_position - _player.global_position
		direction.y = 0.0
		if direction.length_squared() > 0.001:
			_player.face_now(direction.normalized())
		_player.play_strike(_player.skills.bash_attack)
	AudioManager.play_sfx("skill_projectile")
	CombatJuice.shake(PULL_SHAKE)


func _start_return() -> void:
	super()
	_player.skills.forget_second_press(_skill)
	if _rope != null:
		_rope.queue_free()
		_rope = null


## L'ennemi visé a disparu pendant le vol : le bouclier revient, sans en chercher un autre.
func _find_next_target() -> HealthComponent:
	return null
