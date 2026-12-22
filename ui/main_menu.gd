## Title screen controller handling Continue, New Game confirmation, Options audio sliders, and Quit.
extends Control

# ── Constants ────────────────────────────────────────────
const VILLAGE_SCENE_PATH: String = "res://scenes/village.tscn"
const SceneFaderScript := preload("res://ui/scene_fader.gd")

# ── Nodes ────────────────────────────────────────────────
@onready var _menu_buttons_vbox: VBoxContainer = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox
@onready var _continue_button: Button = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox/ContinueButton
@onready var _new_game_button: Button = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox/NewGameButton
@onready var _options_button: Button = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox/OptionsButton
@onready var _quit_button: Button = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox/QuitButton

@onready var _options_vbox: VBoxContainer = $CenterContainer/MainPanel/MainVBox/OptionsVBox
@onready var _audio_settings: AudioSettingsPanel = $CenterContainer/MainPanel/MainVBox/OptionsVBox/AudioPanel
@onready var _options_back_button: Button = $CenterContainer/MainPanel/MainVBox/OptionsVBox/OptionsBackButton

@onready var _confirm_overlay: ColorRect = $ConfirmOverlay
@onready var _confirm_yes_button: Button = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ConfirmButtonsHBox/ConfirmYesButton
@onready var _confirm_cancel_button: Button = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ConfirmButtonsHBox/ConfirmCancelButton

# ── State ────────────────────────────────────────────────
var _is_transitioning: bool = false


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	Engine.time_scale = 1.0

	_continue_button.pressed.connect(_on_continue_button_pressed)
	_new_game_button.pressed.connect(_on_new_game_button_pressed)
	_options_button.pressed.connect(_on_options_button_pressed)
	_quit_button.pressed.connect(_on_quit_button_pressed)

	_options_back_button.pressed.connect(_on_options_back_button_pressed)

	_confirm_yes_button.pressed.connect(_on_confirm_yes_button_pressed)
	_confirm_cancel_button.pressed.connect(_on_confirm_cancel_button_pressed)

	_show_main_view()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			if _confirm_overlay.visible:
				AudioManager.play_sfx("ui_click")
				_confirm_overlay.visible = false
				_new_game_button.grab_focus()
				get_viewport().set_input_as_handled()
			elif _options_vbox.visible:
				AudioManager.play_sfx("ui_click")
				_audio_settings.save()
				_show_main_view()
				get_viewport().set_input_as_handled()


# ── Core Game Start API ──────────────────────────────────

func _start_continue() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	SaveManager.load_game()
	SceneFaderScript.change_scene(get_tree(), SaveManager.get_last_scene_path())


func _start_new_game() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	SaveManager.reset_save()
	SceneFaderScript.change_scene(get_tree(), VILLAGE_SCENE_PATH)


# ── Signal Handlers ──────────────────────────────────────

func _on_continue_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	_start_continue()


func _on_new_game_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if SaveManager.has_save():
		_confirm_overlay.visible = true
		_confirm_cancel_button.grab_focus()
	else:
		_start_new_game()


func _on_confirm_yes_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	_confirm_overlay.visible = false
	_start_new_game()


func _on_confirm_cancel_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	_confirm_overlay.visible = false
	_new_game_button.grab_focus()


func _on_options_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	_audio_settings.refresh()
	_menu_buttons_vbox.visible = false
	_options_vbox.visible = true
	_options_back_button.grab_focus()


func _on_options_back_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	_audio_settings.save()
	_show_main_view()


func _on_quit_button_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	get_tree().quit()


# ── Helpers ──────────────────────────────────────────────

func _show_main_view() -> void:
	_confirm_overlay.visible = false
	_options_vbox.visible = false
	_menu_buttons_vbox.visible = true
	_refresh_continue_button()
	if not _continue_button.disabled:
		_continue_button.grab_focus()
	else:
		_new_game_button.grab_focus()


func _refresh_continue_button() -> void:
	_continue_button.disabled = not SaveManager.has_save()
