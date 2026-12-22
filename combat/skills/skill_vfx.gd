## Formes lumineuses des compétences, qui s'effacent seules.
class_name SkillVFX

const DURATION: float = 0.25


## Disque au sol sous le joueur, qui grandit jusqu'à [param radius].
static func spawn_ring(player: PlayerController, radius: float, color: Color) -> void:
	var at := Vector3(player.global_position.x, player.ground_height + 0.05, player.global_position.z)
	_spawn_cylinder(player.get_parent(), at, Vector2(radius, 0.08), 32, Color(color, 0.55), Vector3(0.15, 1.0, 0.15), Vector3.ONE)


## Colonne au départ et à l'arrivée d'une téléportation.
static func spawn_column(player: PlayerController, world_pos: Vector3, color: Color) -> void:
	var at := Vector3(world_pos.x, player.ground_height + 1.2, world_pos.z)
	_spawn_cylinder(player.get_parent(), at, Vector2(0.65, 2.4), 24, Color(color, 0.65), Vector3.ONE, Vector3(0.2, 1.2, 0.2))


## [param size] contient le rayon et la hauteur.
static func _spawn_cylinder(parent: Node, at: Vector3, size: Vector2, segments: int, color: Color, from: Vector3, to: Vector3) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = size.x
	cylinder.bottom_radius = size.x
	cylinder.height = size.y
	cylinder.radial_segments = segments

	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color

	var vfx := MeshInstance3D.new()
	vfx.mesh = cylinder
	vfx.material_override = material
	vfx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(vfx)
	vfx.global_position = at
	vfx.scale = from

	var tween: Tween = vfx.create_tween()
	tween.set_parallel(true)
	tween.tween_property(vfx, "scale", to, DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, DURATION)
	tween.chain().tween_callback(vfx.queue_free)
