## Ranged enemy controller with preferred-range kiting, telegraphed projectile
## casting (with pre-fire aim lock), leash return, Hit Flash, Knockback,
## KayKit animation resolution, loot/XP/gold rewards, and QuestManager notify.
class_name EnemyRanged
extends CharacterBody3D

enum State { IDLE, COMBAT, CASTING, RETURNING, DEAD }

# ── Inspector configuration ──────────────────────────────
@export_group("Identity")
@export var enemy_id: String = "skeleton_mage"

@export_group("Stats & AI")
@export var max_hp: float = 75.0
@export var attack_damage: float = 16.0
@export var move_speed: float = 3.2
@export var preferred_range: float = 9.5
@export var retreat_range: float = 4.5
@export var aggro_range: float = 15.0
@export var max_chase_distance: float = 20.0
@export var cast_time: float = 0.75
@export var attack_cooldown: float = 2.0
@export var projectile_speed: float = 13.5
@export var projectile_scene: PackedScene = preload("res://combat/enemy_projectile.tscn")
@export var xp_reward: int = 35
@export var gold_reward: int = 25

@export_group("References")
@export var health_component: HealthComponent
@export var visual_root: Node3D
@export var nav_agent: NavigationAgent3D
@export var aggro_zone: Area3D

@export_group("Tuning")
@export var turn_speed: float = 10.0
@export var retreat_speed_ratio: float = 0.65
@export var reset_heal_on_return: bool = true
@export var anim_blend_time: float = 0.15

@export_group("Loot")
@export var loot_scene: PackedScene = preload("res://world/loot_drop.tscn")
@export_range(1, 999, 1) var drop_amount: int = 1
@export_range(0.0, 1.0, 0.05) var loot_drop_chance: float = 0.6

@export_group("Juice / Game Feel")
@export_range(0.01, 0.5, 0.01, "suffix:s") var flash_duration: float = 0.12

@export_group("Knockback")
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.0
@export_range(1.0, 100.0, 0.5) var knockback_decay: float = 20.0
@export_range(1.0, 50.0, 0.5, "suffix:m/s") var max_knockback_speed: float = 12.0

# ── Constants ────────────────────────────────────────────
const AIM_LOCK_WINDOW: float = 0.18
const PROJECTILE_SPAWN_HEIGHT: float = 1.2
const PROJECTILE_SPAWN_FORWARD: float = 0.6
const RETURN_ARRIVAL_DISTANCE: float = 1.5
const FLOATING_DAMAGE_SCENE: PackedScene = preload("res://combat/floating_damage.tscn")
const HIT_VFX_COLOR: Color = Color(0.65, 0.45, 1.0)
const TELEGRAPH_CHARGE_COLOR: Color = Color(0.58, 0.28, 1.0, 0.85)
const TELEGRAPH_LOCKED_COLOR: Color = Color(0.75, 0.96, 1.0, 0.98)

const IDLE_ANIM_CANDIDATES: Array[StringName] = [&"Idle", &"Idle_A", &"Idle_B"]
const MOVE_ANIM_CANDIDATES: Array[StringName] = [&"Walking_A", &"Running_A", &"Walk", &"Walking_B"]
const CAST_ANIM_CANDIDATES: Array[StringName] = [&"Spellcast_Shoot", &"Spellcast_Long", &"1H_Melee_Attack_Chop", &"Attack"]
const HIT_ANIM_CANDIDATES: Array[StringName] = [&"Hit_A", &"Hit_B", &"HitRecieve"]
const DEATH_ANIM_CANDIDATES: Array[StringName] = [&"Death_A", &"Death_B", &"Death"]

# ── Internal state ───────────────────────────────────────
var _state: State = State.IDLE
var _nav_ready: bool = false
var _spawn_position: Vector3 = Vector3.ZERO

var _target: Node3D = null
var _target_health: HealthComponent = null
var _attack_cooldown_left: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO

var anim_player: AnimationPlayer = null
var _anim_idle: StringName = &""
var _anim_move: StringName = &""
var _anim_cast: StringName = &""
var _anim_hit: StringName = &""
var _anim_death: StringName = &""
var _is_playing_action_anim: bool = false

var _mesh_instances: Array[MeshInstance3D] = []
var _original_materials: Array[Material] = []
var _flash_material: StandardMaterial3D = null
var _flash_tween: Tween = null
var _next_hit_is_heavy: bool = false

var _cast_elapsed: float = 0.0
var _aim_locked: bool = false
var _locked_aim_direction: Vector3 = Vector3.FORWARD
var _telegraph_root: Node3D = null
var _telegraph_orb: MeshInstance3D = null
var _telegraph_orb_mat: StandardMaterial3D = null
var _telegraph_line: MeshInstance3D = null
var _telegraph_line_mat: StandardMaterial3D = null


func _ready() -> void:
	add_to_group(&"enemy")
	add_to_group(&"enemies")
	_spawn_position = global_position

	if projectile_scene == null:
		projectile_scene = preload("res://combat/enemy_projectile.tscn")

	if health_component == null:
		health_component = find_child("HealthComponent", true, false) as HealthComponent
	if health_component == null:
		health_component = HealthComponent.new()
		health_component.name = "HealthComponent"
		add_child(health_component)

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

	var resolved_max_hp: int = maxi(1, roundi(max_hp))
	health_component.max_health = resolved_max_hp
	health_component.current_health = resolved_max_hp
	health_component.health_changed.emit(health_component.current_health, health_component.max_health)
	if not health_component.damage_taken.is_connected(_on_damage_taken):
		health_component.damage_taken.connect(_on_damage_taken)
	if not health_component.died.is_connected(_on_health_component_died):
		health_component.died.connect(_on_health_component_died)

	if aggro_zone != null:
		var aggro_shape: CollisionShape3D = aggro_zone.find_child("CollisionShape3D", true, false) as CollisionShape3D
		if aggro_shape != null and aggro_shape.shape is SphereShape3D:
			var sphere: SphereShape3D = (aggro_shape.shape as SphereShape3D).duplicate() as SphereShape3D
			sphere.radius = aggro_range
			aggro_shape.shape = sphere
		if not aggro_zone.body_entered.is_connected(_on_aggro_zone_body_entered):
			aggro_zone.body_entered.connect(_on_aggro_zone_body_entered)

	if nav_agent != null:
		nav_agent.target_desired_distance = minf(nav_agent.target_desired_distance, 1.0)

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
	_cleanup_telegraph_vfx()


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
			_check_proximity_aggro()
		State.COMBAT:
			move_velocity = _update_combat(delta)
		State.CASTING:
			_update_casting(delta)
		State.RETURNING:
			move_velocity = _update_returning(delta)

	velocity.x = move_velocity.x + _knockback_velocity.x
	velocity.z = move_velocity.z + _knockback_velocity.z

	move_and_slide()

	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_decay * delta)

	if not _is_playing_action_anim and _state != State.CASTING:
		var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
		if horizontal_speed > 0.2:
			play_anim(_anim_move)
		else:
			play_anim(_anim_idle)


# ── Public Combat API ────────────────────────────────────

## Applies damage through HealthComponent (or directly if absent).
func take_damage(amount: float, attacker: Node3D = null) -> void:
	if _state == State.DEAD:
		return
	var dmg: int = maxi(1, roundi(amount))
	if health_component != null:
		health_component.take_damage(dmg, attacker)
	else:
		_on_damage_taken(dmg, attacker)


## Marks the next received hit as heavy for FloatingDamage styling.
func mark_next_hit_heavy() -> void:
	_next_hit_is_heavy = true


## Applies horizontal XZ knockback impulse scaled by knockback_resistance.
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


# ── Detection & Targeting ────────────────────────────────

func _on_aggro_zone_body_entered(body: Node3D) -> void:
	if _state == State.DEAD or _state == State.RETURNING:
		return
	if not _is_player_body(body):
		return
	if _target == body and (_state == State.COMBAT or _state == State.CASTING):
		return
	_lock_target(body)


func _check_proximity_aggro() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var player_node: Node3D = tree.get_first_node_in_group(&"player") as Node3D
	if player_node == null or not is_instance_valid(player_node):
		return
	var player_health: HealthComponent = _find_health_component(player_node)
	if player_health != null and player_health.current_health <= 0:
		return
	if _flat_distance_to(player_node.global_position) <= aggro_range:
		_lock_target(player_node)


func _is_player_body(body: Node3D) -> bool:
	return body != null and (body.is_in_group(&"player") or body is PlayerController)


func _lock_target(player_body: Node3D) -> void:
	_target = player_body
	_target_health = _find_health_component(player_body)
	if _state != State.CASTING:
		_state = State.COMBAT


func _clear_target() -> void:
	_target = null
	_target_health = null
	_state = State.IDLE


func _is_target_valid() -> bool:
	if not is_instance_valid(_target):
		return false
	if _target_health != null and _target_health.current_health <= 0:
		return false
	return true


# ── AI State Updates ─────────────────────────────────────

func _update_combat(delta: float) -> Vector3:
	if _flat_distance_to(_spawn_position) > max_chase_distance:
		_start_return_to_spawn()
		return Vector3.ZERO

	if not _is_target_valid():
		if _flat_distance_to(_spawn_position) > RETURN_ARRIVAL_DISTANCE:
			_start_return_to_spawn()
		else:
			_clear_target()
		return Vector3.ZERO

	var to_target: Vector3 = _target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var dir_to_target: Vector3 = (to_target / dist) if dist > 0.001 else _get_forward_xz()

	_face_direction(dir_to_target, delta)

	if dist > maxf(preferred_range, aggro_range * 1.4):
		if _flat_distance_to(_spawn_position) > RETURN_ARRIVAL_DISTANCE:
			_start_return_to_spawn()
		else:
			_clear_target()
		return Vector3.ZERO

	if dist > preferred_range:
		var move_dir: Vector3 = _get_nav_direction_to(_target.global_position, dir_to_target)
		return move_dir * move_speed

	if dist < retreat_range:
		var retreat_dir: Vector3 = -dir_to_target
		return retreat_dir * (move_speed * retreat_speed_ratio)

	if _attack_cooldown_left <= 0.0:
		_start_cast(dir_to_target)

	return Vector3.ZERO


func _start_cast(initial_dir: Vector3) -> void:
	_state = State.CASTING
	_cast_elapsed = 0.0
	_aim_locked = false

	var flat_dir: Vector3 = Vector3(initial_dir.x, 0.0, initial_dir.z)
	if flat_dir.length_squared() > 0.0001:
		_locked_aim_direction = flat_dir.normalized()
	else:
		_locked_aim_direction = _get_forward_xz()

	if not _anim_cast.is_empty():
		_is_playing_action_anim = true
		play_anim(_anim_cast, true, 1.0)
	else:
		play_anim(_anim_idle)

	_spawn_telegraph_vfx()
	_update_telegraph_vfx(0.0, false)


func _update_casting(delta: float) -> void:
	if _flat_distance_to(_spawn_position) > max_chase_distance:
		_cancel_cast()
		_start_return_to_spawn()
		return

	if not _is_target_valid():
		_cancel_cast()
		if _flat_distance_to(_spawn_position) > RETURN_ARRIVAL_DISTANCE:
			_start_return_to_spawn()
		else:
			_clear_target()
		return

	var safe_cast_time: float = maxf(0.05, cast_time)
	var lock_threshold: float = maxf(0.0, safe_cast_time - AIM_LOCK_WINDOW)

	_cast_elapsed += delta

	if _cast_elapsed < lock_threshold:
		var to_target: Vector3 = _target.global_position - global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.0001:
			_locked_aim_direction = to_target.normalized()
			_face_direction(_locked_aim_direction, delta)
	else:
		_aim_locked = true
		_face_direction(_locked_aim_direction, delta)

	var progress: float = clampf(_cast_elapsed / safe_cast_time, 0.0, 1.0)
	_update_telegraph_vfx(progress, _aim_locked)

	if _cast_elapsed >= safe_cast_time:
		_fire_projectile()


func _fire_projectile() -> void:
	_cleanup_telegraph_vfx()
	_is_playing_action_anim = false
	_attack_cooldown_left = attack_cooldown

	var aim_dir: Vector3 = _locked_aim_direction
	if aim_dir.length_squared() <= 0.0001:
		aim_dir = _get_forward_xz()
	else:
		aim_dir = aim_dir.normalized()

	if projectile_scene != null:
		var proj_node: Node = projectile_scene.instantiate()
		var parent_node: Node = _get_vfx_parent()
		if parent_node != null:
			parent_node.add_child(proj_node)
		if proj_node is Node3D:
			var proj_3d := proj_node as Node3D
			proj_3d.global_position = global_position + Vector3(0.0, PROJECTILE_SPAWN_HEIGHT, 0.0) + aim_dir * PROJECTILE_SPAWN_FORWARD
		if proj_node.has_method(&"setup"):
			proj_node.call(&"setup", aim_dir, attack_damage, projectile_speed, self)
		AudioManager.play_sfx("skill_projectile")

	_state = State.COMBAT


func _cancel_cast() -> void:
	_cast_elapsed = 0.0
	_aim_locked = false
	_is_playing_action_anim = false
	_cleanup_telegraph_vfx()


func _start_return_to_spawn() -> void:
	_cancel_cast()
	_target = null
	_target_health = null
	_state = State.RETURNING


func _update_returning(delta: float) -> Vector3:
	if _flat_distance_to(_spawn_position) <= RETURN_ARRIVAL_DISTANCE:
		_finish_return_to_spawn()
		return Vector3.ZERO

	var fallback_dir: Vector3 = _spawn_position - global_position
	fallback_dir.y = 0.0
	if fallback_dir.length_squared() < 0.0001:
		_finish_return_to_spawn()
		return Vector3.ZERO

	var direction: Vector3 = _get_nav_direction_to(_spawn_position, fallback_dir.normalized())
	_face_direction(direction, delta)
	return direction * move_speed


func _finish_return_to_spawn() -> void:
	_target = null
	_target_health = null
	_state = State.IDLE
	if reset_heal_on_return and health_component != null \
			and health_component.current_health > 0 \
			and health_component.current_health < health_component.max_health:
		health_component.current_health = health_component.max_health
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)


# ── Telegraph VFX ────────────────────────────────────────

func _spawn_telegraph_vfx() -> void:
	_cleanup_telegraph_vfx()

	var parent_node: Node = _get_vfx_parent()
	if parent_node == null:
		return

	_telegraph_root = Node3D.new()
	_telegraph_root.name = "CastTelegraph"
	parent_node.add_child(_telegraph_root)

	_telegraph_orb = MeshInstance3D.new()
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.32
	orb_mesh.height = 0.64
	orb_mesh.radial_segments = 12
	orb_mesh.rings = 6
	_telegraph_orb_mat = StandardMaterial3D.new()
	_telegraph_orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_orb_mat.albedo_color = TELEGRAPH_CHARGE_COLOR
	_telegraph_orb.mesh = orb_mesh
	_telegraph_orb.material_override = _telegraph_orb_mat
	_telegraph_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph_root.add_child(_telegraph_orb)

	var orb_light := OmniLight3D.new()
	orb_light.light_color = Color(0.65, 0.5, 1.0)
	orb_light.light_energy = 1.4
	orb_light.omni_range = 3.5
	orb_light.shadow_enabled = false
	_telegraph_orb.add_child(orb_light)

	_telegraph_line = MeshInstance3D.new()
	var line_len: float = maxf(preferred_range, 10.0)
	var line_mesh := BoxMesh.new()
	line_mesh.size = Vector3(0.09, 0.04, line_len)
	_telegraph_line_mat = StandardMaterial3D.new()
	_telegraph_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_line_mat.albedo_color = Color(TELEGRAPH_CHARGE_COLOR.r, TELEGRAPH_CHARGE_COLOR.g, TELEGRAPH_CHARGE_COLOR.b, 0.35)
	_telegraph_line.mesh = line_mesh
	_telegraph_line.material_override = _telegraph_line_mat
	_telegraph_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph_line.position = Vector3(0.0, 0.0, -line_len * 0.5)
	_telegraph_root.add_child(_telegraph_line)


func _update_telegraph_vfx(progress: float, locked: bool) -> void:
	if not is_instance_valid(_telegraph_root):
		return

	var aim_dir: Vector3 = _locked_aim_direction
	if aim_dir.length_squared() <= 0.0001:
		aim_dir = _get_forward_xz()
	else:
		aim_dir = aim_dir.normalized()

	var cast_origin: Vector3 = global_position + Vector3(0.0, PROJECTILE_SPAWN_HEIGHT, 0.0) + aim_dir * PROJECTILE_SPAWN_FORWARD
	_telegraph_root.global_position = cast_origin
	_telegraph_root.rotation.y = atan2(-aim_dir.x, -aim_dir.z)

	var orb_scale: float = lerpf(0.22, 1.15, progress)
	if is_instance_valid(_telegraph_orb):
		_telegraph_orb.scale = Vector3.ONE * orb_scale
	if _telegraph_orb_mat != null:
		_telegraph_orb_mat.albedo_color = TELEGRAPH_LOCKED_COLOR if locked else TELEGRAPH_CHARGE_COLOR
	if _telegraph_line_mat != null:
		var line_col: Color = TELEGRAPH_LOCKED_COLOR if locked else TELEGRAPH_CHARGE_COLOR
		_telegraph_line_mat.albedo_color = Color(line_col.r, line_col.g, line_col.b, 0.68 if locked else 0.32)


func _cleanup_telegraph_vfx() -> void:
	if is_instance_valid(_telegraph_root):
		_telegraph_root.queue_free()
	_telegraph_root = null
	_telegraph_orb = null
	_telegraph_orb_mat = null
	_telegraph_line = null
	_telegraph_line_mat = null


# ── Damage, Juice & Death ────────────────────────────────

func _on_damage_taken(amount: int, attacker: Node3D) -> void:
	var is_heavy: bool = _next_hit_is_heavy
	_next_hit_is_heavy = false
	if _state == State.DEAD:
		return

	AudioManager.play_sfx("hit")
	_trigger_hit_flash()
	_spawn_floating_damage(amount, is_heavy)
	var vfx_parent: Node = _get_vfx_parent()
	if vfx_parent != null:
		HitVFX.spawn(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), HIT_VFX_COLOR, 1.0)

	if _state != State.CASTING \
			and (health_component == null or health_component.current_health > 0) \
			and not _anim_hit.is_empty():
		_is_playing_action_anim = true
		play_anim(_anim_hit, true)

	if _state == State.IDLE and _is_player_body(attacker):
		_lock_target(attacker)


func _spawn_floating_damage(amount: int, is_heavy: bool = false) -> void:
	var dmg_node: Node = FLOATING_DAMAGE_SCENE.instantiate()
	var dmg := dmg_node as FloatingDamage
	if dmg == null:
		dmg_node.queue_free()
		return

	var parent_node: Node = _get_vfx_parent()
	if parent_node == null:
		dmg_node.queue_free()
		return
	parent_node.add_child(dmg)
	dmg.global_position = global_position + Vector3(0.0, 2.2, 0.0)
	dmg.setup(amount, amount >= 30, is_heavy)


func _trigger_hit_flash() -> void:
	if _mesh_instances.is_empty():
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	for mesh_node: MeshInstance3D in _mesh_instances:
		if is_instance_valid(mesh_node):
			mesh_node.material_override = _flash_material

	_flash_tween = create_tween()
	_flash_tween.tween_interval(flash_duration)
	_flash_tween.tween_callback(_restore_mesh_materials)


func _restore_mesh_materials() -> void:
	for i: int in range(_mesh_instances.size()):
		var mesh_node: MeshInstance3D = _mesh_instances[i]
		if is_instance_valid(mesh_node):
			mesh_node.material_override = _original_materials[i]


func _on_health_component_died() -> void:
	if _state == State.DEAD:
		return

	_state = State.DEAD
	_is_playing_action_anim = true
	_cleanup_telegraph_vfx()
	QuestManager.notify_enemy_killed(enemy_id)
	_grant_kill_rewards()
	_spawn_loot()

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
	_restore_mesh_materials()

	if not _anim_death.is_empty() and anim_player != null and is_instance_valid(anim_player):
		if not anim_player.animation_finished.is_connected(_on_animation_finished):
			anim_player.animation_finished.connect(_on_animation_finished)
		play_anim(_anim_death, true, 1.0)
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
			print("[EnemyRanged] +%d XP (%s)" % [xp_reward, enemy_id])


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


# ── Visuals & KayKit Animation Resolution ────────────────

func _cache_visual_nodes() -> void:
	_mesh_instances.clear()
	_original_materials.clear()
	anim_player = null

	var search_root: Node = visual_root if visual_root != null else self
	var found_meshes: Array[Node] = search_root.find_children("*", "MeshInstance3D", true, false)
	for node: Node in found_meshes:
		var mesh_node := node as MeshInstance3D
		if mesh_node != null:
			_mesh_instances.append(mesh_node)
			_original_materials.append(mesh_node.material_override)

	var found_anim_players: Array[Node] = search_root.find_children("*", "AnimationPlayer", true, false)
	if not found_anim_players.is_empty():
		anim_player = found_anim_players[0] as AnimationPlayer
		if anim_player != null:
			if not anim_player.animation_finished.is_connected(_on_animation_finished):
				anim_player.animation_finished.connect(_on_animation_finished)
			_anim_idle = _resolve_animation_name(IDLE_ANIM_CANDIDATES)
			_anim_move = _resolve_animation_name(MOVE_ANIM_CANDIDATES)
			_anim_cast = _resolve_animation_name(CAST_ANIM_CANDIDATES)
			_anim_hit = _resolve_animation_name(HIT_ANIM_CANDIDATES)
			_anim_death = _resolve_animation_name(DEATH_ANIM_CANDIDATES)


func _resolve_animation_name(candidates: Array[StringName]) -> StringName:
	if anim_player == null or not is_instance_valid(anim_player):
		return &""

	for candidate: StringName in candidates:
		if anim_player.has_animation(candidate):
			return candidate

	var available: PackedStringArray = anim_player.get_animation_list()
	for candidate: StringName in candidates:
		var suffix: String = "/" + String(candidate)
		for anim_key: String in available:
			if anim_key == String(candidate) or anim_key.ends_with(suffix):
				return StringName(anim_key)

	return &""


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


func _on_animation_finished(anim_name: StringName) -> void:
	if _state == State.DEAD:
		if anim_name == _anim_death:
			queue_free()
		return
	if anim_name == _anim_hit or anim_name == _anim_cast:
		_is_playing_action_anim = false


# ── Helpers ──────────────────────────────────────────────

func _get_nav_direction_to(target_pos: Vector3, fallback_dir: Vector3) -> Vector3:
	if _nav_ready and nav_agent != null:
		nav_agent.target_position = target_pos
		if not nav_agent.is_navigation_finished():
			var next_point: Vector3 = nav_agent.get_next_path_position()
			var direction: Vector3 = next_point - global_position
			direction.y = 0.0
			if direction.length_squared() >= 0.0001:
				return direction.normalized()
	return fallback_dir


func _face_direction(direction: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(-direction.x, -direction.z)
	var weight: float = 1.0 - exp(-turn_speed * delta)
	rotation.y = lerp_angle(rotation.y, target_yaw, weight)


func _get_forward_xz() -> Vector3:
	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() > 0.0001:
		return forward.normalized()
	return Vector3.FORWARD


func _flat_distance_to(point: Vector3) -> float:
	var d: Vector3 = point - global_position
	d.y = 0.0
	return d.length()


func _get_vfx_parent() -> Node:
	var tree: SceneTree = get_tree()
	if tree != null and tree.current_scene != null:
		return tree.current_scene
	return get_parent()


func _find_health_component(node: Node) -> HealthComponent:
	if node == null:
		return null
	for child: Node in node.get_children():
		if child is HealthComponent:
			return child as HealthComponent
	return null
