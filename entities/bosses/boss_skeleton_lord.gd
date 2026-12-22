## Boss Skeleton Lord AI controller for Floor 2 (Ruins).
##
## Features FSM (IDLE, CHASE, ATTACK, RETURNING, DEAD), two distinct telegraphed
## attack patterns (heavy circular melee slam & fan arcane projectile volley),
## enraged cooldown scaling below 50% HP, dynamic KayKit animation resolution,
## hit flash, reduced knockback, loot/rewards, music transitions, and HUD signals.
class_name BossSkeletonLord
extends CharacterBody3D

# ── Signals ──────────────────────────────────────────────
signal boss_hp_changed(current: int, max_val: int, boss_name: String)
signal boss_defeated()

enum State { IDLE, CHASE, ATTACK, RETURNING, DEAD }
enum AttackPattern { NONE, MELEE_SLAM, ARCANE_VOLLEY }

# ── Inspector configuration ──────────────────────────────
@export_group("Identity")
@export var enemy_id: String = "skeleton_lord"
@export var boss_display_name: String = "Seigneur Squelette]"

@export_group("Combat & Stats")
@export var max_hp: float = 360.0
@export var melee_damage: float = 28.0
@export var ranged_damage: float = 18.0
@export var move_speed: float = 4.0
@export var aggro_range: float = 16.0
@export var max_chase_distance: float = 24.0
@export var turn_speed: float = 9.0
@export var melee_range: float = 3.8
@export var ranged_trigger_distance: float = 6.5
@export var ranged_max_range: float = 18.0
@export var leash_distance: float = 26.0
@export var attack_cooldown: float = 1.9
@export_range(0.3, 1.0, 0.05) var enraged_cooldown_scale: float = 0.72
@export var reset_heal_on_return: bool = true

@export_group("Patterns")
@export var melee_windup: float = 0.85
@export var melee_telegraph_color: Color = Color(0.68, 0.22, 0.95, 0.65)
@export var melee_hit_shake: float = 0.28
@export var ranged_windup: float = 0.8
@export var projectile_scene: PackedScene
@export var projectile_count: int = 5
@export var projectile_spread_deg: float = 55.0
@export var projectile_speed: float = 13.0
@export var projectile_spawn_height: float = 1.25
@export var projectile_forward_offset: float = 1.05

@export_group("Rewards & Progression")
@export var xp_reward: int = 180
@export var gold_reward: int = 140
@export var unlocks_floor_index: int = 3
@export var restore_music_id: StringName = &"floor_1"
@export var loot_scene: PackedScene = preload("res://world/loot_drop.tscn")
@export var drop_amount: int = 10
@export_range(0.0, 1.0, 0.05) var loot_drop_chance: float = 1.0

@export_group("References")
@export var health_component: HealthComponent
@export var visual_root: Node3D
@export var nav_agent: NavigationAgent3D
@export var aggro_zone: Area3D

@export_group("Animations")
@export var anim_blend_time: float = 0.15
@export var anim_attack_speed: float = 1.0
## Instant de l'impact dans l'animation de mêlée, calé sur la fin de `melee_windup`.
@export var anim_melee_hit_time: float = 0.60

@export_group("Juice & Knockback")
@export var flash_duration: float = 0.12
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.85
@export var knockback_decay: float = 20.0
@export var max_knockback_speed: float = 12.0

# ── Constants ────────────────────────────────────────────
const ATTACK_RANGE_LEEWAY: float = 0.45
const RETURN_ARRIVAL_DISTANCE: float = 1.5
const MAX_CONSECUTIVE_SAME_PATTERN: int = 2
const FLOATING_DAMAGE_SCENE: PackedScene = preload("res://combat/floating_damage.tscn")
const FLOATING_DAMAGE_HEIGHT: float = 3.5

const ANIM_IDLE_CANDIDATES: PackedStringArray = ["Idle", "Idle_A", "Idle_B"]
const ANIM_MOVE_CANDIDATES: PackedStringArray = ["Running_A", "Walking_A", "Run", "Walk"]
const ANIM_MELEE_CANDIDATES: PackedStringArray = [
	"1H_Melee_Attack_Chop",
	"2H_Melee_Attack_Spin",
	"1H_Melee_Attack_Slice_Diagonal",
	"Punch",
]
const ANIM_CAST_CANDIDATES: PackedStringArray = [
	"Spellcast_Shoot",
	"Spellcast_Long",
	"Spellcast_Raise",
	"1H_Melee_Attack_Chop",
]
const ANIM_HIT_CANDIDATES: PackedStringArray = ["Hit_A", "Hit_B", "HitReact"]
const ANIM_DEATH_CANDIDATES: PackedStringArray = ["Death_A", "Death_B", "Death"]

# ── Internal state ───────────────────────────────────────
var _state: State = State.IDLE
var _nav_ready: bool = false
var _spawn_position: Vector3 = Vector3.ZERO

var _target: Node3D = null
var _target_health: HealthComponent = null
var _attack_cooldown_left: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO

var _last_pattern: AttackPattern = AttackPattern.NONE
var _consecutive_same_pattern: int = 0
var _is_winding_up_attack: bool = false
var _melee_origin: Vector3 = Vector3.ZERO
var _ranged_aim_dir: Vector3 = Vector3.FORWARD

var anim_player: AnimationPlayer = null
var _resolved_anim_idle: StringName = &""
var _resolved_anim_move: StringName = &""
var _resolved_anim_melee: StringName = &""
var _resolved_anim_cast: StringName = &""
var _resolved_anim_hit: StringName = &""
var _resolved_anim_death: StringName = &""
var _is_playing_action_anim: bool = false
var _active_action_anim: StringName = &""

var _flash_material: StandardMaterial3D = null
var _flash_tween: Tween = null
var _mesh_targets: Array[MeshInstance3D] = []
var _original_materials: Array[Material] = []

var _active_telegraph: AttackTelegraph = null
var _charge_vfx_root: Node3D = null
var _attack_tween: Tween = null
var _next_hit_is_heavy: bool = false


# ── Lifecycle ────────────────────────────────────────────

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

	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE
	_cache_visual_nodes()

	if health_component != null:
		var hp_int: int = maxi(1, roundi(max_hp))
		health_component.max_health = hp_int
		health_component.current_health = hp_int
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
		if not health_component.damage_taken.is_connected(_on_damage_taken):
			health_component.damage_taken.connect(_on_damage_taken)
		if not health_component.died.is_connected(_on_health_component_died):
			health_component.died.connect(_on_health_component_died)

	if aggro_zone != null:
		var aggro_shape := aggro_zone.find_child("CollisionShape3D", true, false) as CollisionShape3D
		if aggro_shape != null and aggro_shape.shape is SphereShape3D:
			var sphere := (aggro_shape.shape as SphereShape3D).duplicate() as SphereShape3D
			sphere.radius = aggro_range
			aggro_shape.shape = sphere
		if not aggro_zone.body_entered.is_connected(_on_aggro_zone_body_entered):
			aggro_zone.body_entered.connect(_on_aggro_zone_body_entered)
	else:
		push_warning("[BossSkeletonLord] Aucun nœud AggroZone (Area3D) trouvé sur %s" % name)

	if nav_agent != null:
		nav_agent.target_desired_distance = minf(nav_agent.target_desired_distance, melee_range * 0.8)
	else:
		push_warning("[BossSkeletonLord] Aucun nœud NavigationAgent3D trouvé sur %s" % name)

	await get_tree().physics_frame
	if not is_inside_tree():
		return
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
			_play_anim(_resolved_anim_move)
		else:
			_play_anim(_resolved_anim_idle)


# ── Detection & Targeting ────────────────────────────────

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
		boss_hp_changed.emit(health_component.current_health, health_component.max_health, boss_display_name)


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


# ── FSM States ───────────────────────────────────────────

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

	if dist <= melee_range:
		_state = State.ATTACK
		return Vector3.ZERO

	if dist > ranged_trigger_distance and dist <= ranged_max_range \
			and _attack_cooldown_left <= 0.0 and _can_use_pattern(AttackPattern.ARCANE_VOLLEY):
		_state = State.ATTACK
		_face_direction(_direction_to_target(), delta)
		_execute_pattern(AttackPattern.ARCANE_VOLLEY)
		return Vector3.ZERO

	if not _nav_ready or nav_agent == null:
		var direct_dir: Vector3 = _direction_to_target()
		if direct_dir.length_squared() > 0.0001:
			_face_direction(direct_dir, delta)
			return direct_dir * move_speed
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

	if dist > 0.001:
		_face_direction(to_target / dist, delta)

	if dist > melee_range + ATTACK_RANGE_LEEWAY:
		if dist > ranged_trigger_distance and dist <= ranged_max_range \
				and _attack_cooldown_left <= 0.0 and _can_use_pattern(AttackPattern.ARCANE_VOLLEY):
			_execute_pattern(AttackPattern.ARCANE_VOLLEY)
			return
		_state = State.CHASE
		return

	if _attack_cooldown_left <= 0.0:
		var next_pattern: AttackPattern = _choose_melee_range_pattern()
		_execute_pattern(next_pattern)


func _start_return_to_spawn() -> void:
	_target = null
	_target_health = null
	_state = State.RETURNING
	_is_winding_up_attack = false
	_is_playing_action_anim = false
	_active_action_anim = &""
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
	_last_pattern = AttackPattern.NONE
	_consecutive_same_pattern = 0
	_restore_floor_music()

	if reset_heal_on_return and health_component != null \
			and health_component.current_health > 0 \
			and health_component.current_health < health_component.max_health:
		health_component.current_health = health_component.max_health
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
		boss_hp_changed.emit(health_component.current_health, health_component.max_health, boss_display_name)


# ── Pattern Selection & Execution ────────────────────────

func _can_use_pattern(pattern: AttackPattern) -> bool:
	if _last_pattern != pattern:
		return true
	return _consecutive_same_pattern < MAX_CONSECUTIVE_SAME_PATTERN


func _choose_melee_range_pattern() -> AttackPattern:
	if _last_pattern == AttackPattern.MELEE_SLAM:
		return AttackPattern.ARCANE_VOLLEY
	return AttackPattern.MELEE_SLAM


func _record_pattern_used(pattern: AttackPattern) -> void:
	if _last_pattern == pattern:
		_consecutive_same_pattern += 1
	else:
		_last_pattern = pattern
		_consecutive_same_pattern = 1


func _get_effective_cooldown() -> float:
	if health_component != null and health_component.max_health > 0:
		var hp_ratio: float = float(health_component.current_health) / float(health_component.max_health)
		if hp_ratio < 0.5:
			return attack_cooldown * enraged_cooldown_scale
	return attack_cooldown


func _execute_pattern(pattern: AttackPattern) -> void:
	_record_pattern_used(pattern)
	match pattern:
		AttackPattern.MELEE_SLAM:
			_start_melee_slam()
		AttackPattern.ARCANE_VOLLEY:
			_start_arcane_volley()


# ── Pattern 1 : Heavy Melee Slam ─────────────────────────

func _start_melee_slam() -> void:
	_is_winding_up_attack = true
	_attack_cooldown_left = melee_windup + _get_effective_cooldown()
	_melee_origin = global_position

	var aim_dir: Vector3 = _direction_to_target()
	if aim_dir.length_squared() > 0.0001:
		rotation.y = atan2(-aim_dir.x, -aim_dir.z)

	_play_action_anim(_resolved_anim_melee, anim_melee_hit_time / maxf(melee_windup, 0.01))
	_cleanup_attack_vfx()

	var telegraph_pos := Vector3(_melee_origin.x, _melee_origin.y + 0.03, _melee_origin.z)
	_active_telegraph = AttackTelegraph.spawn(
		_get_vfx_parent(),
		telegraph_pos,
		melee_range,
		melee_windup,
		melee_telegraph_color
	)

	_attack_tween = create_tween()
	_attack_tween.tween_interval(melee_windup)
	_attack_tween.tween_callback(_finish_melee_slam)


func _finish_melee_slam() -> void:
	_is_winding_up_attack = false
	_active_telegraph = null

	if _state == State.DEAD or _state == State.RETURNING or not is_inside_tree():
		return

	_play_sfx_safe("boss_slam")
	CombatJuice.shake(melee_hit_shake)
	_spawn_slam_shockwave(_melee_origin)
	HitVFX.spawn(_get_vfx_parent(), _melee_origin + Vector3(0.0, 0.35, 0.0), Color(0.75, 0.32, 1.0), 1.4)

	var player_node := get_tree().get_first_node_in_group(&"player") as Node3D
	if player_node == null or not is_instance_valid(player_node):
		return

	var delta_pos: Vector3 = player_node.global_position - _melee_origin
	delta_pos.y = 0.0
	if delta_pos.length() <= melee_range:
		var player_health := _find_health_component(player_node)
		if player_health != null and player_health.current_health > 0:
			player_health.take_damage(roundi(melee_damage), self)


func _spawn_slam_shockwave(origin: Vector3) -> void:
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = melee_range
	cyl.bottom_radius = melee_range
	cyl.height = 0.1
	cyl.radial_segments = 32

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.72, 0.28, 1.0, 0.78)

	disc.mesh = cyl
	disc.material_override = mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_get_vfx_parent().add_child(disc)
	disc.global_position = Vector3(origin.x, origin.y + 0.08, origin.z)
	disc.scale = Vector3(0.5, 1.0, 0.5)

	var tween: Tween = disc.create_tween()
	tween.set_parallel(true)
	tween.tween_property(disc, "scale", Vector3(1.12, 1.0, 1.12), 0.24) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tween.chain().tween_callback(disc.queue_free)


# ── Pattern 2 : Arcane Volley in Fan ─────────────────────

func _start_arcane_volley() -> void:
	_is_winding_up_attack = true
	_attack_cooldown_left = ranged_windup + _get_effective_cooldown()

	var aim_dir: Vector3 = _direction_to_target()
	if aim_dir.length_squared() > 0.0001:
		_ranged_aim_dir = aim_dir
	else:
		_ranged_aim_dir = (-global_transform.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
		if _ranged_aim_dir.length_squared() <= 0.0001:
			_ranged_aim_dir = Vector3.FORWARD

	rotation.y = atan2(-_ranged_aim_dir.x, -_ranged_aim_dir.z)

	_play_action_anim(_resolved_anim_cast, anim_attack_speed)
	_cleanup_attack_vfx()

	var charge_root := Node3D.new()
	_get_vfx_parent().add_child(charge_root)
	charge_root.global_position = global_position + Vector3(0.0, projectile_spawn_height, 0.0) + _ranged_aim_dir * projectile_forward_offset
	_charge_vfx_root = charge_root

	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.36
	orb_mesh.height = 0.72
	orb_mesh.radial_segments = 16
	orb_mesh.rings = 8

	var orb_mat := StandardMaterial3D.new()
	orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb_mat.albedo_color = Color(0.68, 0.24, 1.0, 0.88)

	var orb := MeshInstance3D.new()
	orb.mesh = orb_mesh
	orb.material_override = orb_mat
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.scale = Vector3.ONE * 0.25
	charge_root.add_child(orb)

	var charge_light := OmniLight3D.new()
	charge_light.light_color = Color(0.72, 0.32, 1.0, 1.0)
	charge_light.light_energy = 2.0
	charge_light.omni_range = 4.5
	charge_light.shadow_enabled = false
	charge_root.add_child(charge_light)

	_attack_tween = create_tween()
	_attack_tween.set_parallel(true)
	_attack_tween.tween_property(orb, "scale", Vector3.ONE * 1.15, ranged_windup) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_attack_tween.tween_property(charge_light, "light_energy", 3.6, ranged_windup)
	_attack_tween.chain().tween_callback(_finish_arcane_volley)


func _finish_arcane_volley() -> void:
	_is_winding_up_attack = false
	_cleanup_attack_vfx()

	if _state == State.DEAD or _state == State.RETURNING or not is_inside_tree():
		return

	if is_instance_valid(_target):
		var live_dir: Vector3 = _direction_to_target()
		if live_dir.length_squared() > 0.0001:
			_ranged_aim_dir = live_dir
			rotation.y = atan2(-_ranged_aim_dir.x, -_ranged_aim_dir.z)

	_play_sfx_safe("skill_projectile")

	if projectile_scene == null:
		return

	var parent_node: Node = _get_vfx_parent()
	var count: int = maxi(1, projectile_count)
	var half_spread: float = projectile_spread_deg * 0.5
	var origin: Vector3 = global_position + Vector3(0.0, projectile_spawn_height, 0.0)

	for i: int in range(count):
		var angle_deg: float = 0.0
		if count > 1:
			var t: float = float(i) / float(count - 1)
			angle_deg = lerpf(-half_spread, half_spread, t)

		var dir: Vector3 = _ranged_aim_dir.rotated(Vector3.UP, deg_to_rad(angle_deg)).normalized()
		var proj: Node = projectile_scene.instantiate()
		if proj == null:
			continue
		parent_node.add_child(proj)
		if proj is Node3D:
			(proj as Node3D).global_position = origin + dir * projectile_forward_offset
		if proj.has_method("setup"):
			proj.call("setup", dir, ranged_damage, projectile_speed, self)


# ── VFX Cleanup ──────────────────────────────────────────

func _cancel_active_telegraph() -> void:
	if is_instance_valid(_active_telegraph):
		_active_telegraph.cancel()
	_active_telegraph = null


func _cleanup_attack_vfx() -> void:
	_cancel_active_telegraph()
	if _attack_tween != null and _attack_tween.is_valid():
		_attack_tween.kill()
	_attack_tween = null
	if is_instance_valid(_charge_vfx_root):
		_charge_vfx_root.queue_free()
	_charge_vfx_root = null


# ── Damage & Juice ───────────────────────────────────────

func mark_next_hit_heavy() -> void:
	_next_hit_is_heavy = true


func _on_damage_taken(amount: int, attacker: Node3D) -> void:
	var is_heavy: bool = _next_hit_is_heavy
	_next_hit_is_heavy = false
	if _state == State.DEAD:
		return

	_play_sfx_safe("hit")
	_trigger_hit_flash()
	_spawn_floating_damage(amount, is_heavy)

	var is_playing_attack: bool = _is_playing_action_anim and (
		_active_action_anim == _resolved_anim_melee or _active_action_anim == _resolved_anim_cast
	)
	if (health_component == null or health_component.current_health > 0) \
			and not _is_winding_up_attack and not is_playing_attack:
		_play_action_anim(_resolved_anim_hit, 1.0)

	var locked_now: bool = false
	if _state == State.IDLE and _is_player_body(attacker):
		_lock_target(attacker)
		locked_now = true

	if not locked_now and health_component != null:
		boss_hp_changed.emit(health_component.current_health, health_component.max_health, boss_display_name)


func _spawn_floating_damage(amount: int, is_heavy: bool = false) -> void:
	var dmg_node: Node = FLOATING_DAMAGE_SCENE.instantiate()
	var dmg := dmg_node as FloatingDamage
	if dmg == null:
		dmg_node.queue_free()
		return
	_get_vfx_parent().add_child(dmg)
	dmg.global_position = global_position + Vector3(0.0, FLOATING_DAMAGE_HEIGHT, 0.0)
	dmg.setup(amount, amount >= 30, is_heavy)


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


## Applies horizontal knockback (XZ plane) scaled by knockback_resistance.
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


# ── Animations (Dynamic KayKit Resolution) ───────────────

func _cache_visual_nodes() -> void:
	_mesh_targets.clear()
	_original_materials.clear()
	anim_player = null

	var search_root: Node = visual_root if visual_root != null else self
	var found_meshes: Array[Node] = search_root.find_children("*", "MeshInstance3D", true, false)
	for node: Node in found_meshes:
		var mesh_node := node as MeshInstance3D
		if mesh_node != null:
			_mesh_targets.append(mesh_node)
			_original_materials.append(mesh_node.material_override)

	anim_player = search_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player != null:
		if not anim_player.animation_finished.is_connected(_on_animation_finished):
			anim_player.animation_finished.connect(_on_animation_finished)
		_resolved_anim_idle = _resolve_anim_name(ANIM_IDLE_CANDIDATES)
		_resolved_anim_move = _resolve_anim_name(ANIM_MOVE_CANDIDATES)
		_resolved_anim_melee = _resolve_anim_name(ANIM_MELEE_CANDIDATES)
		_resolved_anim_cast = _resolve_anim_name(ANIM_CAST_CANDIDATES)
		_resolved_anim_hit = _resolve_anim_name(ANIM_HIT_CANDIDATES)
		_resolved_anim_death = _resolve_anim_name(ANIM_DEATH_CANDIDATES)


func _resolve_anim_name(candidates: PackedStringArray) -> StringName:
	if anim_player == null or not is_instance_valid(anim_player):
		return &""

	for candidate: String in candidates:
		var candidate_sn := StringName(candidate)
		if anim_player.has_animation(candidate_sn):
			return candidate_sn

	var anim_list: PackedStringArray = anim_player.get_animation_list()
	for candidate: String in candidates:
		var suffix: String = "/" + candidate
		for anim_key: String in anim_list:
			if anim_key == candidate or anim_key.ends_with(suffix):
				return StringName(anim_key)

	return &""


func _play_anim(anim_name: StringName, force_restart: bool = false, speed: float = 1.0) -> void:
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
	_active_action_anim = anim_name
	_play_anim(anim_name, true, speed)
	return true


func _on_animation_finished(anim_name: StringName) -> void:
	if _state == State.DEAD:
		if anim_name == _resolved_anim_death:
			queue_free()
		return
	if anim_name == _active_action_anim:
		_is_playing_action_anim = false
		_active_action_anim = &""


# ── Death, Rewards & Progression ─────────────────────────

func _on_health_component_died() -> void:
	if _state == State.DEAD:
		return

	_state = State.DEAD
	_is_playing_action_anim = true
	_restore_floor_music()

	var quest_manager: Node = get_node_or_null("/root/QuestManager")
	if quest_manager != null and quest_manager.has_method(&"notify_enemy_killed"):
		quest_manager.call(&"notify_enemy_killed", enemy_id)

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
			and not _resolved_anim_death.is_empty() and anim_player.has_animation(_resolved_anim_death):
		if not anim_player.animation_finished.is_connected(_on_animation_finished):
			anim_player.animation_finished.connect(_on_animation_finished)
		_play_anim(_resolved_anim_death, true, 1.0)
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
			print("[BossSkeletonLord] +%d XP (%s)" % [xp_reward, enemy_id])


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

	_show_floor_unlocked_banner()


func _show_floor_unlocked_banner() -> void:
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
	label.text = "Etage suivant debloque !"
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


# ── Utilities & Audio ────────────────────────────────────

func _direction_to_target() -> Vector3:
	if not is_instance_valid(_target):
		return Vector3.ZERO
	var to_target: Vector3 = _target.global_position - global_position
	to_target.y = 0.0
	if to_target.length_squared() <= 0.0001:
		return Vector3.ZERO
	return to_target.normalized()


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
	for child: Node in node.get_children():
		if child is HealthComponent:
			return child as HealthComponent
	return null


func _get_vfx_parent() -> Node:
	var tree: SceneTree = get_tree()
	if tree != null and tree.current_scene != null:
		return tree.current_scene
	var parent_node: Node = get_parent()
	return parent_node if parent_node != null else self


func _play_sfx_safe(sfx_id: String) -> void:
	var audio_manager: Node = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(&"play_sfx"):
		audio_manager.call(&"play_sfx", sfx_id)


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
		audio_manager.call(&"play_music", restore_music_id, 1.2)
