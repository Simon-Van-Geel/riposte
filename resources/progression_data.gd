## Réglages de l'expérience, des niveaux et des statistiques du joueur.
class_name ProgressionData
extends Resource

const STATS: Array[StringName] = [&"strength", &"vitality", &"spirit", &"agility"]

@export_group("Niveaux")
@export_range(2, 100, 1) var max_level: int = 20
## Expérience pour passer du niveau N au suivant : cette valeur × N.
@export_range(1, 10000, 5) var xp_per_level: int = 100
@export_range(1, 20, 1) var points_per_level: int = 3

@export_group("Effet d'un point")
## Bonus de dégâts des coups d'épée.
@export_range(0.0, 0.5, 0.005) var strength_melee_bonus: float = 0.02
@export_range(0, 100, 1, "suffix:PV") var vitality_hp: int = 5
## Bonus de dégâts des compétences.
@export_range(0.0, 0.5, 0.005) var spirit_skill_bonus: float = 0.02
## Bonus de vitesse d'attaque et de recharge des compétences.
@export_range(0.0, 0.5, 0.005) var agility_speed_bonus: float = 0.01


func get_xp_to_next(level: int) -> int:
	return xp_per_level * maxi(1, level)


## Points gagnés en tout depuis le niveau 1.
func get_total_points(level: int) -> int:
	return points_per_level * (maxi(1, level) - 1)
