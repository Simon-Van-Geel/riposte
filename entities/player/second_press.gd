## Suite d'une compétence, que la même touche déclenche : son nom, et le temps qui reste pour appuyer.
class_name SecondPress
extends RefCounted

var label: String = ""
var on_press: Callable = Callable()
## Part du temps qui reste, de 0 à 1.
var time_ratio: float = 1.0
## Le temps va manquer.
var is_ending: bool = false
