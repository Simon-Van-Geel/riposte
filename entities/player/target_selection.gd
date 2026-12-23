## Ennemi sélectionné par le joueur, montré par un anneau au sol.
##
## Il le reste jusqu'à sa mort, un autre choix ou [method clear]. Le joueur peut s'éloigner
## sans le perdre : la sélection n'est pas l'attaque en cours.
class_name TargetSelection
extends Node

## [param health] : points de vie de l'ennemi, ou [code]null[/code] s'il n'y a plus de sélection.
signal changed(health: HealthComponent)

## Le joueur a déjà donné l'ordre d'attaquer cet ennemi : à l'arrêt, il peut reprendre de lui-même.
var is_attack_ordered: bool = false

@onready var _player: PlayerController = get_parent() as PlayerController

var _health: HealthComponent = null
var _ring: SelectionRing = null


func select(health: HealthComponent) -> void:
	if health == null or health == _health or health.current_health <= 0:
		return
	_release()
	_health = health
	_health.died.connect(clear)
	_health.tree_exiting.connect(clear)
	_ring = SelectionRing.attach(health.get_parent() as Node3D, _player.ground_height)
	changed.emit(_health)


func clear() -> void:
	if _health == null:
		return
	_release()
	changed.emit(null)


## Points de vie de l'ennemi sélectionné, ou [code]null[/code].
func get_health() -> HealthComponent:
	return _health


func _release() -> void:
	if _health != null:
		_health.died.disconnect(clear)
		_health.tree_exiting.disconnect(clear)
	_health = null
	is_attack_ordered = false
	if is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null
