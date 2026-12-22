## Pause menu overlay handling Escape toggle, manual save, audio settings, and quit.
##
## Uses safe `/root/AudioManager` and `/root/SaveManager` lookups so the scene
## can also be instantiated and tested in isolation without autoloads.
extends CanvasLayer

# ── Constants ────────────────────────────────────────────
const PAUSE_LAYER: int = 20
const SAVE_FEEDBACK_DURATION: float = 2.0
const MAIN_MENU_SCENE_PATH: String = "res://ui/main_menu.tscn"
const SceneFaderScript := preload("res://ui/scene_fader.gd")
const AUDIO_MANAGER_PATH: NodePath = ^"/root/AudioManager"
const SAVE_MANAGER_PATH: NodePath = ^"/root/SaveManager"

# ── Nodes ────────────────────────────────────────────────
@onready var _backdrop: ColorRect = $Backdrop
@onready var _resume_button: Button = $Backdrop/MenuPanel/MainVBox/ResumeButton
@onready var _save_button: Button = $Backdrop/MenuPanel/MainVBox/SaveButton
@onready var _save_feedback_label: Label = $Backdrop/MenuPanel/MainVBox/SaveFeedbackLabel
@onready var _master_volume_label: Label = $Backdrop/MenuPanel/MainVBox/AudioPanel/AudioVBox/MasterVolumeLabel
@onready var _master_slider: HSlider = $Backdrop/MenuPanel/MainVBox/AudioPanel/AudioVBox/MasterSlider
@onready var _sfx_volume_label: Label = $Backdrop/MenuPanel/MainVBox/AudioPanel/AudioVBox/SfxVolumeLabel
@onready var _sfx_slider: HSlider = $Backdrop/MenuPanel/MainVBox/AudioPanel/AudioVBox/SfxSlider
@onready var _music_volume_label: Label = $Backdrop/MenuPanel/MainVBox/AudioPanel/AudioVBox/MusicVolumeLabel
@onready var _music_slider: HSlider = $Backdrop/MenuPanel/MainVBox/AudioPanel/AudioVBox/MusicSlider
@onready var _main_menu_button: Button = $Backdrop/MenuPanel/MainVBox/MainMenuButton
@onready var _quit_button: Button = $Backdrop/MenuPanel/MainVBox/QuitButton

# ── State ────────────────────────────────────────────────
var _is_syncing_sliders: bool = false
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

	_master_slider.value_changed.connect(_on_master_slider_value_changed)
	_master_slider.drag_ended.connect(_on_master_slider_drag_ended)
	_sfx_slider.value_changed.connect(_on_sfx_slider_value_changed)
	_sfx_slider.drag_ended.connect(_on_sfx_slider_drag_ended)
	_music_slider.value_changed.connect(_on_music_slider_value_changed)
	_music_slider.drag_ended.connect(_on_music_slider_drag_ended)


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
	var player_state: Node = get_node_or_null("/root/PlayerState")
	if player_state != null and bool(player_state.get(&"is_dead")):
		return
	Engine.time_scale = 1.0
	_sync_audio_sliders()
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
	_play_ui_click()
	close_menu()


func _on_save_button_pressed() -> void:
	_play_ui_click()
	_call_save_game()
	_show_save_feedback("Sauvegardé !")


func _on_main_menu_button_pressed() -> void:
	_play_ui_click()
	_call_save_game()
	close_menu()
	SceneFaderScript.change_scene(get_tree(), MAIN_MENU_SCENE_PATH)


func _on_quit_button_pressed() -> void:
	_play_ui_click()
	_call_save_game()
	Engine.time_scale = 1.0
	get_tree().paused = false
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


# ── Protected Autoload & UI Helpers ──────────────────────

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


func _call_save_game() -> void:
	var save_manager: Node = _get_save_manager()
	if save_manager != null and save_manager.has_method(&"save_game"):
		save_manager.call(&"save_game")
	else:
		push_warning("[PauseMenu] SaveManager introuvable lors de la sauvegarde.")


func _show_save_feedback(message: String) -> void:
	_save_feedback_label.text = message
	_save_feedback_timer = SAVE_FEEDBACK_DURATION


func _clear_save_feedback() -> void:
	_save_feedback_label.text = ""
	_save_feedback_timer = 0.0
