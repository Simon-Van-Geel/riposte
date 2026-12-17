## Boss Guardian AI controller with FSM (IDLE, CHASE, ATTACK, RETURNING, DEAD),
## alternating telegraphed attack patterns (Slam & Line Strike),
## Hit Flash, reduced Knockback, Loot drop, and HUD boss signals.
class_name BossGuardian
extends CharacterBody3D

signal boss_hp_changed(current: int, max_val: int, boss_name: String)
signal boss_defeated()

enum State { IDLE, CHASE, ATTACK, RETURNING, DEAD }

# ── Inspector configuration ──────────────────────────────
@export_group("Identity")
## Nom affiché dans la barre de vie du boss.
@export var boss_name: String = "Gardien de l'Étage 1"
## Identifiant utilisé par le QuestManager pour suivre les éliminations.
@export var enemy_id: String = "boss_guardian"

@export_group("Progression")
## Index d'étage débloqué à la mort du boss (0 = aucun déblocage).
@export var unlocks_floor_index: int = 0

@export_group("References")
@export var health_component: HealthComponent
@export var visual_root: Node3D
@export var nav_agent: NavigationAgent3D
@export var aggro_zone: Area3D

@export_group("Animations")
@export var anim_idle: StringName = &"Idle"
@export var anim_move: StringName = &"Run"
@export var anim_attack: StringName = &"Punch"
@export var anim_special_attack: StringName = &"Weapon"
@export var anim_hit: StringName = &"HitReact"
@export var anim_death: StringName = &"Death"
@export var anim_blend_time: float = 0.15
@export var anim_attack_speed: float = 1.0
@export var attack_hit_delay: float = 0.35

@export_group("AI & Combat")
## PV maximum appliqués au HealthComponent du boss au démarrage.
@export_range(1, 20000, 10) var max_hp: int = 360
## Rayon de détection de l'AggroZone (m).
@export_range(1.0, 30.0, 0.5, "suffix:m") var aggro_range: float = 10.0
## Vitesse de déplacement en poursuite (m/s).
@export_range(0.5, 20.0, 0.25, "suffix:m/s") var move_speed: float = 3.2
## Vitesse de rotation vers la cible.
@export_range(1.0, 30.0, 0.5) var turn_speed: float = 8.0
## Distance horizontale à laquelle le boss s'arrête pour lancer un pattern.
@export_range(0.5, 10.0, 0.1, "suffix:m") var attack_range: float = 3.6
## Dégâts infligés par les attaques du boss.
@export_range(1, 500, 1) var attack_damage: int = 38
## Délai entre deux attaques (secondes).
@export_range(0.1, 10.0, 0.05, "suffix:s") var attack_cooldown: float = 2.0
## Distance maximale avant d'abandonner la poursuite.
@export_range(2.0, 60.0, 0.5, "suffix:m") var leash_distance: float = 22.0

@export_group("Leash")
## Distance maximale autorisée depuis la position de spawn (plan XZ) avant retour forcé.
@export_range(2.0, 100.0, 0.5, "suffix:m") var max_chase_distance: float = 22.0
## Restaure les PV à 100% une fois revenu au point de spawn.
@export var reset_heal_on_return: bool = true

@export_group("Telegraph")
@export var show_telegraph: bool = true
@export var telegraph_radius: float = 2.4
@export var telegraph_forward_offset: float = 0.7
@export var telegraph_color: Color = Color(1.0, 0.22, 0.15, 0.55)
@export var special_telegraph_color: Color = Color(1.0, 0.12, 0.08, 0.75)

@export_group("Telegraphed Patterns")
## Durée d'immobilisation et de chargement de la frappe de zone (Slam).
@export_range(0.2, 3.0, 0.05, "suffix:s") var slam_windup: float = 0.9
## Rayon de la frappe de zone au sol (m).
@export_range(0.5, 10.0, 0.1, "suffix:m") var slam_radius: float = 3.8
## Durée d'immobilisation et de chargement de la frappe linéaire (Line Strike).
@export_range(0.2, 3.0, 0.05, "suffix:s") var line_windup: float = 0.85
## Largeur de la zone rectangulaire au sol (m).
@export_range(0.5, 10.0, 0.1, "suffix:m") var line_width: float = 2.2
## Longueur de la zone rectangulaire au sol (m).
@export_range(1.0, 20.0, 0.1, "suffix:m") var line_length: float = 7.0

@export_group("Loot")
## Scène instanciée au sol lors de la mort du boss.
@export var loot_scene: PackedScene = preload("res://loot_drop.tscn")
## Quantité de minerai lâchée à la mort.
@export_range(1, 999, 1) var drop_amount: int = 8
## Probabilité de lâcher le loot au sol (0.0 à 1.0).
@export_range(0.0, 1.0, 0.05) var loot_drop_chance: float = 1.0
## Or octroyé à la mort du boss.
@export_range(0, 9999, 1) var gold_reward: int = 90
## XP octroyée à la mort du boss.
@export_range(0, 99999, 1) var xp_reward: int = 250

@export_group("Juice / Game Feel")
## Durée en secondes du flash blanc à l'impact.
@export_range(0.01, 0.5, 0.01, "suffix:s") var flash_duration: float = 0.12

@export_group("Knockback")
## Résistance au recul (0.0 = recul complet, 1.0 = immunisé).
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.85
## Vitesse d'amortissement du recul horizontal (m/s²).
@export_range(1.0, 100.0, 0.5) var knockback_decay: float = 20.0
## Vitesse horizontale maximale de recul (m/s).
@export_range(1.0, 50.0, 0.5, "suffix:m/s") var max_knockback_speed: float = 12.0

# ── Constantes ───────────────────────────────────────────
const ATTACK_RANGE_LEEWAY: float = 0.35
const RETURN_ARRIVAL_DISTANCE: float = 1.5
const FLOATING_DAMAGE_SCENE: PackedScene = preload("res://floating_damage.tscn")
const FLOATING_DAMAGE_HEIGHT: float = 3.5

# ── Variables internes ───────────────────────────────────
var _state: State = State.IDLE
var _nav_ready: bool = false
var _spawn_position: Vector3 = Vector3.ZERO

var _target: Node3D
var _target_health: HealthComponent
var _attack_cooldown_left: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _next_attack_is_line: bool = false

var anim_player: AnimationPlayer = null
var _is_playing_action_anim: bool = false
var _flash_material: StandardMaterial3D
var _flash_tween: Tween
var _mesh_targets: Array[MeshInstance3D] = []
var _original_materials: Array[Material] = []

var _is_winding_up_attack: bool = false
var _slam_origin: Vector3 = Vector3.ZERO
var _line_origin: Vector3 = Vector3.ZERO
var _line_dir: Vector3 = Vector3.FORWARD
var _attack_vfx_root: Node3D = null
var _attack_tween: Tween = null
var _active_telegraph: AttackTelegraph = null
var _next_hit_is_heavy: bool = false


func _ready() -> void:
	add_to_group(&"enemy")
	add_to_group(&"boss")
	_spawn_position = global_position

	if health_component == null:
		health_component = find_child("HealthComponent", true, false) as HealthComponent
	if visual_root == null:
		visual_root = get_node_or_null("VisualRoot") as Node3D
	if nav_agent == null:
		nav_agent = find_child("NavigationAgent3D", true, false) as NavigationAgent3D
	if aggro_zone == null:
		aggro_zone = find_child("AggroZone", true, false) as Area3D

	# ── Préparation du Hit Flash sur tous les meshes du boss ─
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE
	_cache_visual_nodes()

	# ── Connexion au HealthComponent ──────────────────────────
	if health_component != null:
		health_component.max_health = max_hp
		health_component.current_health = max_hp
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
		health_component.damage_taken.connect(_on_damage_taken)
		if not health_component.died.is_connected(_on_health_component_died):
			health_component.died.connect(_on_health_component_died)

	# ── Connexion à l'AggroZone ───────────────────────────────
	if aggro_zone != null:
		var aggro_shape := aggro_zone.find_child("CollisionShape3D", true, false) as CollisionShape3D
		if aggro_shape != null and aggro_shape.shape is SphereShape3D:
			var sphere: SphereShape3D = (aggro_shape.shape as SphereShape3D).duplicate() as SphereShape3D
			sphere.radius = aggro_range
			aggro_shape.shape = sphere
		aggro_zone.body_entered.connect(_on_aggro_zone_body_entered)
	else:
		push_warning("[BossGuardian] Aucun nœud AggroZone (Area3D) trouvé sur %s" % name)

	if nav_agent != null:
		nav_agent.target_desired_distance = minf(nav_agent.target_desired_distance, attack_range * 0.8)
	else:
		push_warning("[BossGuardian] Aucun nœud NavigationAgent3D trouvé sur %s" % name)

	await get_tree().physics_frame
	_nav_ready = true

	if _state == State.IDLE and aggro_zone != null:
		for body: Node3D in aggro_zone.get_overlapping_bodies():
			if _is_player_body(body):
				_lock_target(body)
				break


func _exit_tree() -> void:
	_cleanup_attack_vfx()


func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return

	_attack_cooldown_left = maxf(0.0, _attack_cooldown_left - delta)

	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0

	var move_velocity: Vector3 = Vector3.ZERO

	match _state:
		State.IDLE:
			pass
		State.CHASE:
			move_velocity = _update_chase(delta)
		State.ATTACK:
			_update_attack(delta)
		State.RETURNING:
			move_velocity = _update_returning(delta)

	velocity.x = move_velocity.x + _knockback_velocity.x
	velocity.z = move_velocity.z + _knockback_velocity.z

	move_and_slide()

	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_decay * delta)

	if not _is_playing_action_anim and not _is_winding_up_attack:
		var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
		if horizontal_speed > 0.2:
			play_anim(anim_move)
		else:
			play_anim(anim_idle)


# ── Détection ────────────────────────────────────────────

func _on_aggro_zone_body_entered(body: Node3D) -> void:
	if _state == State.DEAD or _state == State.RETURNING:
		return
	if not _is_player_body(body):
		return
	if _target == body and (_state == State.CHASE or _state == State.ATTACK):
		return

	_lock_target(body)


func _is_player_body(body: Node3D) -> bool:
	return body != null and (body.is_in_group(&"player") or body is PlayerController)


func _lock_target(player_body: Node3D) -> void:
	var was_idle: bool = (_state == State.IDLE)
	_target = player_body
	_target_health = _find_health_component(player_body)
	_state = State.CHASE
	_start_boss_music()
	if was_idle and health_component != null:
		boss_hp_changed.emit(health_component.current_health, health_component.max_health, boss_name)


func _clear_target() -> void:
	var was_active: bool = (_state != State.IDLE)
	_target = null
	_target_health = null
	_state = State.IDLE
	if was_active:
		_restore_floor_music()


func _is_target_valid() -> bool:
	if not is_instance_valid(_target):
		return false
	if _target_health != null and _target_health.current_health <= 0:
		return false
	return true


# ── États de la machine à états ──────────────────────────

func _update_chase(delta: float) -> Vector3:
	if not _is_target_valid():
		if _flat_distance_to(_spawn_position) > RETURN_ARRIVAL_DISTANCE:
			_start_return_to_spawn()
		else:
			_clear_target()
		return Vector3.ZERO

	if _flat_distance_to(_spawn_position) > max_chase_distance:
		_start_return_to_spawn()
		return Vector3.ZERO

	var dist: float = _flat_distance_to(_target.global_position)

	if dist > leash_distance:
		if _flat_distance_to(_spawn_position) > RETURN_ARRIVAL_DISTANCE:
			_start_return_to_spawn()
		else:
			_clear_target()
		return Vector3.ZERO

	if dist <= attack_range:
		_state = State.ATTACK
		return Vector3.ZERO

	if not _nav_ready or nav_agent == null:
		return Vector3.ZERO

	nav_agent.target_position = _target.global_position
	if nav_agent.is_navigation_finished():
		return Vector3.ZERO

	var next_point: Vector3 = nav_agent.get_next_path_position()
	var direction: Vector3 = next_point - global_position
	direction.y = 0.0

	if direction.length_squared() < 0.0001:
		return Vector3.ZERO

	direction = direction.normalized()
	_face_direction(direction, delta)
	return direction * move_speed


func _update_attack(delta: float) -> void:
	if _flat_distance_to(_spawn_position) > max_chase_distance:
		_start_return_to_spawn()
		return

	if _is_winding_up_attack:
		return

	if not _is_target_valid():
		if _flat_distance_to(_spawn_position) > RETURN_ARRIVAL_DISTANCE:
			_start_return_to_spawn()
		else:
			_clear_target()
		return

	var to_target: Vector3 = _target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()

	if dist > attack_range + ATTACK_RANGE_LEEWAY:
		_state = State.CHASE
		return

	if dist > 0.001:
		_face_direction(to_target / dist, delta)

	if _attack_cooldown_left <= 0.0:
		_trigger_next_pattern()


func _start_return_to_spawn() -> void:
	_target = null
	_target_health = null
	_state = State.RETURNING
	_is_winding_up_attack = false
	_is_playing_action_anim = false
	_cleanup_attack_vfx()


func _update_returning(delta: float) -> Vector3:
	if _flat_distance_to(_spawn_position) <= RETURN_ARRIVAL_DISTANCE:
		_finish_return_to_spawn()
		return Vector3.ZERO

	var direction: Vector3 = Vector3.ZERO
	if _nav_ready and nav_agent != null:
		nav_agent.target_position = _spawn_position
		if not nav_agent.is_navigation_finished():
			var next_point: Vector3 = nav_agent.get_next_path_position()
			direction = next_point - global_position
			direction.y = 0.0

	if direction.length_squared() < 0.0001:
		direction = _spawn_position - global_position
		direction.y = 0.0

	if direction.length_squared() < 0.0001:
		_finish_return_to_spawn()
		return Vector3.ZERO

	direction = direction.normalized()
	_face_direction(direction, delta)
	return direction * move_speed


func _finish_return_to_spawn() -> void:
	_target = null
	_target_health = null
	_state = State.IDLE
	_restore_floor_music()
	if reset_heal_on_return and health_component != null \
			and health_component.current_health > 0 \
			and health_component.current_health < health_component.max_health:
		health_component.current_health = health_component.max_health
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
		boss_hp_changed.emit(health_component.current_health, health_component.max_health, boss_name)


func _trigger_next_pattern() -> void:
	if not _next_attack_is_line:
		_next_attack_is_line = true
		_start_telegraphed_slam()
	else:
		_next_attack_is_line = false
		_start_telegraphed_line_strike()


# ── Pattern 1 : Frappe de zone (Slam) ────────────────────

func _start_telegraphed_slam() -> void:
	_is_winding_up_attack = true
	_attack_cooldown_left = slam_windup + attack_cooldown
	_slam_origin = global_position

	if not _play_action_anim(anim_special_attack, anim_attack_speed):
		_play_action_anim(anim_attack, anim_attack_speed)

	_cleanup_attack_vfx()

	var vfx_root := Node3D.new()
	_get_vfx_parent().add_child(vfx_root)
	vfx_root.global_position = Vector3(_slam_origin.x, _slam_origin.y + 0.06, _slam_origin.z)
	_attack_vfx_root = vfx_root

	var outer_disc := _create_slam_disc(slam_radius, 0.03, Color(0.95, 0.1, 0.1, 0.28))
	var fill_disc := _create_slam_disc(slam_radius, 0.04, Color(1.0, 0.16, 0.1, 0.58))
	fill_disc.scale = Vector3(0.05, 1.0, 0.05)
	vfx_root.add_child(outer_disc)
	vfx_root.add_child(fill_disc)

	_attack_tween = create_tween()
	_attack_tween.tween_property(fill_disc, "scale", Vector3.ONE, slam_windup) \
		.set_trans(Tween.TRANS_LINEAR)
	_attack_tween.tween_callback(_finish_telegraphed_slam)


func _finish_telegraphed_slam() -> void:
	_is_winding_up_attack = false
	_cleanup_attack_vfx()

	if _state == State.DEAD or _state == State.RETURNING:
		return

	AudioManager.play_sfx("boss_slam")
	_spawn_slam_shockwave(_slam_origin)

	var player_node := get_tree().get_first_node_in_group(&"player") as Node3D
	if player_node == null or not is_instance_valid(player_node):
		return

	var delta_pos: Vector3 = player_node.global_position - _slam_origin
	delta_pos.y = 0.0
	if delta_pos.length() <= slam_radius:
		_apply_damage_to_player(player_node)


func _create_slam_disc(disc_radius: float, height: float, color: Color) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = disc_radius
	cyl.bottom_radius = disc_radius
	cyl.height = height
	cyl.radial_segments = 36

	disc.mesh = cyl
	disc.material_override = _create_unshaded_alpha_material(color)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return disc


func _spawn_slam_shockwave(origin: Vector3) -> void:
	var shockwave := _create_slam_disc(slam_radius, 0.1, Color(1.0, 0.32, 0.14, 0.78))
	_get_vfx_parent().add_child(shockwave)
	shockwave.global_position = Vector3(origin.x, origin.y + 0.08, origin.z)
	shockwave.scale = Vector3(0.55, 1.0, 0.55)

	var mat := shockwave.material_override as StandardMaterial3D
	var tween: Tween = shockwave.create_tween()
	tween.set_parallel(true)
	tween.tween_property(shockwave, "scale", Vector3(1.15, 1.0, 1.15), 0.24) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tween.chain().tween_callback(shockwave.queue_free)


# ── Pattern 2 : Onde linéaire télégraphiée (Line Strike) ─

func _start_telegraphed_line_strike() -> void:
	_is_winding_up_attack = true
	_attack_cooldown_left = line_windup + attack_cooldown
	_line_origin = global_position

	# Direction verrouillée vers le joueur au début du télégraphe
	var dir: Vector3 = -global_transform.basis.z
	dir.y = 0.0
	if is_instance_valid(_target):
		var to_player: Vector3 = _target.global_position - _line_origin
		to_player.y = 0.0
		if to_player.length_squared() > 0.0001:
			dir = to_player
	if dir.length_squared() > 0.0001:
		_line_dir = dir.normalized()
	else:
		_line_dir = Vector3.FORWARD

	rotation.y = atan2(-_line_dir.x, -_line_dir.z)

	_play_action_anim(anim_attack, anim_attack_speed)

	_cleanup_attack_vfx()

	var vfx_root := Node3D.new()
	_get_vfx_parent().add_child(vfx_root)
	vfx_root.global_position = Vector3(_line_origin.x, _line_origin.y + 0.06, _line_origin.z)
	vfx_root.rotation.y = atan2(-_line_dir.x, -_line_dir.z)
	_attack_vfx_root = vfx_root

	var outer_box := _create_line_box(line_width, 0.03, line_length, Color(0.95, 0.1, 0.1, 0.28))
	outer_box.position = Vector3(0.0, 0.0, -line_length * 0.5)
	vfx_root.add_child(outer_box)

	var fill_pivot := Node3D.new()
	fill_pivot.scale = Vector3(1.0, 1.0, 0.05)
	vfx_root.add_child(fill_pivot)

	var fill_box := _create_line_box(line_width, 0.04, line_length, Color(1.0, 0.16, 0.1, 0.6))
	fill_box.position = Vector3(0.0, 0.01, -line_length * 0.5)
	fill_pivot.add_child(fill_box)

	_attack_tween = create_tween()
	_attack_tween.tween_property(fill_pivot, "scale", Vector3.ONE, line_windup) \
		.set_trans(Tween.TRANS_LINEAR)
	_attack_tween.tween_callback(_finish_telegraphed_line_strike)


func _finish_telegraphed_line_strike() -> void:
	_is_winding_up_attack = false
	_cleanup_attack_vfx()

	if _state == State.DEAD or _state == State.RETURNING:
		return

	AudioManager.play_sfx("boss_slam")
	_spawn_line_impact(_line_origin, _line_dir)

	var player_node := get_tree().get_first_node_in_group(&"player") as Node3D
	if player_node == null or not is_instance_valid(player_node):
		return

	var delta_pos: Vector3 = player_node.global_position - _line_origin
	delta_pos.y = 0.0

	var forward_dist: float = delta_pos.dot(_line_dir)
	var right_vec := Vector3(-_line_dir.z, 0.0, _line_dir.x)
	var lateral_dist: float = absf(delta_pos.dot(right_vec))

	if forward_dist >= 0.0 and forward_dist <= line_length and lateral_dist <= line_width * 0.5:
		_apply_damage_to_player(player_node)


func _create_line_box(width: float, height: float, length: float, color: Color) -> MeshInstance3D:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, height, length)

	box.mesh = mesh
	box.material_override = _create_unshaded_alpha_material(color)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return box


func _spawn_line_impact(origin: Vector3, dir: Vector3) -> void:
	var impact := _create_line_box(line_width, 0.1, line_length, Color(1.0, 0.35, 0.15, 0.8))
	_get_vfx_parent().add_child(impact)
	impact.global_position = Vector3(origin.x, origin.y + 0.08, origin.z) + dir * (line_length * 0.5)
	impact.rotation.y = atan2(-dir.x, -dir.z)

	var mat := impact.material_override as StandardMaterial3D
	var tween: Tween = impact.create_tween()
	tween.set_parallel(true)
	tween.tween_property(impact, "scale", Vector3(1.12, 1.5, 1.03), 0.22) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.chain().tween_callback(impact.queue_free)


func _create_unshaded_alpha_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat


func _get_vfx_parent() -> Node:
	var parent_node: Node = get_tree().current_scene
	if parent_node == null:
		parent_node = get_parent()
	if parent_node == null:
		parent_node = self
	return parent_node


func _cancel_active_telegraph() -> void:
	if is_instance_valid(_active_telegraph):
		_active_telegraph.cancel()
	_active_telegraph = null


func _cleanup_attack_vfx() -> void:
	_cancel_active_telegraph()
	if _attack_tween != null and _attack_tween.is_valid():
		_attack_tween.kill()
	_attack_tween = null
	if is_instance_valid(_attack_vfx_root):
		_attack_vfx_root.queue_free()
	_attack_vfx_root = null


func _apply_damage_to_player(player_node: Node3D) -> void:
	var player_health := _find_health_component(player_node)
	if player_health != null and player_health.current_health > 0:
		player_health.take_damage(attack_damage, self)


# ── Gestion des dégâts et du Juice ────────────────────────

func mark_next_hit_heavy() -> void:
	_next_hit_is_heavy = true


func _on_damage_taken(amount: int, attacker: Node3D) -> void:
	var is_heavy: bool = _next_hit_is_heavy
	_next_hit_is_heavy = false
	if _state == State.DEAD:
		return

	AudioManager.play_sfx("hit")
	_trigger_hit_flash()
	_spawn_floating_damage(amount, is_heavy)

	var is_playing_attack_anim: bool = _is_playing_action_anim and anim_player != null and is_instance_valid(anim_player) \
		and (anim_player.current_animation == String(anim_attack) or anim_player.current_animation == String(anim_special_attack))
	if (health_component == null or health_component.current_health > 0) \
			and not _is_winding_up_attack and not is_playing_attack_anim:
		_play_action_anim(anim_hit, 1.0)

	var locked_now: bool = false
	if _state == State.IDLE and _is_player_body(attacker):
		_lock_target(attacker)
		locked_now = true

	if not locked_now and health_component != null:
		boss_hp_changed.emit(health_component.current_health, health_component.max_health, boss_name)


func _spawn_floating_damage(amount: int, is_heavy: bool = false) -> void:
	var dmg_node: Node = FLOATING_DAMAGE_SCENE.instantiate()
	var dmg := dmg_node as FloatingDamage
	if dmg == null:
		dmg_node.queue_free()
		return

	_get_vfx_parent().add_child(dmg)
	dmg.global_position = global_position + Vector3(0.0, FLOATING_DAMAGE_HEIGHT, 0.0)
	dmg.setup(amount, amount >= 30, is_heavy)


func _cache_visual_nodes() -> void:
	_mesh_targets.clear()
	_original_materials.clear()
	anim_player = null
	if visual_root == null:
		return

	var found_meshes: Array[Node] = visual_root.find_children("*", "MeshInstance3D", true, false)
	for node: Node in found_meshes:
		var mesh_node := node as MeshInstance3D
		if mesh_node != null:
			_mesh_targets.append(mesh_node)
			_original_materials.append(mesh_node.material_override)

	anim_player = visual_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player != null and not anim_player.animation_finished.is_connected(_on_animation_finished):
		anim_player.animation_finished.connect(_on_animation_finished)


func play_anim(anim_name: StringName, force_restart: bool = false, speed: float = 1.0) -> void:
	if anim_player == null or not is_instance_valid(anim_player):
		return
	if anim_name.is_empty() or not anim_player.has_animation(anim_name):
		return
	if anim_player.current_animation == String(anim_name) and anim_player.is_playing():
		if not force_restart:
			return
		anim_player.play(anim_name, anim_blend_time, speed)
		anim_player.seek(0.0, true)
		return
	anim_player.play(anim_name, anim_blend_time, speed)


func _play_action_anim(anim_name: StringName, speed: float = 1.0) -> bool:
	if anim_player == null or not is_instance_valid(anim_player):
		return false
	if anim_name.is_empty() or not anim_player.has_animation(anim_name):
		return false
	_is_playing_action_anim = true
	play_anim(anim_name, true, speed)
	return true


func _on_animation_finished(anim_name: StringName) -> void:
	if _state == State.DEAD:
		if anim_name == anim_death:
			queue_free()
		return
	if anim_name == anim_attack or anim_name == anim_special_attack or anim_name == anim_hit:
		_is_playing_action_anim = false


func _trigger_hit_flash() -> void:
	if _mesh_targets.is_empty():
		return

	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	for mesh_node: MeshInstance3D in _mesh_targets:
		if is_instance_valid(mesh_node):
			mesh_node.material_override = _flash_material

	_flash_tween = create_tween()
	_flash_tween.tween_interval(flash_duration)
	_flash_tween.tween_callback(_restore_mesh_materials)


func _restore_mesh_materials() -> void:
	for i: int in range(_mesh_targets.size()):
		var mesh_node: MeshInstance3D = _mesh_targets[i]
		if is_instance_valid(mesh_node):
			mesh_node.material_override = _original_materials[i]


## Applique une impulsion de recul horizontale (plan XZ), modulée par knockback_resistance.
func apply_knockback(direction: Vector3, force: float) -> void:
	if _state == State.DEAD or force <= 0.0 or knockback_resistance >= 1.0:
		return
	if health_component != null and health_component.current_health <= 0:
		return

	var horizontal_dir := Vector3(direction.x, 0.0, direction.z)
	if horizontal_dir.length_squared() <= 0.0001:
		return

	var effective_force: float = force * (1.0 - clampf(knockback_resistance, 0.0, 1.0))
	if effective_force <= 0.0:
		return

	_knockback_velocity += horizontal_dir.normalized() * effective_force
	_knockback_velocity.y = 0.0
	_knockback_velocity = _knockback_velocity.limit_length(maxf(0.0, max_knockback_speed))


# ── Mort ─────────────────────────────────────────────────

func _on_health_component_died() -> void:
	if _state == State.DEAD:
		return

	_state = State.DEAD
	_is_playing_action_anim = true
	_restore_floor_music()

	var quest_manager: Node = get_node_or_null("/root/QuestManager")
	if quest_manager != null and quest_manager.has_method(&"notify_enemy_killed"):
		quest_manager.notify_enemy_killed(enemy_id)

	boss_defeated.emit()
	_grant_kill_rewards()
	_spawn_loot()
	_handle_floor_unlock()

	_target = null
	_target_health = null
	_knockback_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	set_physics_process(false)

	collision_layer = 0
	collision_mask = 0
	if health_component != null and health_component.damage_taken.is_connected(_on_damage_taken):
		health_component.damage_taken.disconnect(_on_damage_taken)

	if aggro_zone != null:
		aggro_zone.set_deferred(&"monitoring", false)
		aggro_zone.set_deferred(&"monitorable", false)
		if aggro_zone.body_entered.is_connected(_on_aggro_zone_body_entered):
			aggro_zone.body_entered.disconnect(_on_aggro_zone_body_entered)

	for col_node: Node in find_children("*", "CollisionShape3D", true, false):
		var collision := col_node as CollisionShape3D
		if collision != null:
			collision.set_deferred(&"disabled", true)

	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_is_winding_up_attack = false
	_cleanup_attack_vfx()
	_restore_mesh_materials()

	if anim_player != null and is_instance_valid(anim_player) \
			and not anim_death.is_empty() and anim_player.has_animation(anim_death):
		if not anim_player.animation_finished.is_connected(_on_animation_finished):
			anim_player.animation_finished.connect(_on_animation_finished)
		play_anim(anim_death, true, 1.0)
	else:
		queue_free()


func _grant_kill_rewards() -> void:
	if gold_reward > 0:
		var inv_manager: Node = get_node_or_null("/root/InventoryManager")
		var player_state: Node = get_node_or_null("/root/PlayerState")
		if inv_manager != null and inv_manager.has_method(&"add_gold"):
			inv_manager.call(&"add_gold", gold_reward)
		elif player_state != null and player_state.has_method(&"add_gold"):
			player_state.call(&"add_gold", gold_reward)
		elif inv_manager != null and inv_manager.has_method(&"add_resource"):
			inv_manager.call(&"add_resource", "gold", gold_reward)

	if xp_reward > 0:
		var player_state: Node = get_node_or_null("/root/PlayerState")
		if player_state != null and player_state.has_method(&"add_xp"):
			player_state.call(&"add_xp", xp_reward)
		elif player_state != null and player_state.has_method(&"gain_xp"):
			player_state.call(&"gain_xp", xp_reward)
		else:
			print("[BossGuardian] +%d XP (%s)" % [xp_reward, enemy_id])


func _spawn_loot() -> void:
	if loot_scene == null or drop_amount <= 0 or randf() > loot_drop_chance:
		return

	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var loot_instance: Node = loot_scene.instantiate()
	if loot_instance is LootDrop:
		(loot_instance as LootDrop).amount = drop_amount

	if loot_instance is Node3D:
		var loot_3d := loot_instance as Node3D
		if parent_node is Node3D:
			loot_3d.position = (parent_node as Node3D).to_local(global_position)
		else:
			loot_3d.position = global_position

	parent_node.call_deferred(&"add_child", loot_instance)


# ── Utilitaires ──────────────────────────────────────────

func _face_direction(direction: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(-direction.x, -direction.z)
	var weight: float = 1.0 - exp(-turn_speed * delta)
	rotation.y = lerp_angle(rotation.y, target_yaw, weight)


func _flat_distance_to(point: Vector3) -> float:
	var d: Vector3 = point - global_position
	d.y = 0.0
	return d.length()


func _find_health_component(node: Node) -> HealthComponent:
	if node == null:
		return null
	for child in node.get_children():
		if child is HealthComponent:
			return child as HealthComponent
	return null


func _start_boss_music() -> void:
	var audio_manager: Node = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(&"play_music"):
		var current_id: StringName = &""
		if audio_manager.has_method(&"get_current_music_id"):
			current_id = audio_manager.call(&"get_current_music_id") as StringName
		if current_id != &"boss":
			audio_manager.call(&"play_music", &"boss", 0.8)


func _restore_floor_music() -> void:
	var audio_manager: Node = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(&"play_music"):
		audio_manager.call(&"play_music", &"floor_1", 1.2)


func _handle_floor_unlock() -> void:
	if unlocks_floor_index <= 0:
		return

	var player_state: Node = get_node_or_null("/root/PlayerState")
	if player_state == null or not player_state.has_method(&"unlock_floor"):
		return

	var newly_unlocked: bool = bool(player_state.call(&"unlock_floor", unlocks_floor_index))
	if not newly_unlocked:
		return

	var save_manager: Node = get_node_or_null("/root/SaveManager")
	if save_manager != null and save_manager.has_method(&"save_game"):
		save_manager.call(&"save_game")

	_show_floor_unlocked_banner(unlocks_floor_index)


func _show_floor_unlocked_banner(floor_index: int) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var host_parent: Node = tree.current_scene
	if host_parent == null:
		host_parent = tree.root
	if host_parent == null:
		return

	var banner_layer := CanvasLayer.new()
	banner_layer.name = "FloorUnlockBanner"
	banner_layer.layer = 50
	banner_layer.process_mode = Node.PROCESS_MODE_ALWAYS

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 28.0
	center.offset_bottom = 92.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.13, 0.9)
	style.border_color = Color(0.45, 0.65, 0.95, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override(&"panel", style)
	center.add_child(panel)

	var label := Label.new()
	label.text = "[TODO: Etage %d debloque !]" % floor_index
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 18)
	label.add_theme_color_override(&"font_color", Color(0.92, 0.95, 1.0, 1.0))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)

	panel.modulate.a = 0.0
	host_parent.add_child(banner_layer)

	var tween: Tween = banner_layer.create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.25)
	tween.tween_interval(2.4)
	tween.tween_property(panel, "modulate:a", 0.0, 0.4)
	tween.tween_callback(banner_layer.queue_free)
