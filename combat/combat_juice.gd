class_name CombatJuice
extends Node

@export var camera: Camera3D

@export_group("Camera Shake")
@export var max_offset: float = 0.18
@export var trauma_decay: float = 3.2
@export var shake_frequency: float = 35.0

@export_group("Hitstop")
@export var max_hitstop_duration: float = 0.10
@export var enabled: bool = true

static var _instance: CombatJuice = null

var _trauma: float = 0.0
var _shake_dir: Vector2 = Vector2.RIGHT
var _shake_phase: float = 0.0
var _is_shaking: bool = false
var _active_camera: Camera3D = null

var _hitstop_active: bool = false
var _hitstop_end_msec: int = 0
var _last_ticks_usec: int = 0


func _enter_tree() -> void:
	_instance = self
	_last_ticks_usec = Time.get_ticks_usec()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_ticks_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	_cancel_hitstop()
	_reset_camera_offsets(_active_camera)
	_reset_camera_offsets(camera)
	_trauma = 0.0
	_shake_dir = Vector2.RIGHT
	_shake_phase = 0.0
	_is_shaking = false
	_active_camera = null
	if _instance == self:
		_instance = null


static func shake(trauma: float) -> void:
	if not is_instance_valid(_instance):
		return
	_instance._add_trauma(trauma)


static func hitstop(duration: float = 0.045, time_scale: float = 0.05) -> void:
	if not is_instance_valid(_instance):
		return
	_instance._trigger_hitstop(duration, time_scale)


func _add_trauma(trauma: float) -> void:
	if trauma <= 0.0:
		return
	_trauma = clampf(_trauma + trauma, 0.0, 1.0)
	_shake_dir = Vector2.from_angle(randf() * TAU)
	_shake_phase = 0.0
	if is_inside_tree() and not get_tree().paused:
		_apply_shake_offset()


func _trigger_hitstop(duration: float, time_scale: float) -> void:
	if not enabled or not is_inside_tree() or get_tree().paused:
		return

	var clamped_duration: float = clampf(duration, 0.0, max_hitstop_duration)
	if clamped_duration <= 0.0:
		return

	var clamped_scale: float = clampf(time_scale, 0.0, 1.0)
	var new_end_msec: int = Time.get_ticks_msec() + int(round(clamped_duration * 1000.0))

	if _hitstop_active:
		if new_end_msec > _hitstop_end_msec:
			_hitstop_end_msec = new_end_msec
		Engine.time_scale = minf(Engine.time_scale, clamped_scale)
	else:
		_hitstop_active = true
		_hitstop_end_msec = new_end_msec
		Engine.time_scale = clamped_scale


func _cancel_hitstop() -> void:
	_hitstop_active = false
	_hitstop_end_msec = 0
	Engine.time_scale = 1.0


func _resolve_camera() -> Camera3D:
	if is_instance_valid(camera):
		return camera
	var vp: Viewport = get_viewport()
	if vp != null:
		return vp.get_camera_3d()
	return null


func _reset_camera_offsets(cam: Camera3D) -> void:
	if is_instance_valid(cam):
		cam.h_offset = 0.0
		cam.v_offset = 0.0


func _apply_shake_offset() -> void:
	var cam: Camera3D = _resolve_camera()
	if cam != _active_camera:
		_reset_camera_offsets(_active_camera)
		_active_camera = cam

	var perp: Vector2 = Vector2(-_shake_dir.y, _shake_dir.x)
	var wave: Vector2 = _shake_dir * cos(_shake_phase) + perp * (sin(_shake_phase * 1.3) * 0.35)
	var amplitude: float = max_offset * (_trauma * _trauma)
	var offset: Vector2 = wave * amplitude

	if is_instance_valid(cam):
		cam.h_offset = offset.x
		cam.v_offset = offset.y
	_is_shaking = true


func _process(_delta: float) -> void:
	var now_usec: int = Time.get_ticks_usec()
	var real_delta: float = clampf(float(now_usec - _last_ticks_usec) / 1_000_000.0, 0.0, 0.05) if _last_ticks_usec > 0 else 0.0
	_last_ticks_usec = now_usec

	if get_tree().paused:
		if _hitstop_active:
			_cancel_hitstop()
		if _is_shaking:
			_reset_camera_offsets(_active_camera)
			_reset_camera_offsets(camera)
			_is_shaking = false
		return

	if _hitstop_active and Time.get_ticks_msec() >= _hitstop_end_msec:
		_cancel_hitstop()

	if _trauma > 0.0:
		_shake_phase += real_delta * shake_frequency
		_apply_shake_offset()

		_trauma = maxf(_trauma - trauma_decay * real_delta, 0.0)
		if _trauma <= 0.0:
			_reset_camera_offsets(_active_camera)
			_is_shaking = false
	elif _is_shaking:
		var cam: Camera3D = _resolve_camera()
		_reset_camera_offsets(_active_camera)
		_reset_camera_offsets(cam)
		_active_camera = cam
		_is_shaking = false
