## Base des PNJ : étiquette, animation au repos et touches actives quand le joueur est proche.
##
## Si le joueur est dans la zone de plusieurs PNJ, seul le plus proche répond.
class_name BaseNPC
extends StaticBody3D

const GROUP: StringName = &"npc"

@export var npc_name: String = "PNJ"

@export_group("Animations")
@export var anim_idle: StringName = &"Idle_A"
@export var idle_anim_resource: Animation

@onready var _label_3d: Label3D = $Label3D
@onready var _interaction_zone: Area3D = $InteractionZone
@onready var _visual_root: Node3D = $VisualRoot

## Joueur présent dans la zone, [code]null[/code] sinon.
var _player: Node3D = null
## Vrai si le joueur est dans la zone et qu'aucun autre PNJ n'est plus proche de lui.
var _is_active: bool = false
## Touche -> action, à remplir par chaque PNJ. En cas de conflit de clavier, la première l'emporte.
var _key_actions: Dictionary[Key, Callable] = {}


func _ready() -> void:
	add_to_group(GROUP)
	set_physics_process(false)
	_setup_idle_animation()
	_interaction_zone.body_entered.connect(_on_interaction_zone_body_changed.bind(true))
	_interaction_zone.body_exited.connect(_on_interaction_zone_body_changed.bind(false))
	_refresh_label()

	# Le joueur peut apparaître déjà dans la zone.
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	for body: Node3D in _interaction_zone.get_overlapping_bodies():
		_on_interaction_zone_body_changed(body, true)


## Ne tourne que lorsque le joueur est dans la zone.
func _physics_process(_delta: float) -> void:
	_set_active(_is_nearest_npc())


func _unhandled_input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if not _is_active or key_event == null or not key_event.pressed or key_event.echo:
		return
	for key: Key in _key_actions:
		if key_event.keycode == key or key_event.physical_keycode == key:
			_key_actions[key].call()
			get_viewport().set_input_as_handled()
			return


## À définir par chaque PNJ : texte de loin ou de près, selon [member _is_active].
func _refresh_label() -> void:
	_label_3d.text = npc_name


func _on_interaction_zone_body_changed(body: Node3D, is_inside: bool) -> void:
	if not body.is_in_group(&"player"):
		return
	_player = body if is_inside else null
	set_physics_process(is_inside)
	_set_active(is_inside and _is_nearest_npc())


func _is_nearest_npc() -> bool:
	if not is_instance_valid(_player):
		return false
	var distance: float = _get_player_distance_squared()
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var other := node as BaseNPC
		if other != self and is_instance_valid(other._player) and other._get_player_distance_squared() < distance:
			return false
	return true


func _get_player_distance_squared() -> float:
	return global_position.distance_squared_to(_player.global_position)


func _set_active(active: bool) -> void:
	if active != _is_active:
		_is_active = active
		_refresh_label()


## Joue l'animation au repos en boucle, à partir d'un moment au hasard.
func _setup_idle_animation() -> void:
	var anim_player := _visual_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player == null or anim_idle.is_empty():
		return

	var source: Animation = anim_player.get_animation(anim_idle) if anim_player.has_animation(anim_idle) else idle_anim_resource
	if source == null:
		return
	if source.loop_mode != Animation.LOOP_LINEAR or not anim_player.has_animation(anim_idle):
		var looped: Animation = source.duplicate() as Animation
		looped.loop_mode = Animation.LOOP_LINEAR
		if not anim_player.has_animation_library(&""):
			anim_player.add_animation_library(&"", AnimationLibrary.new())
		var library: AnimationLibrary = anim_player.get_animation_library(&"")
		if library.has_animation(anim_idle):
			library.remove_animation(anim_idle)
		library.add_animation(anim_idle, looped)

	anim_player.play(anim_idle)
	anim_player.seek(randf() * anim_player.get_animation(anim_idle).length, true)
