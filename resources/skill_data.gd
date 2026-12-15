## Data model for an active Specialist skill (Godot 4.3+).
##
## Create .tres assets via Inspector → New Resource → SkillData.
class_name SkillData
extends Resource

enum SkillType { AOE, DASH, PROJECTILE, TELEPORT }

# ── Identity ─────────────────────────────────────────────
## Unique identifier for this skill.
@export var skill_id: String = ""

## Display name shown on the HUD skill bar.
@export var skill_name: String = ""

## Behavior executed when the skill is cast.
@export var skill_type: SkillType = SkillType.AOE

# ── Balance / Stats ──────────────────────────────────────
## Time in seconds before this skill can be used again.
@export_range(0.1, 120.0, 0.1, "suffix:s") var cooldown: float = 5.0

## Multiplier applied on top of WeaponManager damage (used by AOE skills).
@export_range(0.0, 20.0, 0.1, "suffix:x") var damage_multiplier: float = 2.0

## Horizontal hit radius in meters (used by AOE skills).
@export_range(0.5, 30.0, 0.25, "suffix:m") var radius: float = 4.0

## Travel distance in meters (used by DASH and TELEPORT skills).
@export_range(0.5, 30.0, 0.25, "suffix:m") var dash_distance: float = 5.0

## Flight speed in m/s (used by PROJECTILE skills).
@export_range(1.0, 60.0, 0.5, "suffix:m/s") var projectile_speed: float = 18.0
