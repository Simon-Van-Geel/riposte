## Reusable 3D floating damage number with pop-in, rise, and fade-out Tween animation.
class_name FloatingDamage
extends Label3D

const RISE_HEIGHT: float = 1.2
const DURATION: float = 0.75
const CRIT_THRESHOLD: int = 30
const INITIAL_SPREAD_XZ: float = 0.25
const POP_IN_DURATION: float = 0.09
const POP_SETTLE_DURATION: float = 0.12
const FADE_RATIO: float = 0.35

const COLOR_NORMAL: Color = Color.WHITE
const COLOR_HEAVY: Color = Color(1.0, 0.85, 0.28, 1.0)
const COLOR_CRIT: Color = Color(1.0, 0.72, 0.12, 1.0)


func setup(
	amount: int,
	is_crit: bool = false,
	is_heavy: bool = false,
	custom_color: Color = Color.TRANSPARENT
) -> void:
	var strong_hit: bool = is_crit or is_heavy or amount >= CRIT_THRESHOLD
	var color: Color = COLOR_NORMAL
	if custom_color.a > 0.0:
		color = custom_color
	elif is_crit:
		color = COLOR_CRIT
	elif strong_hit:
		color = COLOR_HEAVY
	show_text("%d!" % amount if is_crit else str(amount), color, strong_hit)


## Affiche un texte quelconque avec la même animation.
func show_text(new_text: String, color: Color, strong_hit: bool) -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	outline_size = 10
	outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
	text = new_text
	modulate = color

	position += Vector3(
		randf_range(-INITIAL_SPREAD_XZ, INITIAL_SPREAD_XZ),
		0.0,
		randf_range(-INITIAL_SPREAD_XZ, INITIAL_SPREAD_XZ)
	)

	var base_scale: Vector3 = scale
	scale = base_scale * 0.4
	var peak_mult: float = 1.5 if strong_hit else 1.25
	var settle_mult: float = 1.2 if strong_hit else 1.0

	var scale_tween: Tween = create_tween()
	scale_tween.tween_property(self, "scale", base_scale * peak_mult, POP_IN_DURATION) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property(self, "scale", base_scale * settle_mult, POP_SETTLE_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var target_pos: Vector3 = position + Vector3(
		randf_range(-0.2, 0.2),
		RISE_HEIGHT,
		randf_range(-0.2, 0.2)
	)
	var fade_duration: float = DURATION * FADE_RATIO
	var fade_delay: float = DURATION - fade_duration

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position", target_pos, DURATION) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, fade_duration) \
		.set_delay(fade_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "outline_modulate:a", 0.0, fade_duration) \
		.set_delay(fade_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
