## Data model for an active Specialist skill (Godot 4.3+).
##
## Create .tres assets via Inspector → New Resource → SkillData.
class_name SkillData
extends Resource

## À compléter par la fin : les ressources enregistrent le numéro.
enum SkillType { SPIN, DASH, PROJECTILE, TELEPORT, SHADOW_STEP, MARK, RIPOSTE, EXECUTION, SHIELD_BASH, SHIELD_THROW, SHIELD_PIERCE, GROUND_FRENZY, GROUND_SLIDE, SHIELD_ANVIL, HOSTAGE, HARPOON }

# ── Identity ─────────────────────────────────────────────
## Unique identifier for this skill.
@export var skill_id: String = ""

## Display name shown on the HUD skill bar.
@export var skill_name: String = ""

## Behavior executed when the skill is cast.
@export var skill_type: SkillType = SkillType.SPIN

# ── Variantes ────────────────────────────────────────────
## Distingue les versions d'une même compétence. Elles ont le même [member skill_id], donc la même recharge.
@export var variant_id: String = ""

## Effet en une phrase, montré au moment de choisir.
@export_multiline var description: String = ""

# ── Balance / Stats ──────────────────────────────────────
## Time in seconds before this skill can be used again.
@export_range(0.1, 120.0, 0.1, "suffix:s") var cooldown: float = 5.0

## Multiplier applied on top of WeaponManager damage. Pour SPIN : à chaque coup.
@export_range(0.0, 20.0, 0.1, "suffix:x") var damage_multiplier: float = 2.0

## Horizontal hit radius in meters (SPIN, DASH, TELEPORT).
## Pour RIPOSTE : au-delà, le contre-coup part comme un projectile.
## Pour SHIELD_THROW : portée d'un rebond.
@export_range(0.5, 30.0, 0.25, "suffix:m") var radius: float = 4.0

## Travel distance in meters (DASH, TELEPORT), or targeting range (SHADOW_STEP, MARK, EXECUTION, SHIELD_BASH, SHIELD_THROW, SHIELD_PIERCE, HARPOON).
@export_range(0.5, 30.0, 0.25, "suffix:m") var dash_distance: float = 5.0

## Flight speed in m/s (PROJECTILE, RIPOSTE, SHIELD_THROW, HARPOON).
@export_range(1.0, 60.0, 0.5, "suffix:m/s") var projectile_speed: float = 18.0

## Part de dégâts en plus reçue par la cible (MARK, SHIELD_BASH, SHIELD_PIERCE) : 0,3 = +30 %.
@export_range(0.0, 5.0, 0.05) var mark_bonus: float = 0.3

## Durée de la Marque sur la cible (MARK, SHIELD_BASH, SHIELD_PIERCE).
@export_range(0.1, 60.0, 0.1, "suffix:s") var mark_duration: float = 5.0

## Durée de la rotation (SPIN).
@export_range(0.1, 10.0, 0.1, "suffix:s") var spin_duration: float = 2.0

## Temps entre deux coups, qui est aussi la durée d'un tour (SPIN).
@export_range(0.1, 2.0, 0.05, "suffix:s") var spin_interval: float = 0.4

## Durée de la garde si aucun coup ne vient (RIPOSTE).
@export_range(0.1, 5.0, 0.05, "suffix:s") var guard_duration: float = 1.0

## Protection après un coup bloqué, le temps du contre-coup (RIPOSTE).
@export_range(0.0, 2.0, 0.05, "suffix:s") var guard_protection: float = 0.3

## Temps à terre d'un ennemi riposté (RIPOSTE), repoussé (HOSTAGE) ou tiré (HARPOON), avant sa résistance. 0 : il ne tombe pas.
@export_range(0.0, 10.0, 0.1, "suffix:s") var knockdown_duration: float = 0.0

## Les ennemis à cette distance de celui qui est riposté tombent aussi (RIPOSTE). 0 : lui seul.
@export_range(0.0, 20.0, 0.25, "suffix:m") var wave_radius: float = 0.0

## Temps à terre des ennemis pris dans cette onde, avant leur résistance (RIPOSTE).
@export_range(0.0, 10.0, 0.1, "suffix:s") var wave_knockdown_duration: float = 0.0

## Remplace [member damage_multiplier] sur un ennemi à terre (EXECUTION).
@export_range(0.0, 20.0, 0.1, "suffix:x") var grounded_multiplier: float = 4.0

## Tuer un ennemi à terre recharge aussitôt la compétence (EXECUTION).
@export var recharges_on_grounded_kill: bool = false

## Rebonds après le premier ennemi touché (SHIELD_THROW).
@export_range(0, 20) var bounce_count: int = 3

## Temps où le bouclier attend au bout de son vol d'être rappelé, avant de revenir seul (SHIELD_THROW).
## 0 : il revient aussitôt, sans blesser personne.
@export_range(0.0, 30.0, 0.5, "suffix:s") var recall_wait: float = 0.0

## Le bouclier rappelé touche les ennemis à cette distance de lui (SHIELD_THROW).
@export_range(0.0, 5.0, 0.1, "suffix:m") var recall_radius: float = 0.0

## Longueur maximale du bond à travers les ennemis (SHIELD_PIERCE).
@export_range(0.0, 30.0, 0.25, "suffix:m") var pierce_distance: float = 0.0

## Le bond touche les ennemis à cette distance de sa ligne (SHIELD_PIERCE).
@export_range(0.0, 5.0, 0.1, "suffix:m") var pierce_radius: float = 0.0

## Temps entre deux coups sur l'ennemi à terre (GROUND_FRENZY).
@export_range(0.1, 2.0, 0.05, "suffix:s") var frenzy_interval: float = 0.3

## Coup final en sautant à temps, multiplié par le nombre de coups déjà donnés (GROUND_FRENZY).
@export_range(0.0, 5.0, 0.05, "suffix:x") var frenzy_final_multiplier: float = 0.6

## Vitesse de départ de l'ennemi qui glisse (GROUND_SLIDE), ou vitesse à laquelle il est tiré (HARPOON).
@export_range(0.0, 60.0, 0.5, "suffix:m/s") var slide_speed: float = 18.0

## Dégâts de chaque ennemi percuté (GROUND_SLIDE, HARPOON).
@export_range(0.0, 20.0, 0.1, "suffix:x") var slide_impact_multiplier: float = 1.5

## Temps avant que le bouclier retombe (SHIELD_ANVIL).
@export_range(0.5, 10.0, 0.1, "suffix:s") var fall_delay: float = 3.0

## Temps avant que l'ennemi tenu se libère (HOSTAGE).
@export_range(0.5, 20.0, 0.1, "suffix:s") var hold_duration: float = 4.0

## Largeur de la zone protégée par l'ennemi tenu, devant le joueur (HOSTAGE).
@export_range(10.0, 360.0, 5.0, "suffix:°") var hold_arc: float = 150.0

## Dégâts ajoutés à la poussée finale par chaque coup que l'ennemi tenu a pris (HOSTAGE).
@export_range(0.0, 5.0, 0.05, "suffix:x") var hostage_blow_bonus: float = 0.5

## Au-delà, un coup pris ne renforce plus la poussée (HOSTAGE).
@export_range(1, 30) var hostage_max_blows: int = 8

## Temps où l'ennemi accroché reste cloué au sol, avant de se relever (HARPOON).
@export_range(0.5, 20.0, 0.1, "suffix:s") var hook_duration: float = 3.0
