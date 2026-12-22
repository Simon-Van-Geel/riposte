## Title screen controller handling Continue, New Game confirmation, Options audio sliders, and Quit.
##
## Uses safe `/root/AudioManager` and `/root/SaveManager` lookups so the scene
## can also be instantiated and tested in isolation without autoloads.
extends Control

# ── Constants ────────────────────────────────────────────
const VILLAGE_SCENE_PATH: String = "res://scenes/village.tscn"
const SceneFaderScript := preload("res://ui/scene_fader.gd")
const SAVE_PATH_FALLBACK: String = "user://savegame.save"
const AUDIO_MANAGER_PATH: NodePath = ^"/root/AudioManager"
const SAVE_MANAGER_PATH: NodePath = ^"/root/SaveManager"

# ── Nodes ────────────────────────────────────────────────
@onready var _menu_buttons_vbox: VBoxContainer = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox
@onready var _continue_button: Button = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox/ContinueButton
@onready var _new_game_button: Button = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox/NewGameButton
@onready var _options_button: Button = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox/OptionsButton
@onready var _quit_button: Button = $CenterContainer/MainPanel/MainVBox/MenuButtonsVBox/QuitButton

@onready var _options_vbox: VBoxContainer = $CenterContainer/MainPanel/MainVBox/OptionsVBox
@onready var _master_volume_label: Label = $CenterContainer/MainPanel/MainVBox/OptionsVBox/AudioPanel/AudioVBox/MasterVolumeLabel
@onready var _master_slider: HSlider = $CenterContainer/MainPanel/MainVBox/OptionsVBox/AudioPanel/AudioVBox/MasterSlider
@onready var _sfx_volume_label: Label = $CenterContainer/MainPanel/MainVBox/OptionsVBox/AudioPanel/AudioVBox/SfxVolumeLabel
@onready var _sfx_slider: HSlider = $CenterContainer/MainPanel/MainVBox/OptionsVBox/AudioPanel/AudioVBox/SfxSlider
@onready var _music_volume_label: Label = $CenterContainer/MainPanel/MainVBox/OptionsVBox/AudioPanel/AudioVBox/MusicVolumeLabel
@onready var _music_slider: HSlider = $CenterContainer/MainPanel/MainVBox/OptionsVBox/AudioPanel/AudioVBox/MusicSlider
@onready var _options_back_button: Button = $CenterContainer/MainPanel/MainVBox/OptionsVBox/OptionsBackButton

@onready var _confirm_overlay: ColorRect = $ConfirmOverlay
@onready var _confirm_yes_button: Button = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ConfirmButtonsHBox/ConfirmYesButton
@onready var _confirm_cancel_button: Button = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ConfirmButtonsHBox/ConfirmCancelButton

# ── State ────────────────────────────────────────────────
var _is_syncing_sliders: bool = false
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

	_master_slider.value_changed.connect(_on_master_slider_value_changed)
	_master_slider.drag_ended.connect(_on_master_slider_drag_ended)
	_sfx_slider.value_changed.connect(_on_sfx_slider_value_changed)
	_sfx_slider.drag_ended.connect(_on_sfx_slider_drag_ended)
	_music_slider.value_changed.connect(_on_music_slider_value_changed)
	_music_slider.drag_ended.connect(_on_music_slider_drag_ended)
	_options_back_button.pressed.connect(_on_options_back_button_pressed)

	_confirm_yes_button.pressed.connect(_on_confirm_yes_button_pressed)
	_confirm_cancel_button.pressed.connect(_on_confirm_cancel_button_pressed)

	_sync_audio_sliders()
	_refresh_continue_button()
	_show_main_view()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			if _confirm_overlay.visible:
				_play_ui_click()
				_confirm_overlay.visible = false
				_new_game_button.grab_focus()
				get_viewport().set_input_as_handled()
			elif _options_vbox.visible:
				_play_ui_click()
				_save_audio_settings()
				_show_main_view()
				get_viewport().set_input_as_handled()


# ── Core Game Start API ──────────────────────────────────

func _start_continue() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	var target_scene: String = VILLAGE_SCENE_PATH
	var save_manager: Node = _get_save_manager()
	if save_manager != null and save_manager.has_method(&"load_game"):
		save_manager.call(&"load_game")
	if save_manager != null and save_manager.has_method(&"get_last_scene_path"):
		var saved_scene: String = String(save_manager.call(&"get_last_scene_path"))
		if not saved_scene.is_empty():
			target_scene = saved_scene

	_transition_to_game(target_scene)


func _start_new_game() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	var save_manager: Node = _get_save_manager()
	if save_manager != null:
		if save_manager.has_method(&"reset_save"):
			save_manager.call(&"reset_save")
		elif save_manager.has_method(&"delete_save"):
			# Fallback until SaveManager exposes reset_save() to clear in-memory autoload state too.
			save_manager.call(&"delete_save")

	_transition_to_game(VILLAGE_SCENE_PATH)


func _transition_to_game(scene_path: String) -> void:
	SceneFaderScript.change_scene(get_tree(), scene_path)


# ── Signal Handlers ──────────────────────────────────────

func _on_continue_button_pressed() -> void:
	_play_ui_click()
	_start_continue()


func _on_new_game_button_pressed() -> void:
	_play_ui_click()
	if _has_save():
		_confirm_overlay.visible = true
		_confirm_cancel_button.grab_focus()
	else:
		_start_new_game()


func _on_confirm_yes_button_pressed() -> void:
	_play_ui_click()
	_confirm_overlay.visible = false
	_start_new_game()


func _on_confirm_cancel_button_pressed() -> void:
	_play_ui_click()
	_confirm_overlay.visible = false
	_new_game_button.grab_focus()


func _on_options_button_pressed() -> void:
	_play_ui_click()
	_sync_audio_sliders()
	_menu_buttons_vbox.visible = false
	_options_vbox.visible = true
	_options_back_button.grab_focus()


func _on_options_back_button_pressed() -> void:
	_play_ui_click()
	_save_audio_settings()
	_show_main_view()


func _on_quit_button_pressed() -> void:
	_play_ui_click()
	get_tree().quit()


func _on_master_slider_value_changed(value: float) -> void:
	_update_master_label(value)
	if _is_syncing_sliders:
		return
	var audio_manager: Node = _get_audio_manager()
	if audio_manager != null and audio_manager.has_method(&"set_master_volume"):
		audio_manager.call(&"set_master_volume", value)


func _on_master_slider_drag_ended(value_changed: bool) -> void:
	if value_changed:
		_save_audio_settings()


func _on_sfx_slider_value_changed(value: float) -> void:
	_update_sfx_label(value)
	if _is_syncing_sliders:
		return
	var audio_manager: Node = _get_audio_manager()
	if audio_manager != null and audio_manager.has_method(&"set_sfx_volume"):
		audio_manager.call(&"set_sfx_volume", value)


func _on_sfx_slider_drag_ended(value_changed: bool) -> void:
	if value_changed:
		_save_audio_settings()
		_play_ui_click()


func _on_music_slider_value_changed(value: float) -> void:
	_update_music_label(value)
	if _is_syncing_sliders:
		return
	var save_manager: Node = _get_save_manager()
	if save_manager != null and save_manager.has_method(&"set_music_volume"):
		save_manager.call(&"set_music_volume", value)
	else:
		var music_bus_idx: int = AudioServer.get_bus_index(&"Music")
		if music_bus_idx != -1:
			var clamped: float = clampf(value, 0.0, 1.0)
			AudioServer.set_bus_volume_db(music_bus_idx, linear_to_db(clamped))
			AudioServer.set_bus_mute(music_bus_idx, clamped <= 0.0)


func _on_music_slider_drag_ended(value_changed: bool) -> void:
	if value_changed:
		_save_audio_settings()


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
	_continue_button.disabled = not _has_save()


func _has_save() -> bool:
	var save_manager: Node = _get_save_manager()
	if save_manager != null and save_manager.has_method(&"has_save"):
		return bool(save_manager.call(&"has_save"))
	return FileAccess.file_exists(SAVE_PATH_FALLBACK)


func _get_audio_manager() -> Node:
	return get_node_or_null(AUDIO_MANAGER_PATH)


func _get_save_manager() -> Node:
	return get_node_or_null(SAVE_MANAGER_PATH)


func _sync_audio_sliders() -> void:
	_is_syncing_sliders = true

	var master_vol: float = 1.0
	var sfx_vol: float = 1.0
	var music_vol: float = 0.7
	var audio_manager: Node = _get_audio_manager()
	if audio_manager != null:
		if audio_manager.has_method(&"get_master_volume"):
			master_vol = clampf(float(audio_manager.call(&"get_master_volume")), 0.0, 1.0)
		if audio_manager.has_method(&"get_sfx_volume"):
			sfx_vol = clampf(float(audio_manager.call(&"get_sfx_volume")), 0.0, 1.0)

	var save_manager: Node = _get_save_manager()
	if save_manager != null and save_manager.has_method(&"get_music_volume"):
		music_vol = clampf(float(save_manager.call(&"get_music_volume")), 0.0, 1.0)

	_master_slider.set_value_no_signal(master_vol)
	_sfx_slider.set_value_no_signal(sfx_vol)
	_music_slider.set_value_no_signal(music_vol)
	_update_master_label(master_vol)
	_update_sfx_label(sfx_vol)
	_update_music_label(music_vol)

	_is_syncing_sliders = false


func _update_master_label(value: float) -> void:
	_master_volume_label.text = "Volume Général : %d%%" % roundi(value * 100.0)


func _update_sfx_label(value: float) -> void:
	_sfx_volume_label.text = "Volume Effets (SFX) : %d%%" % roundi(value * 100.0)


func _update_music_label(value: float) -> void:
	_music_volume_label.text = "Volume Musique : %d%%" % roundi(value * 100.0)


func _save_audio_settings() -> void:
	var audio_manager: Node = _get_audio_manager()
	if audio_manager != null and audio_manager.has_method(&"save_audio_settings"):
		audio_manager.call(&"save_audio_settings")
	var save_manager: Node = _get_save_manager()
	if save_manager != null and save_manager.has_method(&"save_music_volume"):
		save_manager.call(&"save_music_volume")


func _play_ui_click() -> void:
	var audio_manager: Node = _get_audio_manager()
	if audio_manager != null and audio_manager.has_method(&"play_sfx"):
		audio_manager.call(&"play_sfx", "ui_click")
