## Menu ouvert et fermé par une touche : il met le jeu en pause, et sauvegarde à la fermeture ce qui a changé.
class_name KeyMenu
extends CanvasLayer

const SceneFaderScript := preload("res://ui/scene_fader.gd")

@export var open_key: Key = KEY_NONE

var _has_changes: bool = false


func _ready() -> void:
	visible = false


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false


## Ouvert, il passe avant le menu pause : Échap le ferme sans ouvrir l'autre.
func _input(event: InputEvent) -> void:
	if visible and (_is_key(event, open_key) or _is_key(event, KEY_ESCAPE)):
		get_viewport().set_input_as_handled()
		close()


func _unhandled_input(event: InputEvent) -> void:
	if not visible and _is_key(event, open_key):
		get_viewport().set_input_as_handled()
		open()


## Ouvre le menu, sauf si le joueur est mort ou si un autre menu est ouvert.
func open() -> void:
	if visible or PlayerState.is_dead or get_tree().paused or SceneFaderScript.is_transitioning():
		return
	AudioManager.play_sfx("ui_click")
	Engine.time_scale = 1.0
	get_tree().paused = true
	_has_changes = false
	visible = true
	_show_content()


func close() -> void:
	if not visible:
		return
	AudioManager.play_sfx("ui_click")
	visible = false
	get_tree().paused = false
	if _has_changes:
		SaveManager.save_game()


## Met le contenu à jour à chaque ouverture. À redéfinir.
func _show_content() -> void:
	pass


## Il y aura quelque chose à sauvegarder à la fermeture.
func _mark_changed() -> void:
	_has_changes = true
	AudioManager.play_sfx("ui_click")


func _is_key(event: InputEvent, keycode: Key) -> bool:
	var key: InputEventKey = event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == keycode
