## Trace lumineuse de l'épée pendant le Tourbillon, à la taille de la zone touchée.
class_name SpinTrail
extends MeshInstance3D

const SHADER: Shader = preload("res://combat/skills/spin_trail.gdshader")
## Hauteur de la lame pendant la rotation, par rapport à l'origine du joueur.
const BLADE_HEIGHT: float = -0.45
## Angle de la lame au début du geste, à gauche du regard.
const START_ANGLE: float = 0.65
const FADE_DURATION: float = 0.15

var _material: ShaderMaterial = null
var _turn_duration: float = 1.0


## [param turn_duration] : durée d'un tour, la même que celle du geste.
static func attach(visual_root: Node3D, radius: float, turn_duration: float, color: Color) -> SpinTrail:
	var trail := SpinTrail.new()
	trail._turn_duration = turn_duration
	trail._material = ShaderMaterial.new()
	trail._material.shader = SHADER
	trail._material.set_shader_parameter(&"trail_color", color)
	trail._set_strength(1.0)

	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	trail.mesh = plane
	trail.material_override = trail._material
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.position.y = BLADE_HEIGHT
	trail.rotation.y = START_ANGLE
	visual_root.add_child(trail)
	return trail


func _process(delta: float) -> void:
	rotation.y = wrapf(rotation.y - TAU * delta / _turn_duration, -PI, PI)


func fade() -> void:
	var tween: Tween = create_tween()
	tween.tween_method(_set_strength, 1.0, 0.0, FADE_DURATION)
	tween.tween_callback(queue_free)


func _set_strength(strength: float) -> void:
	_material.set_shader_parameter(&"strength", strength)
