## Lame qui s'illumine pendant l'élan d'une Exécution : l'éclat est complet à l'impact.
class_name BladeGlow
extends MeshInstance3D

const COLOR: Color = Color(1.0, 0.75, 0.25)
const MAX_ALPHA: float = 0.9
const LIGHT_ENERGY: float = 3.0
const LIGHT_RANGE: float = 4.0
## Déborde de l'épée, sinon l'éclat se confond avec elle.
const SIZE: Vector3 = Vector3(1.5, 1.06, 2.2)
const FADE_DURATION: float = 0.2

var _light: OmniLight3D = null
var _strength_tween: Tween = null


## Recouvre [param sword] d'un éclat qui grandit pendant [param duration] secondes.
static func attach(sword: MeshInstance3D, duration: float) -> BladeGlow:
	if sword == null:
		return null
	var glow := BladeGlow.new()
	glow.mesh = sword.mesh
	glow.scale = SIZE
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.material_override = material

	glow._light = AttackVFX.create_light(COLOR, 0.0, LIGHT_RANGE)
	glow._light.position.y = sword.mesh.get_aabb().end.y * 0.7
	glow.add_child(glow._light)
	sword.add_child(glow)
	glow._animate(0.0, 1.0, duration)
	return glow


func fade() -> void:
	_animate(1.0, 0.0, FADE_DURATION)
	_strength_tween.tween_callback(queue_free)


func _animate(from: float, to: float, duration: float) -> void:
	if _strength_tween != null:
		_strength_tween.kill()
	_set_strength(from)
	_strength_tween = create_tween()
	_strength_tween.tween_method(_set_strength, from, to, duration)


func _set_strength(strength: float) -> void:
	(material_override as StandardMaterial3D).albedo_color = Color(COLOR, MAX_ALPHA * strength)
	_light.light_energy = LIGHT_ENERGY * strength
