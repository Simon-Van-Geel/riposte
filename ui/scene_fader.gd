## Autonomous scene transition fader (no autoload required).
##
## Usage:
##   SceneFader.change_scene(get_tree(), "res://scenes/village.tscn")
class_name SceneFader
extends RefCounted

const FADER_LAYER: int = 128

static var _is_transitioning: bool = false


## Returns [code]true[/code] while a fade transition is currently running.
static func is_transitioning() -> bool:
	return _is_transitioning


## Transitions to [param scene_path] with a black fade-out and fade-in overlay on [param tree].
static func change_scene(
	tree: SceneTree,
	scene_path: String,
	fade_out: float = 0.22,
	fade_in: float = 0.28
) -> void:
	if _is_transitioning:
		return

	if tree == null or tree.root == null:
		push_warning("[SceneFader] SceneTree ou root nul — transition annulée.")
		return

	var target_path: String = scene_path.strip_edges()
	if target_path.is_empty() or not ResourceLoader.exists(target_path):
		push_warning("[SceneFader] Scène cible introuvable : '%s'." % target_path)
		return

	_is_transitioning = true

	var layer := CanvasLayer.new()
	layer.name = "SceneFaderOverlay"
	layer.layer = FADER_LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS

	var rect := ColorRect.new()
	rect.name = "FadeRect"
	rect.color = Color(0.0, 0.0, 0.0, 0.0)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	tree.root.add_child(layer)

	Engine.time_scale = 1.0
	tree.paused = false

	if fade_out > 0.0:
		var out_tween: Tween = layer.create_tween()
		out_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		out_tween.set_trans(Tween.TRANS_SINE)
		out_tween.set_ease(Tween.EASE_IN_OUT)
		out_tween.tween_property(rect, "color:a", 1.0, fade_out)
		await out_tween.finished
	else:
		rect.color.a = 1.0

	if not is_instance_valid(tree) or not is_instance_valid(layer):
		_cleanup(layer)
		return

	var err: Error = tree.change_scene_to_file(target_path)
	if err != OK:
		push_error("[SceneFader] Échec de changement de scène vers '%s' (erreur %d)." % [
			target_path,
			err,
		])
		_cleanup(layer)
		return

	# Wait 2 frames for the new scene and its _ready() calls to initialize.
	for _i: int in range(2):
		if not is_instance_valid(tree) or not is_instance_valid(layer):
			_cleanup(layer)
			return
		await tree.process_frame

	if not is_instance_valid(layer) or not is_instance_valid(rect):
		_cleanup(layer)
		return

	if fade_in > 0.0:
		var in_tween: Tween = layer.create_tween()
		in_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		in_tween.set_trans(Tween.TRANS_SINE)
		in_tween.set_ease(Tween.EASE_IN_OUT)
		in_tween.tween_property(rect, "color:a", 0.0, fade_in)
		await in_tween.finished
	else:
		rect.color.a = 0.0

	_cleanup(layer)


static func _cleanup(layer: CanvasLayer) -> void:
	if is_instance_valid(layer):
		layer.queue_free()
	_is_transitioning = false
