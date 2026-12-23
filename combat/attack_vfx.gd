## Formes lumineuses des attaques ennemies : zones au sol, ondes de choc et orbes de charge.
class_name AttackVFX


static func create_disc(radius: float, height: float, color: Color, segments: int = 32) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	return _create_shape(mesh, color)


static func create_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _create_shape(mesh, color)


static func create_orb(radius: float, color: Color, segments: int, rings: int) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	return _create_shape(mesh, color)


static func create_light(color: Color, energy: float, light_range: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = false
	return light


## Agrandit [param shape] jusqu'à [param end_scale] en l'effaçant, puis la supprime.
static func burst(shape: MeshInstance3D, end_scale: Vector3, duration: float) -> void:
	var tween: Tween = shape.create_tween()
	tween.set_parallel(true)
	tween.tween_property(shape, "scale", end_scale, duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(shape.material_override, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(shape.queue_free)


static func _create_shape(mesh: Mesh, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color

	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = material
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shape
