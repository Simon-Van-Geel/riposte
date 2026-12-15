## Reusable 3D floating damage number with rise and fade-out Tween animation.
class_name FloatingDamage
extends Label3D

const RISE_HEIGHT: float = 1.2
const DURATION: float = 0.75
const CRIT_THRESHOLD: int = 30

const COLOR_NORMAL: Color = Color.WHITE
const COLOR_CRIT: Color = Color(1.0, 0.72, 0.12, 1.0)


func setup(amount: int, is_crit: bool = false) -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	outline_size = 8

	var highlight: bool = is_crit or amount >= CRIT_THRESHOLD
	text = "%d!" % amount if is_crit else str(amount)
	modulate = COLOR_CRIT if highlight else COLOR_NORMAL
	outline_modulate = Color(0.0, 0.0, 0.0, 1.0)

	if highlight:
		scale = Vector3(1.25, 1.25, 1.25)

	var target_pos: Vector3 = position + Vector3(
		randf_range(-0.35, 0.35),
		RISE_HEIGHT,
		randf_range(-0.35, 0.35)
	)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position", target_pos, DURATION) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "outline_modulate:a", 0.0, DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
