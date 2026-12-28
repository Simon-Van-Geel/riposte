## Zone au sol que protège l'ennemi tenu par le joueur (Otage).
##
## Le cœur doré rétrécit avec le temps restant, et devient rouge quand l'ennemi va se libérer.
## Le fond s'éclaire à chaque coup pris.
class_name HostageArc
extends Node3D

const RADIUS: float = 2.0
const SEGMENTS: int = 24
const GROUND_OFFSET: float = 0.07
const COLOR: Color = Color(1.0, 0.85, 0.35, 0.5)
const WARNING_COLOR: Color = Color(1.0, 0.35, 0.3, 0.6)
const ZONE_COLOR: Color = Color(1.0, 0.95, 0.7, 0.22)
const CHARGED_COLOR: Color = Color(1.0, 1.0, 0.9, 0.8)

var _core: MeshInstance3D = null
var _zone: MeshInstance3D = null


## Suit le regard du joueur. [param arc] : largeur de la zone, en degrés.
static func attach(player: PlayerController, arc: float) -> HostageArc:
	var result := HostageArc.new()
	player.visual_root.add_child(result)
	result.global_position.y = player.ground_height + GROUND_OFFSET
	result._zone = _create_sector(arc, ZONE_COLOR)
	result.add_child(result._zone)
	result._core = _create_sector(arc, COLOR)
	result._core.position.y = 0.01
	result.add_child(result._core)
	return result


## [param ratio] : part du temps qui reste, de 0 à 1.
func show_time(ratio: float, is_ending: bool) -> void:
	var size: float = clampf(ratio, 0.02, 1.0)
	_core.scale = Vector3(size, 1.0, size)
	(_core.material_override as StandardMaterial3D).albedo_color = WARNING_COLOR if is_ending else COLOR


## [param ratio] : force gagnée par la poussée, de 0 à 1.
func show_charge(ratio: float) -> void:
	(_zone.material_override as StandardMaterial3D).albedo_color = ZONE_COLOR.lerp(CHARGED_COLOR, clampf(ratio, 0.0, 1.0))


## Part de disque tournée vers l'avant (-Z).
static func _create_sector(arc: float, color: Color) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: float = deg_to_rad(arc) * 0.5
	for i: int in SEGMENTS:
		surface.add_vertex(Vector3.ZERO)
		for step: int in [i, i + 1]:
			var angle: float = lerpf(-half, half, float(step) / SEGMENTS)
			surface.add_vertex(Vector3(sin(angle), 0.0, -cos(angle)) * RADIUS)

	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color

	var shape := MeshInstance3D.new()
	shape.mesh = surface.commit()
	shape.material_override = material
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shape
