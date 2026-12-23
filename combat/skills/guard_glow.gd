## Lueur de la garde : une bulle et un anneau au sol, qui baissent jusqu'à la fin de la garde.
class_name GuardGlow
extends Node3D

const SHADER: Shader = preload("res://combat/skills/guard_glow.gdshader")
const COLOR: Color = Color(0.5, 0.8, 1.0)
const BURST_COLOR: Color = Color(1.0, 0.95, 0.75)
const RADIUS: float = 1.0
## Centre du personnage, par rapport à l'origine du joueur.
const CENTER_HEIGHT: float = -0.35
const FEET_HEIGHT: float = -0.92
const START_STRENGTH: float = 1.0
const END_STRENGTH: float = 0.25
const LIGHT_ENERGY: float = 1.6
const FADE_DURATION: float = 0.12
const BURST_DURATION: float = 0.22

var _material: ShaderMaterial = null
var _light: OmniLight3D = null
var _tween: Tween = null
var _is_ending: bool = false


## [param duration] : temps que met la lueur à baisser.
static func attach(player: Node3D, duration: float) -> GuardGlow:
	var glow := GuardGlow.new()
	player.add_child(glow)
	glow._start(duration)
	return glow


## La garde a bloqué : la bulle éclate.
func burst() -> void:
	_material.set_shader_parameter(&"glow_color", BURST_COLOR)
	_light.light_color = BURST_COLOR
	_set_strength(1.8)
	_end(BURST_DURATION, 1.5)


## La garde est finie sans avoir servi, ou a été coupée.
func fade() -> void:
	_end(FADE_DURATION, 0.8)


func _start(duration: float) -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"glow_color", COLOR)

	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	_add_mesh(sphere, CENTER_HEIGHT)

	var torus := TorusMesh.new()
	torus.outer_radius = RADIUS * 1.15
	torus.inner_radius = RADIUS * 1.03
	var ring: MeshInstance3D = _add_mesh(torus, FEET_HEIGHT)
	ring.scale.y = 0.2

	_light = OmniLight3D.new()
	_light.light_color = COLOR
	_light.omni_range = 4.0
	_light.shadow_enabled = false
	add_child(_light)

	_set_strength(START_STRENGTH)
	_tween = create_tween()
	_tween.tween_method(_set_strength, START_STRENGTH, END_STRENGTH, duration)


func _add_mesh(mesh: Mesh, height: float) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position.y = height
	add_child(instance)
	return instance


func _set_strength(strength: float) -> void:
	_material.set_shader_parameter(&"strength", strength)
	_light.light_energy = LIGHT_ENERGY * strength


func _end(duration: float, end_scale: float) -> void:
	if _is_ending:
		return
	_is_ending = true
	_tween.kill()
	var strength: float = _material.get_shader_parameter(&"strength")
	_tween = create_tween().set_parallel(true)
	_tween.tween_method(_set_strength, strength, 0.0, duration)
	_tween.tween_property(self, "scale", Vector3.ONE * end_scale, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_callback(queue_free)
