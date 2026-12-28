## Suite d'une compétence, que la même touche déclenche : son nom, et le temps qui reste pour appuyer.
##
## La case de la barre et le rappel sous le joueur la montrent de la même façon.
class_name SecondPress
extends RefCounted

const COLOR: Color = Color(1.0, 0.82, 0.35)
const ENDING_COLOR: Color = Color(1.0, 0.36, 0.3)
## Battements par seconde, puis quand le temps va manquer.
const PULSE_RATE: float = 1.2
const ENDING_PULSE_RATE: float = 4.0
const PULSE_SIZE: float = 0.06
## Sursaut à l'apparition et à chaque nouveau nom.
const BUMP_SIZE: float = 0.3
const BUMP_DURATION: float = 0.18

var label: String = ""
var on_press: Callable = Callable()
## Part du temps qui reste, de 0 à 1.
var time_ratio: float = 1.0
var is_ending: bool = false

var _bumped_at: int = 0


func rename(new_label: String) -> void:
	if label == new_label:
		return
	label = new_label
	_bumped_at = Time.get_ticks_msec()


func get_color() -> Color:
	return ENDING_COLOR if is_ending else COLOR


## Taille à cet instant : elle bat sans arrêt, de plus en plus vite à la fin.
func get_scale() -> Vector2:
	var now: float = Time.get_ticks_msec() / 1000.0
	var pulse: float = 0.5 - 0.5 * cos(TAU * now * (ENDING_PULSE_RATE if is_ending else PULSE_RATE))
	var bump: float = clampf(1.0 - (now - _bumped_at / 1000.0) / BUMP_DURATION, 0.0, 1.0)
	return Vector2.ONE * (1.0 + PULSE_SIZE * pulse + BUMP_SIZE * bump)
