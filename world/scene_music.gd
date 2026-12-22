## Lightweight reusable component that plays a music track when its scene enters the tree.
class_name SceneMusic
extends Node

@export var track_id: StringName = &"village"
@export var fade_duration: float = 1.0


func _ready() -> void:
	var audio_manager: Node = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(&"play_music"):
		audio_manager.call(&"play_music", track_id, fade_duration)
