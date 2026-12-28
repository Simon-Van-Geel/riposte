class_name HealthComponent
extends Node

signal health_changed(current_hp: int, max_hp: int)
signal damage_taken(amount: int, attacker: Node3D)
## Un coup vient d'être bloqué par une garde : il n'a fait aucun dégât.
signal damage_blocked(amount: int, attacker: Node3D)
signal died

@export var max_health: int = 100
var current_health: int = 100
var is_invulnerable: bool = false
## Garde levée : le prochain coup est bloqué et signalé, au lieu de blesser.
var is_blocking: bool = false
## Appelée avant chaque coup avec ses dégâts et son auteur. Si elle renvoie [code]true[/code], un autre l'a pris.
var interceptor: Callable = Callable()

var _is_player: bool = false
## Part de dégâts en plus reçue pendant la Marque.
var _mark_bonus: float = 0.0
var _mark_time_left: float = 0.0


## Points de vie du corps touché, cherchés sur lui puis sur son parent (cas d'une hitbox enfant).
static func find_on(body: Node) -> HealthComponent:
	for candidate: Node in [body, body.get_parent()]:
		if candidate == null:
			continue
		for child: Node in candidate.get_children():
			if child is HealthComponent:
				return child as HealthComponent
	return null


func _ready() -> void:
	set_process(false)
	_is_player = _detect_player_owner()
	if _is_player:
		max_health = PlayerState.max_hp
		current_health = PlayerState.current_hp
		PlayerState.hp_changed.connect(_on_player_state_hp_changed)
	else:
		current_health = max_health


func _process(delta: float) -> void:
	_mark_time_left -= delta
	if _mark_time_left <= 0.0:
		_clear_mark()


## Augmente les dégâts reçus de [param bonus] pendant [param duration] secondes.
## Une nouvelle Marque remplace l'ancienne.
func apply_mark(bonus: float, duration: float) -> void:
	if current_health <= 0 or duration <= 0.0:
		return
	_mark_bonus = bonus
	_mark_time_left = duration
	set_process(true)


func is_marked() -> bool:
	return _mark_time_left > 0.0


func take_damage(amount: int, attacker: Node3D = null) -> void:
	if is_invulnerable:
		return
	if current_health <= 0 or (_is_player and PlayerState.is_dead):
		return # Déjà mort
	if is_blocking:
		damage_blocked.emit(amount, attacker)
		return
	if interceptor.is_valid() and interceptor.call(amount, attacker):
		return

	if is_marked():
		amount = roundi(amount * (1.0 + _mark_bonus))
	current_health -= amount
	current_health = maxi(0, current_health) # Empêche les HP négatifs

	damage_taken.emit(amount, attacker)
	if _is_player:
		PlayerState.set_hp(current_health)
	health_changed.emit(current_health, max_health)

	if current_health == 0:
		_clear_mark()
		died.emit()
		if _is_player:
			PlayerState.trigger_death()


func _clear_mark() -> void:
	_mark_bonus = 0.0
	_mark_time_left = 0.0
	set_process(false)


func _detect_player_owner() -> bool:
	if is_in_group(&"player"):
		return true
	var parent_node: Node = get_parent()
	return parent_node != null and (parent_node is PlayerController or parent_node.is_in_group(&"player"))


func _on_player_state_hp_changed(current_hp: int, max_hp: int) -> void:
	max_health = max_hp
	current_health = current_hp
