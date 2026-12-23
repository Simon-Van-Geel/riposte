## Gardien : alterne une frappe de zone et une frappe en ligne, toutes deux annoncées au sol.
class_name BossGuardian
extends BaseBoss

@export_group("Slam")
@export var anim_special_attack: StringName = &"Weapon"
@export_range(0.2, 3.0, 0.05, "suffix:s") var slam_windup: float = 0.9
@export_range(0.5, 10.0, 0.1, "suffix:m") var slam_radius: float = 3.8

@export_group("Line Strike")
@export_range(0.2, 3.0, 0.05, "suffix:s") var line_windup: float = 0.85
@export_range(0.5, 10.0, 0.1, "suffix:m") var line_width: float = 2.2
@export_range(1.0, 20.0, 0.1, "suffix:m") var line_length: float = 7.0

const OUTLINE_COLOR: Color = Color(0.95, 0.1, 0.1, 0.28)
const DISC_SEGMENTS: int = 36

var _next_attack_is_line: bool = false
var _attack_origin: Vector3 = Vector3.ZERO
var _line_direction: Vector3 = Vector3.FORWARD


func _start_attack() -> void:
	_attack_origin = global_position
	if _next_attack_is_line:
		_start_line_strike()
	else:
		_start_slam()
	_next_attack_is_line = not _next_attack_is_line


# ── Frappe de zone ───────────────────────────────────────

func _start_slam() -> void:
	_play_action_anim(anim_special_attack, anim_attack_speed)
	var outline: MeshInstance3D = AttackVFX.create_disc(slam_radius, 0.03, OUTLINE_COLOR, DISC_SEGMENTS)
	var fill: MeshInstance3D = AttackVFX.create_disc(slam_radius, 0.04, Color(1.0, 0.16, 0.1, 0.58), DISC_SEGMENTS)
	fill.scale = Vector3(0.05, 1.0, 0.05)
	_charge_ground_attack(slam_windup, 0.0, outline, fill, _finish_slam)


func _finish_slam() -> void:
	_cancel_attack()
	AudioManager.play_sfx("boss_slam")
	var shockwave: MeshInstance3D = AttackVFX.create_disc(slam_radius, 0.1, Color(1.0, 0.32, 0.14, 0.78), DISC_SEGMENTS)
	_show_impact(shockwave, _attack_origin, Vector3(0.55, 1.0, 0.55), Vector3(1.15, 1.0, 1.15), 0.24)
	_damage_target_around(_attack_origin, slam_radius)


# ── Frappe en ligne ──────────────────────────────────────

func _start_line_strike() -> void:
	_line_direction = _direction_to_target()
	rotation.y = _yaw_of(_line_direction)
	_play_action_anim(anim_attack, anim_attack_speed)

	var outline: MeshInstance3D = AttackVFX.create_box(Vector3(line_width, 0.03, line_length), OUTLINE_COLOR)
	outline.position = Vector3(0.0, 0.0, -line_length * 0.5)
	# La zone se remplit depuis le boss : elle grandit autour d'un pivot posé à ses pieds.
	var fill := Node3D.new()
	fill.scale = Vector3(1.0, 1.0, 0.05)
	var fill_box: MeshInstance3D = AttackVFX.create_box(Vector3(line_width, 0.04, line_length), Color(1.0, 0.16, 0.1, 0.6))
	fill_box.position = Vector3(0.0, 0.01, -line_length * 0.5)
	fill.add_child(fill_box)
	_charge_ground_attack(line_windup, rotation.y, outline, fill, _finish_line_strike)


func _finish_line_strike() -> void:
	_cancel_attack()
	AudioManager.play_sfx("boss_slam")
	var impact: MeshInstance3D = AttackVFX.create_box(Vector3(line_width, 0.1, line_length), Color(1.0, 0.35, 0.15, 0.8))
	impact.rotation.y = _yaw_of(_line_direction)
	_show_impact(impact, _attack_origin + _line_direction * (line_length * 0.5), Vector3.ONE, Vector3(1.12, 1.5, 1.03), 0.22)

	if not _has_living_target():
		return
	var offset: Vector3 = _target.global_position - _attack_origin
	offset.y = 0.0
	var forward: float = offset.dot(_line_direction)
	var sideways: float = absf(offset.dot(_line_direction.cross(Vector3.UP)))
	if forward >= 0.0 and forward <= line_length and sideways <= line_width * 0.5:
		_target_health.take_damage(attack_damage, self)
