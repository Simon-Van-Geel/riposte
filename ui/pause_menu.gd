## Pause menu overlay handling Escape toggle, manual save, audio settings, and quit.
extends CanvasLayer

# ── Constants ────────────────────────────────────────────
const PAUSE_LAYER: int = 20
const SAVE_FEEDBACK_DURATION: float = 2.0
const MAIN_MENU_SCENE_PATH: String = "res://ui/main_menu.tscn"
const SceneFaderScript := preload("res://ui/scene_fader.gd")

# ── Nodes ────────────────────────────────────────────────
@onready var _backdrop: ColorRect = $Backdrop
@onready var _resume_button: Button = $Backdrop/MenuPanel/MainVBox/ResumeButton
@onready var _save_button: Button = $Backdrop/MenuPanel/MainVBox/SaveButton
@onready var _save_feedback_label: Label = $Backdrop/MenuPanel/MainVBox/SaveFeedbackLabel
@onready var _audio_settings: AudioSettingsPanel = $Backdrop/MenuPanel/MainVBox/AudioPanel
@onready var _main_menu_button: Button = $Backdrop/MenuPanel/MainVBox/MainMenuButton
@onready var _quit_button: Button = $Backdrop/MenuPanel/MainVBox/QuitButton

# ── State ────────────────────────────────────────────────
var _save_feedback_timer: float = 0.0


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	layer = PAUSE_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_backdrop.visible = false
	_clear_save_feedback()

	_resume_button.pressed.connect(_on_resume_button_pressed)
	_save_button.pressed.connect(_on_save_button_pressed)
	_main_menu_button.pressed.connect(_on_main_menu_button_pressed)
	_quit_button.pressed.connect(_on_quit_button_pressed)


func _exit_tree() -> void:
	if visible and get_tree() != null:
		get_tree().paused = false
		Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if _save_feedback_timer > 0.0:
		_save_feedback_timer -= delta
		if _save_feedback_timer <= 0.0:
			_clear_save_feedback()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			toggle_pause()
			get_viewport().set_input_as_handled()


# ── Public API ───────────────────────────────────────────

## Toggles the pause menu visibility and tree pause state.
func toggle_pause() -> void:
	if visible:
		close_menu()
	else:
		open_menu()


## Opens the pause menu, syncs audio sliders, and pauses the scene tree.
func open_menu() -> void:
	if PlayerState.is_dead:
		return
	Engine.time_scale = 1.0
	_audio_settings.refresh()
	_clear_save_feedback()
	visible = true
	_backdrop.visible = true
	get_tree().paused = true
	_resume_button.grab_focus()


## Closes the pause menu and resumes the scene tree.
func close_menu() -> void:
	_clear_save_feedback()
	visible = false
	_backdrop.visible = false
	Engine.time_scale = 1.0
	get_tree().paused = false


# ── Signal Handlers ──────────────────────────────────────

func _on_resume_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	close_menu()


func _on_save_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	SaveManager.save_game()
	_show_save_feedback("Sauvegardé !")


func _on_main_menu_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	SaveManager.save_game()
	close_menu()
	SceneFaderScript.change_scene(get_tree(), MAIN_MENU_SCENE_PATH)


func _on_quit_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	SaveManager.save_game()
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().quit()


# ── Protected Autoload & UI Helpers ──────────────────────

func _show_save_feedback(message: String) -> void:
	_save_feedback_label.text = message
	_save_feedback_timer = SAVE_FEEDBACK_DURATION


func _clear_save_feedback() -> void:
	_save_feedback_label.text = ""
	_save_feedback_timer = 0.0
