## Reusable procedural 3D ground telegraph for enemy attacks.
##
## Displays a fixed outer ring and a filling inner disc on the ground that
## reaches full radius over the attack wind-up duration, flashes briefly, and
## frees itself.
class_name AttackTelegraph
extends Node3D

const DEFAULT_COLOR: Color = Color(1.0, 0.22, 0.15, 0.55)
const GROUND_OFFSET_Y: float = 0.05
const RING_OFFSET_Y: float = 0.052
const RING_FLATTEN_Y: float = 0.12
const FILL_HEIGHT: float = 0.01
const FILL_START_SCALE: float = 0.05
const OUTER_ALPHA: float = 0.85
const INNER_ALPHA: float = 0.35
const MIN_DURATION: float = 0.05
const FLASH_DURATION: float = 0.06

@export var preview_radius: float = 1.5
@export var preview_color: Color = DEFAULT_COLOR

var _outer_ring: MeshInstance3D = null
var _inner_fill: MeshInstance3D = null
var _outer_material: StandardMaterial3D = null
var _inner_material: StandardMaterial3D = null
var _tween: Tween = null
var _base_color: Color = DEFAULT_COLOR
var _cancelled: bool = false


func _ready() -> void:
	_ensure_meshes()


## Spawns and starts a ground telegraph under `parent` at `world_pos`.
static func spawn(
	parent: Node,
	world_pos: Vector3,
	radius: float,
	duration: float,
	color: Color = Color(1.0, 0.22, 0.15, 0.55)
) -> AttackTelegraph:
	if parent == null:
		return null

	var telegraph := AttackTelegraph.new()
	parent.add_child(telegraph)
	telegraph.global_position = world_pos
	telegraph.start(radius, duration, color)
	return telegraph


## Configures procedural meshes/materials and plays the fill + flash animation.
func start(radius: float, duration: float, color: Color = DEFAULT_COLOR) -> void:
	_cancelled = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
		_tween = null

	_ensure_meshes()

	var safe_radius: float = maxf(radius, 0.05)
	var safe_duration: float = maxf(duration, MIN_DURATION)
	_base_color = color

	var ring_thickness: float = clampf(safe_radius * 0.08, 0.04, 0.16)
	var ring_mesh := TorusMesh.new()
	ring_mesh.outer_radius = safe_radius
	ring_mesh.inner_radius = maxf(safe_radius - ring_thickness, 0.02)
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 8
	_outer_ring.mesh = ring_mesh
	_outer_ring.position = Vector3(0.0, RING_OFFSET_Y, 0.0)
	_outer_ring.scale = Vector3(1.0, RING_FLATTEN_Y, 1.0)
	_outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var fill_mesh := CylinderMesh.new()
	fill_mesh.top_radius = safe_radius
	fill_mesh.bottom_radius = safe_radius
	fill_mesh.height = FILL_HEIGHT
	fill_mesh.radial_segments = 32
	fill_mesh.rings = 1
	_inner_fill.mesh = fill_mesh
	_inner_fill.position = Vector3(0.0, GROUND_OFFSET_Y, 0.0)
	_inner_fill.scale = Vector3(FILL_START_SCALE, 1.0, FILL_START_SCALE)
	_inner_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_outer_material = _create_telegraph_material(
		Color(color.r, color.g, color.b, OUTER_ALPHA),
		2
	)
	_inner_material = _create_telegraph_material(
		Color(color.r, color.g, color.b, INNER_ALPHA),
		1
	)
	_outer_ring.material_override = _outer_material
	_inner_fill.material_override = _inner_material

	_tween = create_tween()
	_tween.tween_property(_inner_fill, "scale", Vector3.ONE, safe_duration) \
		.set_trans(Tween.TRANS_LINEAR)
	_tween.tween_callback(_trigger_flash)
	_tween.tween_property(_outer_material, "albedo_color:a", 0.0, FLASH_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_inner_material, "albedo_color:a", 0.0, FLASH_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(queue_free)


## Cancels an active telegraph immediately (e.g. if the caster dies mid-windup).
func cancel() -> void:
	if _cancelled:
		return
	_cancelled = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	queue_free()


func _ensure_meshes() -> void:
	if _outer_ring == null:
		_outer_ring = get_node_or_null("OuterRing") as MeshInstance3D
	if _outer_ring == null:
		_outer_ring = MeshInstance3D.new()
		_outer_ring.name = "OuterRing"
		add_child(_outer_ring)

	if _inner_fill == null:
		_inner_fill = get_node_or_null("InnerFill") as MeshInstance3D
	if _inner_fill == null:
		_inner_fill = MeshInstance3D.new()
		_inner_fill.name = "InnerFill"
		add_child(_inner_fill)


func _create_telegraph_material(albedo: Color, priority: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = priority
	mat.albedo_color = albedo
	return mat


func _trigger_flash() -> void:
	if _cancelled:
		return
	var flash_rgb: Color = _base_color.lightened(0.65)
	if _outer_material != null:
		_outer_material.albedo_color = Color(flash_rgb.r, flash_rgb.g, flash_rgb.b, 0.95)
	if _inner_material != null:
		_inner_material.albedo_color = Color(flash_rgb.r, flash_rgb.g, flash_rgb.b, 0.75)
