## Dodgeable linear enemy projectile moving horizontally in XZ.
class_name EnemyProjectile
extends Area3D

const MAX_LIFETIME: float = 4.0
const DEFAULT_RADIUS: float = 0.35
const IMPACT_COLOR: Color = Color(0.62, 0.38, 1.0)
const CORE_COLOR: Color = Color(0.78, 0.96, 1.0, 1.0)
const HALO_COLOR: Color = Color(0.58, 0.28, 1.0, 0.45)

var _direction: Vector3 = Vector3.FORWARD
var _damage: float = 10.0
var _speed: float = 14.0
var _shooter: Node = null
var _elapsed: float = 0.0
var _is_destroyed: bool = false
var _visual_root: Node3D = null


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 15

	_ensure_visuals_and_shape()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


## Configures projectile direction (flattened to XZ), damage, speed, and shooter to ignore.
func setup(direction: Vector3, damage: float, speed: float = 14.0, shooter: Node = null) -> void:
	var flat_dir: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if flat_dir.length_squared() > 0.0001:
		_direction = flat_dir.normalized()
	else:
		_direction = Vector3.FORWARD

	_damage = maxf(0.0, damage)
	_speed = maxf(0.1, speed)
	_shooter = shooter
	_elapsed = 0.0
	_is_destroyed = false

	rotation.y = atan2(-_direction.x, -_direction.z)


func _physics_process(delta: float) -> void:
	if _is_destroyed:
		return

	global_position += _direction * _speed * delta
	if is_instance_valid(_visual_root):
		_visual_root.rotate_y(6.0 * delta)
		_visual_root.rotate_z(3.5 * delta)

	_elapsed += delta
	if _elapsed >= MAX_LIFETIME:
		_destroy()


func _on_body_entered(body: Node3D) -> void:
	if _is_destroyed or body == null:
		return
	if is_instance_valid(_shooter) and body == _shooter:
		return
	if body.is_in_group(&"enemy") or body.is_in_group(&"enemies"):
		return

	if body.is_in_group(&"player") or body is PlayerController:
		var attacker_node: Node3D = _shooter as Node3D if is_instance_valid(_shooter) else null
		var target_health: HealthComponent = _find_health_component(body)
		var final_damage: int = maxi(1, roundi(_damage))

		if target_health != null:
			if target_health.current_health <= 0:
				return
			var hp_before: int = target_health.current_health
			target_health.take_damage(final_damage, attacker_node)
			# If player dodge i-frames blocked the damage, let the projectile pass cleanly.
			if target_health.current_health >= hp_before:
				return
			_spawn_impact_vfx(0.85)
			AudioManager.play_sfx("hit")
			CombatJuice.shake(0.18)
			_destroy()
			return

		if body.has_method(&"take_damage"):
			body.call(&"take_damage", final_damage, attacker_node)
			_spawn_impact_vfx(0.85)
			AudioManager.play_sfx("hit")
			_destroy()
		return

	if body is StaticBody3D:
		_spawn_impact_vfx(0.65)
		_destroy()


func _ensure_visuals_and_shape() -> void:
	var shape_node: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node == null:
		shape_node = CollisionShape3D.new()
		shape_node.name = "CollisionShape3D"
		var sphere := SphereShape3D.new()
		sphere.radius = DEFAULT_RADIUS
		shape_node.shape = sphere
		add_child(shape_node)
	elif shape_node.shape == null:
		var sphere := SphereShape3D.new()
		sphere.radius = DEFAULT_RADIUS
		shape_node.shape = sphere

	_visual_root = get_node_or_null("VisualRoot") as Node3D
	if _visual_root == null:
		_visual_root = Node3D.new()
		_visual_root.name = "VisualRoot"
		add_child(_visual_root)

		var core_mesh := MeshInstance3D.new()
		core_mesh.name = "CoreMesh"
		var core_sphere := SphereMesh.new()
		core_sphere.radius = 0.2
		core_sphere.height = 0.4
		core_sphere.radial_segments = 12
		core_sphere.rings = 6
		var core_mat := StandardMaterial3D.new()
		core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		core_mat.albedo_color = CORE_COLOR
		core_mesh.mesh = core_sphere
		core_mesh.material_override = core_mat
		core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(core_mesh)

		var halo_mesh := MeshInstance3D.new()
		halo_mesh.name = "HaloMesh"
		var halo_sphere := SphereMesh.new()
		halo_sphere.radius = DEFAULT_RADIUS
		halo_sphere.height = DEFAULT_RADIUS * 2.0
		halo_sphere.radial_segments = 12
		halo_sphere.rings = 6
		var halo_mat := StandardMaterial3D.new()
		halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo_mat.albedo_color = HALO_COLOR
		halo_mesh.mesh = halo_sphere
		halo_mesh.material_override = halo_mat
		halo_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(halo_mesh)

	if get_node_or_null("OmniLight3D") == null:
		var light := OmniLight3D.new()
		light.name = "OmniLight3D"
		light.light_color = Color(0.55, 0.45, 1.0, 1.0)
		light.light_energy = 1.6
		light.omni_range = 4.0
		light.shadow_enabled = false
		add_child(light)


func _spawn_impact_vfx(scale_mult: float) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var parent_node: Node = tree.current_scene
	if parent_node == null:
		parent_node = get_parent()
	if parent_node != null:
		HitVFX.spawn(parent_node, global_position, IMPACT_COLOR, scale_mult)


func _find_health_component(node: Node) -> HealthComponent:
	for candidate: Node in [node, node.get_parent()]:
		if candidate == null:
			continue
		for child: Node in candidate.get_children():
			if child is HealthComponent:
				return child as HealthComponent
	return null


func _destroy() -> void:
	if _is_destroyed:
		return
	_is_destroyed = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	set_physics_process(false)
	if not is_queued_for_deletion():
		queue_free()
