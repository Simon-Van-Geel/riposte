## Lightweight reusable component that plays a music track when its scene enters the tree.
class_name SceneMusic
extends Node

@export var track_id: StringName = &"village"
@export var fade_duration: float = 1.0


func _ready() -> void:
	AudioManager.play_music(track_id, fade_duration)
