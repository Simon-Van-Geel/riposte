## Reusable floor selection modal overlay for choosing a destination floor from a portal.
##
## Saves and restores mouse mode and tree pause state cleanly, handles Escape
## before PauseMenu, and calls AudioManager defensively.
class_name FloorSelectUI
extends CanvasLayer

# ── Constants ────────────────────────────────────────────
const FLOOR_SELECT_LAYER: int = 60
const AUDIO_MANAGER_PATH: NodePath = ^"/root/AudioManager"

# ── Signals ──────────────────────────────────────────────
signal floor_selected(scene_path: String)
signal closed

# ── Nodes ────────────────────────────────────────────────
@onready var _backdrop: ColorRect = $Backdrop
@onready var _title_label: Label = $Backdrop/CenterContainer/MainPanel/MainVBox/TitleLabel
@onready var _floors_vbox: VBoxContainer = $Backdrop/CenterContainer/MainPanel/MainVBox/FloorsPanel/FloorsVBox
@onready var _cancel_button: Button = $Backdrop/CenterContainer/MainPanel/MainVBox/CancelButton

# ── State ────────────────────────────────────────────────
var _is_open: bool = false
var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _previous_paused: bool = false

var _btn_style_normal: StyleBoxFlat
var _btn_style_hover: StyleBoxFlat
var _btn_style_pressed: StyleBoxFlat
var _btn_style_disabled: StyleBoxFlat
var _btn_style_focus: StyleBoxFlat


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	layer = FLOOR_SELECT_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_backdrop.visible = false
	_init_button_styles()
	_cancel_button.pressed.connect(_on_cancel_button_pressed)


func _exit_tree() -> void:
	if _is_open:
		_is_open = false
		Input.mouse_mode = _previous_mouse_mode
		if get_tree() != null:
			get_tree().paused = _previous_paused


func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			_play_ui_click()
			_close_internal(true)
			get_viewport().set_input_as_handled()


# ── Public API ───────────────────────────────────────────

## Opens the floor selection UI with the provided floor descriptors and unlock limit.
func open(floors: Array[Dictionary], max_unlocked_floor: int) -> void:
	if not _is_open:
		_previous_mouse_mode = Input.mouse_mode
		_previous_paused = get_tree().paused if get_tree() != null else false
		_is_open = true

	_title_label.text = "[TODO: Selection d'etage]"
	_clear_floor_buttons()

	var first_unlocked_button: Button = null
	if floors.is_empty():
		var empty_label := Label.new()
		empty_label.text = "[TODO: Aucun etage disponible]"
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.add_theme_color_override(&"font_color", Color(0.7, 0.74, 0.82, 0.9))
		_floors_vbox.add_child(empty_label)
	else:
		for i: int in range(floors.size()):
			var floor_data: Dictionary = floors[i]
			var floor_index: int = int(floor_data.get("index", floor_data.get("floor_index", i + 1)))
			var title: String = str(floor_data.get("title", "[TODO: Etage %d]" % floor_index))
			var rec_level: int = int(floor_data.get("recommended_level", floor_data.get("rec_level", 0)))
			var scene_path: String = str(floor_data.get("scene_path", ""))

			var button := Button.new()
			button.custom_minimum_size = Vector2(0.0, 42.0)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_apply_button_styles(button)

			var is_unlocked: bool = floor_index <= max_unlocked_floor and not scene_path.is_empty()
			if is_unlocked:
				if rec_level > 0:
					button.text = "%s  —  Niv. rec. %d" % [title, rec_level]
				else:
					button.text = title
				button.pressed.connect(_on_floor_button_pressed.bind(scene_path))
				if first_unlocked_button == null:
					first_unlocked_button = button
			else:
				button.disabled = true
				button.focus_mode = Control.FOCUS_NONE
				button.text = "%s  —  [Verrouille] (Vaincre le boss precedent)" % title
				button.add_theme_color_override(&"font_disabled_color", Color(0.55, 0.58, 0.66, 0.85))

			_floors_vbox.add_child(button)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_backdrop.visible = true
	if get_tree() != null:
		get_tree().paused = true

	if first_unlocked_button != null:
		first_unlocked_button.grab_focus()
	else:
		_cancel_button.grab_focus()


# ── Signal Handlers ──────────────────────────────────────

func _on_floor_button_pressed(scene_path: String) -> void:
	_play_ui_click()
	_close_internal(false)
	floor_selected.emit(scene_path)


func _on_cancel_button_pressed() -> void:
	_play_ui_click()
	_close_internal(true)


# ── Internal Helpers ─────────────────────────────────────

func _close_internal(emit_closed: bool) -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	_backdrop.visible = false
	Input.mouse_mode = _previous_mouse_mode
	if get_tree() != null:
		get_tree().paused = _previous_paused
	if emit_closed:
		closed.emit()


func _clear_floor_buttons() -> void:
	for child: Node in _floors_vbox.get_children():
		_floors_vbox.remove_child(child)
		child.queue_free()


func _init_button_styles() -> void:
	_btn_style_normal = _make_stylebox(
		Color(0.11, 0.13, 0.19, 0.95),
		Color(0.26, 0.31, 0.42, 0.85)
	)
	_btn_style_hover = _make_stylebox(
		Color(0.16, 0.2, 0.29, 0.98),
		Color(0.4, 0.48, 0.65, 0.95)
	)
	_btn_style_pressed = _make_stylebox(
		Color(0.08, 0.1, 0.15, 0.98),
		Color(0.35, 0.42, 0.58, 0.9)
	)
	_btn_style_disabled = _make_stylebox(
		Color(0.07, 0.08, 0.12, 0.65),
		Color(0.16, 0.19, 0.26, 0.55)
	)
	_btn_style_focus = StyleBoxFlat.new()
	_btn_style_focus.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_btn_style_focus.set_border_width_all(1)
	_btn_style_focus.border_color = Color(0.55, 0.68, 0.92, 0.95)
	_btn_style_focus.set_corner_radius_all(5)


func _make_stylebox(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_right = 14.0
	sb.content_margin_bottom = 8.0
	sb.bg_color = bg_color
	sb.set_border_width_all(1)
	sb.border_color = border_color
	sb.set_corner_radius_all(5)
	return sb


func _apply_button_styles(button: Button) -> void:
	button.add_theme_stylebox_override(&"normal", _btn_style_normal)
	button.add_theme_stylebox_override(&"hover", _btn_style_hover)
	button.add_theme_stylebox_override(&"pressed", _btn_style_pressed)
	button.add_theme_stylebox_override(&"disabled", _btn_style_disabled)
	button.add_theme_stylebox_override(&"focus", _btn_style_focus)


func _play_ui_click() -> void:
	var audio_manager: Node = get_node_or_null(AUDIO_MANAGER_PATH)
	if audio_manager != null and audio_manager.has_method(&"play_sfx"):
		audio_manager.call(&"play_sfx", "ui_click")
