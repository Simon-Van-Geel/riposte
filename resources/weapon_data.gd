## Data model for a weapon in the Action-RPG.
##
## Stores base stats exposed in the Inspector and provides
## helper methods for derived values (DPS, unlock checks…).
## Usage: create .tres files via the Inspector by choosing
## "New Resource → WeaponData".
class_name WeaponData
extends Resource

# ── Identity ─────────────────────────────────────────────
## Display name shown in the HUD / shop UI.
@export var name: StringName = &""

## Optional icon for inventory / shop slots.
@export var icon: Texture2D

## Short lore or tooltip text.
@export_multiline var description: String = ""

## Tint applied to the sword held by the player.
@export var blade_color: Color = Color.WHITE

# ── Combat stats ─────────────────────────────────────────
## Raw damage dealt per hit (before any modifier).
@export_range(0.0, 9999.0, 0.5, "suffix:dmg") var base_damage: float = 10.0

## Hits per second (1.0 = one hit every second).
@export_range(0.01, 20.0, 0.01, "suffix:hits/s") var attack_speed: float = 1.0

# ── Progression / Economy ────────────────────────────────
## SP cost to purchase or craft this weapon in the hub shop.
@export_range(0, 99999, 1, "suffix:SP") var sp_cost: int = 0

## Dungeon floor the player must have unlocked to access this weapon.
## 1 = available from the start (Floor 1).
@export_range(1, 100, 1, "suffix:F") var required_floor: int = 1


# ── Derived helpers ──────────────────────────────────────

## Returns the theoretical damage per second (base_damage × attack_speed).
func get_dps() -> float:
	return base_damage * attack_speed


## Returns [code]true[/code] when the player has reached [param cleared_floor]
## and owns enough SP ([param current_sp]) to buy this weapon.
func is_available(cleared_floor: int, current_sp: int) -> bool:
	return cleared_floor >= required_floor and current_sp >= sp_cost
