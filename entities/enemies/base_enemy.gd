## Base des ennemis et des boss : détection, poursuite, retour, coups reçus et mort.
##
## Chaque ennemi redéfinit au moins [method _start_attack]. Il peut aussi redéfinir
## [method _update_idle], [method _update_chase], [method _update_attack],
## [method _cancel_attack] et [method _is_busy].
##
## Nœuds attendus dans la scène : HealthComponent, VisualRoot avec un AnimationPlayer,
## NavigationAgent3D, et AggroZone avec un CollisionShape3D sphérique.
class_name BaseEnemy
extends CharacterBody3D

enum State { IDLE, CHASE, ATTACK, RETURNING, DEAD, DOWN, HELD }

@export_group("Identity")
## Identifiant suivi par les quêtes.
@export var enemy_id: String = ""
## Nom montré au joueur.
@export var display_name: String = "Ennemi"

@export_group("Animations")
@export var anim_idle: StringName = &"Idle"
@export var anim_move: StringName = &"Walk"
@export var anim_attack: StringName = &"Attack"
@export var anim_hit: StringName = &"HitReact"
@export var anim_death: StringName = &"Death"
@export var anim_blend_time: float = 0.15
@export var anim_attack_speed: float = 1.0

@export_group("AI & Combat")
@export_range(1, 20000, 5) var max_hp: int = 45
## Distance à laquelle l'ennemi remarque le joueur.
@export_range(1.0, 30.0, 0.5, "suffix:m") var aggro_range: float = 6.0
@export_range(0.5, 20.0, 0.1, "suffix:m/s") var move_speed: float = 3.5
@export_range(1.0, 30.0, 0.5) var turn_speed: float = 10.0
## Distance à laquelle l'ennemi s'arrête pour attaquer.
@export_range(0.5, 20.0, 0.1, "suffix:m") var attack_range: float = 1.8
## Marge au-delà de [member attack_range] avant de reprendre la poursuite.
@export_range(0.0, 2.0, 0.05, "suffix:m") var attack_range_leeway: float = 0.25
@export_range(1, 500, 1) var attack_damage: int = 15
@export_range(0.1, 10.0, 0.05, "suffix:s") var attack_cooldown: float = 1.2

@export_group("Knockdown")
## Part du temps passé à terre en moins : 0 = tout le temps demandé, 1 = ne tombe jamais.
@export_range(0.0, 1.0, 0.05) var knockdown_resistance: float = 0.0

@export_group("Leash")
## Distance du joueur à partir de laquelle l'ennemi abandonne.
@export_range(2.0, 60.0, 0.1, "suffix:m") var leash_distance: float = 15.0
## Distance maximale depuis le point de départ avant de rentrer.
@export_range(1.0, 100.0, 0.5, "suffix:m") var max_chase_distance: float = 18.0
## Rend tous les PV au retour.
@export var reset_heal_on_return: bool = true

@export_group("Rewards")
@export_range(0, 9999, 1) var gold_reward: int = 15
@export_range(0, 99999, 1) var xp_reward: int = 25
@export var loot_scene: PackedScene = preload("res://world/loot_drop.tscn")
@export_range(0, 999, 1) var drop_amount: int = 1
@export_range(0.0, 1.0, 0.05) var loot_drop_chance: float = 0.6

@export_group("Hit Feedback")
@export_range(0.01, 0.5, 0.01, "suffix:s") var flash_duration: float = 0.12
## Hauteur des dégâts affichés.
@export_range(0.0, 10.0, 0.1, "suffix:m") var damage_number_height: float = 2.2
## 0 = recul complet, 1 = aucun recul.
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.0
@export_range(1.0, 100.0, 0.5) var knockback_decay: float = 20.0
@export_range(1.0, 50.0, 0.5, "suffix:m/s") var max_knockback_speed: float = 12.0

const RETURN_ARRIVAL_DISTANCE: float = 1.5
const MOVING_SPEED: float = 0.2
const BIG_DAMAGE: int = 30
## Durée de la chute, puis du relèvement.
const FALL_DURATION: float = 0.4
## Répit laissé au joueur quand l'ennemi vient de se relever.
const RISE_ATTACK_DELAY: float = 0.5
## Un ennemi tenu penche vers le joueur, et tremble quand il va se libérer.
const HELD_LEAN: float = 0.2
const HELD_TREMBLE: float = 0.06
## Temps avant de disparaître pour un ennemi tué à terre.
const GROUND_DEATH_DURATION: float = 0.6
const FLOATING_DAMAGE_SCENE: PackedScene = preload("res://combat/floating_damage.tscn")

@onready var health_component: HealthComponent = $HealthComponent
@onready var visual_root: Node3D = $VisualRoot
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var aggro_zone: Area3D = $AggroZone
@onready var anim_player: AnimationPlayer = visual_root.find_child("AnimationPlayer", true, false)

var _state: State = State.IDLE
var _spawn_position: Vector3 = Vector3.ZERO
var _target: PlayerController = null
var _target_health: HealthComponent = null
var _knockback_velocity: Vector3 = Vector3.ZERO

var _attack_cooldown_left: float = 0.0
## Vrai pendant la charge d'une attaque : l'ennemi ne bouge plus.
var _is_winding_up: bool = false
var _telegraph: AttackTelegraph = null
var _attack_vfx: Node3D = null
var _attack_tween: Tween = null

## Temps restant à terre, puis à se relever.
var _down_time_left: float = 0.0
var _is_rising: bool = false
## Calque physique à rendre quand le joueur le lâche.
var _free_collision_layer: int = 0

## Attaque ou coup reçu en cours d'animation, vide sinon.
var _action_anim: StringName = &""
var _next_hit_is_heavy: bool = false
var _next_number_scale: float = 1.0
var _meshes: Array[MeshInstance3D] = []
var _original_materials: Array[Material] = []
var _flash_material: StandardMaterial3D = null
var _flash_tween: Tween = null


func _ready() -> void:
	add_to_group(&"enemy")
	_spawn_position = global_position
	_prepare_visuals()

	health_component.max_health = max_hp
	health_component.current_health = max_hp
	health_component.health_changed.emit(max_hp, max_hp)
	health_component.damage_taken.connect(_on_damage_taken)
	health_component.died.connect(_on_died)

	# Chaque ennemi a sa propre forme : sinon, régler l'un changerait tous les autres.
	var aggro_shape: CollisionShape3D = aggro_zone.get_node("CollisionShape3D")
	var sphere: SphereShape3D = aggro_shape.shape.duplicate()
	sphere.radius = aggro_range
	aggro_shape.shape = sphere
	aggro_zone.body_entered.connect(_on_aggro_zone_body_entered)
	nav_agent.target_desired_distance = minf(nav_agent.target_desired_distance, attack_range * 0.8)

	# Le joueur peut déjà être dans la zone.
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_look_for_player()


func _exit_tree() -> void:
	_cancel_attack()


func _physics_process(delta: float) -> void:
	_attack_cooldown_left = maxf(0.0, _attack_cooldown_left - delta)
	if is_held():
		if _action_anim.is_empty():
			play_anim(anim_idle)
		return

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity += get_gravity() * delta

	var move_velocity: Vector3 = Vector3.ZERO
	match _state:
		State.IDLE:
			_update_idle()
		State.CHASE:
			move_velocity = _update_chase(delta)
		State.ATTACK:
			_update_attack(delta)
		State.RETURNING:
			move_velocity = _update_returning(delta)
		State.DOWN:
			_update_down(delta)

	velocity.x = move_velocity.x + _knockback_velocity.x
	velocity.z = move_velocity.z + _knockback_velocity.z
	move_and_slide()
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_decay * delta)

	if _action_anim.is_empty() and not is_down() and not _is_busy():
		var is_moving: bool = Vector2(velocity.x, velocity.z).length() > MOVING_SPEED
		play_anim(anim_move if is_moving else anim_idle)


# ── À redéfinir ──────────────────────────────────────────

## Commence une attaque. Appelée à portée, quand la recharge est finie.
func _start_attack() -> void:
	pass


## Arrête l'attaque en cours et retire ses effets.
func _cancel_attack() -> void:
	_is_winding_up = false
	if is_instance_valid(_telegraph):
		_telegraph.cancel()
	_telegraph = null
	if _attack_tween != null:
		_attack_tween.kill()
	_attack_tween = null
	if is_instance_valid(_attack_vfx):
		_attack_vfx.queue_free()
	_attack_vfx = null


## Vrai pendant l'élan d'une attaque annoncée au sol.
func is_preparing_attack() -> bool:
	return _is_winding_up


## Vrai s'il a remarqué le joueur et le combat encore.
func is_in_combat() -> bool:
	return is_instance_valid(_target)


## Vrai si un coup reçu ou un déplacement ne doit pas changer l'animation en cours.
func _is_busy() -> bool:
	return false


func _update_idle() -> void:
	pass


## Poursuit la cible jusqu'à [member attack_range]. Renvoie la vitesse de déplacement.
func _update_chase(delta: float) -> Vector3:
	if not _keep_target():
		return Vector3.ZERO
	var distance: float = _flat_distance_to(_target.global_position)
	if distance > leash_distance:
		_give_up_target()
		return Vector3.ZERO
	if distance <= attack_range:
		_state = State.ATTACK
		return Vector3.ZERO
	return _walk_towards(_target.global_position, Vector3.ZERO, delta)


func _update_attack(delta: float) -> void:
	if _is_winding_up and not _is_too_far_from_spawn():
		return
	if not _keep_target():
		return
	if _flat_distance_to(_target.global_position) > attack_range + attack_range_leeway:
		_state = State.CHASE
		return
	_face_direction(_direction_to_target(), delta)
	if _attack_cooldown_left <= 0.0:
		_start_attack()


# ── Cible ────────────────────────────────────────────────

func _on_aggro_zone_body_entered(body: Node3D) -> void:
	if _state == State.IDLE and body is PlayerController:
		_lock_target(body as PlayerController)


## Remarque un joueur déjà dans la zone.
func _look_for_player() -> void:
	for body: Node3D in aggro_zone.get_overlapping_bodies():
		_on_aggro_zone_body_entered(body)


func _lock_target(player: PlayerController) -> void:
	_target = player
	_target_health = HealthComponent.find_on(player)
	_state = State.CHASE


func _clear_target() -> void:
	_target = null
	_target_health = null
	_state = State.IDLE


func _has_living_target() -> bool:
	return is_instance_valid(_target) and _target_health.current_health > 0


## Renvoie [code]false[/code] si l'ennemi vient d'abandonner : cible morte, ou point de départ trop loin.
func _keep_target() -> bool:
	if _is_too_far_from_spawn():
		_start_return_to_spawn()
		return false
	if not _has_living_target():
		_give_up_target()
		return false
	return true


## Rentre au point de départ, ou se calme sur place s'il y est déjà.
func _give_up_target() -> void:
	if _flat_distance_to(_spawn_position) > RETURN_ARRIVAL_DISTANCE:
		_start_return_to_spawn()
	else:
		_clear_target()


## Blesse la cible si elle est à moins de [param radius] de [param center].
func _damage_target_around(center: Vector3, radius: float) -> void:
	if _has_living_target() and _flat_length(_target.global_position - center) <= radius:
		_target_health.take_damage(attack_damage, self)


# ── Retour au point de départ ────────────────────────────

func _is_too_far_from_spawn() -> bool:
	return _flat_distance_to(_spawn_position) > max_chase_distance


func _start_return_to_spawn() -> void:
	_cancel_attack()
	_target = null
	_target_health = null
	_action_anim = &""
	_state = State.RETURNING


func _update_returning(delta: float) -> Vector3:
	if _flat_distance_to(_spawn_position) <= RETURN_ARRIVAL_DISTANCE:
		_finish_return_to_spawn()
		return Vector3.ZERO
	var straight: Vector3 = _spawn_position - global_position
	straight.y = 0.0
	return _walk_towards(_spawn_position, straight.normalized(), delta)


func _finish_return_to_spawn() -> void:
	_clear_target()
	if reset_heal_on_return and health_component.current_health < health_component.max_health:
		health_component.current_health = health_component.max_health
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)


# ── Déplacement ──────────────────────────────────────────

## Se tourne et avance vers [param point]. Sans chemin, suit [param fallback].
func _walk_towards(point: Vector3, fallback: Vector3, delta: float) -> Vector3:
	var direction: Vector3 = _get_path_direction(point, fallback)
	_face_direction(direction, delta)
	return direction * move_speed


func _get_path_direction(point: Vector3, fallback: Vector3) -> Vector3:
	nav_agent.target_position = point
	if nav_agent.is_navigation_finished():
		return fallback
	var direction: Vector3 = nav_agent.get_next_path_position() - global_position
	direction.y = 0.0
	return direction.normalized() if direction.length_squared() >= 0.0001 else fallback


## Direction horizontale de la cible, ou zéro sans cible.
func _direction_to_target() -> Vector3:
	if not is_instance_valid(_target):
		return Vector3.ZERO
	var direction: Vector3 = _target.global_position - global_position
	direction.y = 0.0
	return direction.normalized()


func _face_direction(direction: Vector3, delta: float) -> void:
	if direction != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, _yaw_of(direction), 1.0 - exp(-turn_speed * delta))


## Angle pour regarder dans une direction : l'avant d'un ennemi est -Z.
func _yaw_of(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


func _flat_distance_to(point: Vector3) -> float:
	return _flat_length(point - global_position)


func _flat_length(offset: Vector3) -> float:
	offset.y = 0.0
	return offset.length()


# ── Attaques ─────────────────────────────────────────────

## Charge une attaque au sol : [param fill] grandit dans [param outline] pendant [param windup]
## secondes, puis [param on_impact] est appelée.
func _charge_ground_attack(windup: float, yaw: float, outline: Node3D, fill: Node3D, on_impact: Callable) -> void:
	_cancel_attack()
	_is_winding_up = true
	_attack_cooldown_left = windup + attack_cooldown

	_attack_vfx = Node3D.new()
	get_tree().current_scene.add_child(_attack_vfx)
	_attack_vfx.global_position = global_position + Vector3(0.0, 0.06, 0.0)
	_attack_vfx.rotation.y = yaw
	_attack_vfx.add_child(outline)
	_attack_vfx.add_child(fill)

	_attack_tween = create_tween()
	_attack_tween.tween_property(fill, "scale", Vector3.ONE, windup)
	_attack_tween.tween_callback(on_impact)


## Affiche [param shape] à [param point], puis l'efface en l'agrandissant.
func _show_impact(shape: MeshInstance3D, point: Vector3, start_scale: Vector3, end_scale: Vector3, duration: float) -> void:
	get_tree().current_scene.add_child(shape)
	shape.global_position = point + Vector3(0.0, 0.08, 0.0)
	shape.scale = start_scale
	AttackVFX.burst(shape, end_scale, duration)


func _shoot(projectile_scene: PackedScene, origin: Vector3, direction: Vector3, damage: float, speed: float) -> void:
	var projectile: EnemyProjectile = projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = origin
	projectile.setup(direction, damage, speed, self)


# ── Coups reçus ──────────────────────────────────────────

## Le prochain coup reçu s'affiche comme un coup lourd. [param number_scale] agrandit le chiffre.
func mark_next_hit_heavy(number_scale: float = 1.0) -> void:
	_next_hit_is_heavy = true
	_next_number_scale = number_scale


## Pousse l'ennemi à l'horizontale, selon sa résistance.
func apply_knockback(direction: Vector3, force: float) -> void:
	var push := Vector3(direction.x, 0.0, direction.z)
	if _state == State.DEAD or force <= 0.0 or push.length_squared() <= 0.0001:
		return
	_knockback_velocity += push.normalized() * (force * (1.0 - knockback_resistance))
	_knockback_velocity = _knockback_velocity.limit_length(max_knockback_speed)


func _on_damage_taken(amount: int, attacker: Node3D) -> void:
	AudioManager.play_sfx("hit")
	_flash()
	_show_damage_number(amount)
	if health_component.current_health > 0 and not is_down() and not _is_busy():
		_play_action_anim(anim_hit)
	if _state == State.IDLE and attacker is PlayerController:
		_lock_target(attacker as PlayerController)


func _show_damage_number(amount: int) -> void:
	var number: FloatingDamage = FLOATING_DAMAGE_SCENE.instantiate()
	get_tree().current_scene.add_child(number)
	number.global_position = global_position + Vector3(0.0, damage_number_height, 0.0)
	number.scale = Vector3.ONE * _next_number_scale
	number.setup(amount, amount >= BIG_DAMAGE, _next_hit_is_heavy)
	_next_hit_is_heavy = false
	_next_number_scale = 1.0


## Blanchit l'ennemi un court instant.
func _flash() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	for mesh: MeshInstance3D in _meshes:
		mesh.material_override = _flash_material
	_flash_tween = create_tween()
	_flash_tween.tween_interval(flash_duration)
	_flash_tween.tween_callback(_restore_materials)


func _restore_materials() -> void:
	for i: int in _meshes.size():
		_meshes[i].material_override = _original_materials[i]


# ── À terre ──────────────────────────────────────────────

## Fait tomber l'ennemi pendant [param duration] secondes, moins sa résistance. Annule son attaque.
## La chute rejoue l'animation de mort, à l'envers pour se relever.
func knock_down(duration: float) -> void:
	var time_down: float = duration * (1.0 - knockdown_resistance)
	if time_down <= 0.0 or _state in [State.DEAD, State.RETURNING, State.DOWN, State.HELD]:
		return
	_cancel_attack()
	_action_anim = &""
	_state = State.DOWN
	_is_rising = false
	_down_time_left = time_down
	play_anim(anim_death, true, _get_fall_speed())


## Vrai de la chute jusqu'à ce que l'ennemi soit de nouveau debout.
func is_down() -> bool:
	return _state == State.DOWN


## Temps avant qu'il commence à se relever. 0 s'il est debout ou se relève déjà.
func get_down_time_left() -> float:
	return _down_time_left if is_down() and not _is_rising else 0.0


## Le garde à terre au moins [param duration] secondes, et le recouche s'il se relevait.
func keep_down(duration: float) -> void:
	if not is_down():
		return
	if _is_rising:
		_is_rising = false
		_down_time_left = 0.0
		play_anim(anim_death, true, _get_fall_speed())
	_down_time_left = maxf(_down_time_left, duration)


## Le fait glisser à cette vitesse jusqu'à la prochaine image, sans tenir compte de sa résistance.
func slide(slide_velocity: Vector3) -> void:
	_knockback_velocity = slide_velocity


func _update_down(delta: float) -> void:
	_down_time_left -= delta
	if _down_time_left > 0.0:
		return
	if not _is_rising:
		_is_rising = true
		_down_time_left = FALL_DURATION
		if anim_player.has_animation(anim_death):
			anim_player.play(anim_death, -1.0, -_get_fall_speed(), true)
		return
	_resume()


## Debout, il reprend le combat après un court répit.
func _resume() -> void:
	_attack_cooldown_left = maxf(_attack_cooldown_left, RISE_ATTACK_DELAY)
	if is_in_combat():
		_state = State.CHASE
	else:
		# Le joueur a pu entrer dans la zone pendant la chute.
		_state = State.IDLE
		_look_for_player()


func _get_fall_speed() -> float:
	return anim_player.get_animation(anim_death).length / FALL_DURATION if anim_player.has_animation(anim_death) else 1.0


## Tué à terre : il finit sa chute ou y reste, sans se redresser pour mourir.
func _die_on_the_ground() -> void:
	if _is_rising and anim_player.is_playing():
		anim_player.play(anim_death, -1.0, _get_fall_speed())
	var tween: Tween = create_tween()
	tween.tween_interval(GROUND_DEATH_DURATION)
	tween.tween_callback(queue_free)


# ── Tenu par le joueur ───────────────────────────────────

## Relève l'ennemi à terre pour le tenir jusqu'à [method release] : il ne fait plus rien et ne bouge plus seul.
func seize() -> void:
	if not is_down():
		return
	_state = State.HELD
	_is_rising = false
	_down_time_left = 0.0
	_knockback_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	# Un clic au sol derrière lui ne doit pas le viser, ni son corps gêner le joueur.
	_free_collision_layer = collision_layer
	collision_layer = 0
	visual_root.rotation.x = HELD_LEAN
	play_anim(anim_idle)


func is_held() -> bool:
	return _state == State.HELD


## Le place à [param point], dos au joueur. [param is_struggling] : il tremble, prêt à se libérer.
func hold_at(point: Vector3, direction: Vector3, is_struggling: bool) -> void:
	if not is_held():
		return
	global_position = Vector3(point.x, global_position.y, point.z)
	rotation.y = _yaw_of(direction)
	visual_root.position.x = randf_range(-HELD_TREMBLE, HELD_TREMBLE) if is_struggling else 0.0


## Montre qu'il prend un coup à la place du joueur, sans le blesser.
func show_blow() -> void:
	AudioManager.play_sfx("hit")
	_flash()
	_play_action_anim(anim_hit)


func release() -> void:
	if not is_held():
		return
	collision_layer = _free_collision_layer
	_straighten()
	_resume()


func _straighten() -> void:
	visual_root.rotation.x = 0.0
	visual_root.position.x = 0.0


# ── Mort ─────────────────────────────────────────────────

func _on_died() -> void:
	var was_down: bool = is_down()
	if is_held():
		_straighten()
	_state = State.DEAD
	_cancel_attack()
	AudioManager.play_sfx("enemy_death")
	QuestManager.notify_enemy_killed(enemy_id)
	_grant_rewards()

	_target = null
	_target_health = null
	_knockback_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	aggro_zone.set_deferred(&"monitoring", false)
	aggro_zone.set_deferred(&"monitorable", false)
	for shape: Node in find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred(&"disabled", true)

	if _flash_tween != null:
		_flash_tween.kill()
	_restore_materials()
	if was_down:
		_die_on_the_ground()
	elif anim_player.has_animation(anim_death):
		play_anim(anim_death, true)
	else:
		queue_free()


func _grant_rewards() -> void:
	InventoryManager.add_gold(gold_reward)
	PlayerState.add_xp(xp_reward)
	if drop_amount <= 0 or randf() > loot_drop_chance:
		return
	var loot: LootDrop = loot_scene.instantiate()
	loot.amount = drop_amount
	loot.position = get_parent_node_3d().to_local(global_position)
	get_parent().add_child.call_deferred(loot)


# ── Animations ───────────────────────────────────────────

func _prepare_visuals() -> void:
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE
	for node: Node in visual_root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		_meshes.append(mesh)
		_original_materials.append(mesh.material_override)
	anim_player.animation_finished.connect(_on_animation_finished)


func play_anim(anim_name: StringName, force_restart: bool = false, speed: float = 1.0) -> void:
	if not anim_player.has_animation(anim_name):
		return
	var is_already_playing: bool = anim_player.current_animation == String(anim_name) and anim_player.is_playing()
	if is_already_playing and not force_restart:
		return
	anim_player.play(anim_name, anim_blend_time, speed)
	if is_already_playing:
		anim_player.seek(0.0, true)


## Joue une attaque ou un coup reçu, prioritaire sur la marche et le repos.
func _play_action_anim(anim_name: StringName, speed: float = 1.0) -> void:
	if anim_player.has_animation(anim_name):
		_action_anim = anim_name
		play_anim(anim_name, true, speed)


func _on_animation_finished(anim_name: StringName) -> void:
	if _state == State.DEAD:
		if anim_name == anim_death:
			queue_free()
	elif anim_name == _action_anim:
		_action_anim = &""
