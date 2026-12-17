## Floating 3D billboard quest state indicator (! / ?) displayed above NPCs.
##
## Attach as a child of an NPC and call [method refresh] with one of:
##   &"none", &"available", &"in_progress", &"ready".
class_name QuestIndicator
extends Node3D

# ── Constants ────────────────────────────────────────────
const STATE_NONE: StringName = &"none"
const STATE_AVAILABLE: StringName = &"available"
const STATE_IN_PROGRESS: StringName = &"in_progress"
const STATE_READY: StringName = &"ready"

const COLOR_AVAILABLE: Color = Color(1.0, 0.86, 0.12, 1.0)
const COLOR_IN_PROGRESS: Color = Color(0.78, 0.80, 0.85, 0.92)
const COLOR_READY: Color = Color(1.0, 0.84, 0.12, 1.0)

# ── Inspector configuration ──────────────────────────────
@export var base_height: float = 0.0
@export var bob_amplitude: float = 0.08
@export var bob_speed: float = 3.0
@export var ready_pulse_amplitude: float = 0.12
@export var ready_pulse_speed: float = 5.0

# ── Internal state ───────────────────────────────────────
var _label: Label3D = null
var _current_state: StringName = STATE_NONE
var _elapsed: float = 0.0


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	_ensure_label()
	refresh(_current_state)


func _process(delta: float) -> void:
	if not visible or _label == null:
		return

	_elapsed += delta
	_label.position.y = base_height + sin(_elapsed * bob_speed) * bob_amplitude

	if _current_state == STATE_READY:
		var pulse: float = 1.0 + sin(_elapsed * ready_pulse_speed) * ready_pulse_amplitude
		_label.scale = Vector3.ONE * pulse
	else:
		_label.scale = Vector3.ONE


# ── Public API ───────────────────────────────────────────

## Updates indicator text, color, visibility, and animation for [param state].
func refresh(state: StringName) -> void:
	_current_state = state
	_ensure_label()

	_label.scale = Vector3.ONE
	_label.position.y = base_height

	match state:
		STATE_AVAILABLE:
			_label.text = "!"
			_label.modulate = COLOR_AVAILABLE
			visible = true
			_label.visible = true
		STATE_IN_PROGRESS:
			_label.text = "?"
			_label.modulate = COLOR_IN_PROGRESS
			visible = true
			_label.visible = true
		STATE_READY:
			_label.text = "?"
			_label.modulate = COLOR_READY
			visible = true
			_label.visible = true
		STATE_NONE:
			_label.text = ""
			visible = false
			_label.visible = false
		_:
			push_warning("[QuestIndicator] État inconnu '%s' — indicateur masqué." % String(state))
			_current_state = STATE_NONE
			_label.text = ""
			visible = false
			_label.visible = false

	set_process(visible)


# ── Internals ────────────────────────────────────────────

func _ensure_label() -> void:
	if _label != null and is_instance_valid(_label):
		return

	var existing: Node = get_node_or_null("IndicatorLabel")
	if existing is Label3D:
		_label = existing as Label3D
		return

	_label = Label3D.new()
	_label.name = "IndicatorLabel"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = false
	_label.shaded = false
	_label.outline_size = 10
	_label.outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
	_label.font_size = 96
	_label.pixel_size = 0.008
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.position = Vector3(0.0, base_height, 0.0)
	add_child(_label)
