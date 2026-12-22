## Suit l'enchaînement du joueur : quel coup jouer, et quand repartir du premier.
##
## Ne dépend d'aucune scène. Un coup commence par [method begin_hit], puis se
## termine par [method land_hit] (il a touché) ou [method cancel_hit].
class_name ComboTracker
extends RefCounted

var _step_count: int
var _grace_time: float
var _index: int = 0
var _time_left: float = 0.0
var _is_hit_active: bool = false


func _init(step_count: int, grace_time: float) -> void:
	_step_count = maxi(1, step_count)
	_grace_time = maxf(0.0, grace_time)


## Renvoie le numéro du coup à jouer et fige le délai pendant l'élan.
func begin_hit() -> int:
	_is_hit_active = true
	return _index


## Le coup a touché : le suivant doit partir avant [param time_until_next] + le délai de grâce.
func land_hit(time_until_next: float) -> void:
	if not _is_hit_active:
		return
	_index = (_index + 1) % _step_count
	_end_hit(time_until_next)


## Le coup n'a pas touché : le même coup sera rejoué.
func cancel_hit(time_until_next: float) -> void:
	if _is_hit_active:
		_end_hit(time_until_next)


func tick(delta: float) -> void:
	if _is_hit_active or _index == 0:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		reset()


func reset() -> void:
	_index = 0
	_time_left = 0.0
	_is_hit_active = false


func _end_hit(time_until_next: float) -> void:
	_is_hit_active = false
	_time_left = maxf(0.0, time_until_next) + _grace_time
