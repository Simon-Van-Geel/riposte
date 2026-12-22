## Décrit un coup de l'enchaînement du joueur.
##
## La vitesse de l'animation est calculée pour que l'impact visuel
## ([member anim_hit_time]) tombe au moment des dégâts ([member hit_delay]).
class_name AttackStep
extends Resource

const MIN_ATTACK_SPEED: float = 0.01

@export_group("Animation")
@export var animation: StringName = &""
## Instant de l'impact dans l'animation, à vitesse normale.
@export_range(0.0, 5.0, 0.01, "suffix:s") var anim_hit_time: float = 0.0
## Délai avant les dégâts, pour une arme à 1 coup par seconde.
@export_range(0.0, 2.0, 0.01, "suffix:s") var hit_delay: float = 0.0

@export_group("Effets")
@export_range(0.0, 10.0, 0.05) var damage_mult: float = 1.0
## Multiplie le délai avant le coup suivant.
@export_range(0.1, 10.0, 0.05) var interval_mult: float = 1.0
@export_range(0.0, 10.0, 0.05) var knockback_mult: float = 1.0
@export_range(0.0, 1.0, 0.05) var shake: float = 0.4
@export_range(0.0, 0.1, 0.005, "suffix:s") var hitstop: float = 0.04
## Affiche les dégâts comme un coup lourd.
@export var is_heavy: bool = false


func get_hit_delay(attack_speed: float) -> float:
	return hit_delay / maxf(attack_speed, MIN_ATTACK_SPEED)


func get_anim_speed(attack_speed: float) -> float:
	var delay: float = get_hit_delay(attack_speed)
	return anim_hit_time / delay if delay > 0.0 and anim_hit_time > 0.0 else 1.0
