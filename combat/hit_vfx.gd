## Procedural 3D low-poly hit impact particles with optional central flash and auto-cleanup.
class_name HitVFX
extends Node3D

const DEFAULT_COLOR: Color = Color(1.0, 0.9, 0.55)
const PARTICLE_AMOUNT: int = 14
const PARTICLE_LIFETIME: float = 0.28
const FLASH_DURATION: float = 0.08
const SAFETY_CLEANUP_MARGIN: float = 0.35


static func spawn(
	parent: Node,
	world_pos: Vector3,
	color: Color = Color(1.0, 0.9, 0.55),
	scale_mult: float = 1.0
) -> HitVFX:
	if parent == null or not is_instance_valid(parent):
		return null

	var vfx := HitVFX.new()
	parent.add_child(vfx)
	if vfx.is_inside_tree():
		vfx.global_position = world_pos
	else:
		vfx.position = world_pos
	vfx.play(color, scale_mult)
	return vfx


func play(color: Color = DEFAULT_COLOR, scale_mult: float = 1.0) -> void:
	var safe_scale: float = maxf(scale_mult, 0.05)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = color

	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.09, 0.09, 0.09) * safe_scale
	box_mesh.material = mat

	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0))
	scale_curve.add_point(Vector2(0.45, 0.85))
	scale_curve.add_point(Vector2(1.0, 0.0))

	var particles := CPUParticles3D.new()
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = PARTICLE_AMOUNT
	particles.lifetime = PARTICLE_LIFETIME
	particles.emitting = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.initial_velocity_min = 3.5 * safe_scale
	particles.initial_velocity_max = 7.0 * safe_scale
	particles.gravity = Vector3(0.0, -12.0, 0.0)
	particles.scale_amount_min = 0.75
	particles.scale_amount_max = 1.2
	particles.scale_amount_curve = scale_curve
	particles.mesh = box_mesh
	add_child(particles)

	_spawn_flash(color, safe_scale)

	particles.finished.connect(_cleanup, CONNECT_ONE_SHOT)
	particles.emitting = true

	if is_inside_tree():
		get_tree().create_timer(PARTICLE_LIFETIME + SAFETY_CLEANUP_MARGIN).timeout.connect(
			_cleanup,
			CONNECT_ONE_SHOT
		)


func _spawn_flash(color: Color, safe_scale: float) -> void:
	var flash_mat := StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.albedo_color = color.lightened(0.45)

	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radial_segments = 8
	sphere_mesh.rings = 4
	sphere_mesh.radius = 0.2 * safe_scale
	sphere_mesh.height = 0.4 * safe_scale
	sphere_mesh.material = flash_mat

	var flash := MeshInstance3D.new()
	flash.mesh = sphere_mesh
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.scale = Vector3.ONE * 0.45
	add_child(flash)

	var flash_tween := create_tween()
	flash_tween.tween_property(flash, "scale", Vector3.ONE * 1.15, 0.03) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flash_tween.tween_property(flash, "scale", Vector3.ZERO, FLASH_DURATION - 0.03) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flash_tween.tween_callback(flash.hide)


func _cleanup() -> void:
	if not is_queued_for_deletion():
		queue_free()
