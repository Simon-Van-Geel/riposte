## Centralized registry of every weapon in the game.
##
## Holds an exported array of [WeaponData] resources and exposes
## query helpers used by the shop UI, loot tables, and unlock screens.
## Create a single .tres file (e.g. res://data/weapon_database.tres),
## populate it in the Inspector, then reference it from an Autoload.
class_name WeaponDatabase
extends Resource

# ── Data ─────────────────────────────────────────────────
## Master list of all weapons.  Drag-and-drop .tres files here
## in the Inspector to populate the catalogue.
@export var weapons: Array[WeaponData] = []


# ── Queries ──────────────────────────────────────────────

## Returns every weapon whose [member WeaponData.required_floor]
## is ≤ [param current_floor].
func get_weapons_for_floor(current_floor: int) -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	for weapon: WeaponData in weapons:
		if weapon.required_floor <= current_floor:
			result.append(weapon)
	return result


## Returns weapons the player can both unlock AND afford right now,
## delegating the check to [method WeaponData.is_available].
func get_affordable_weapons(current_sp: int, current_floor: int) -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	for weapon: WeaponData in weapons:
		if weapon.is_available(current_floor, current_sp):
			result.append(weapon)
	return result


## Returns a single [WeaponData] matching [param weapon_name],
## or [code]null[/code] if not found.
func find_by_name(weapon_name: StringName) -> WeaponData:
	for weapon: WeaponData in weapons:
		if weapon.name == weapon_name:
			return weapon
	return null


## Returns all weapons sorted by DPS (ascending).
## The original array is left untouched.
func get_sorted_by_dps() -> Array[WeaponData]:
	var copy: Array[WeaponData] = weapons.duplicate()
	copy.sort_custom(_compare_dps)
	return copy


static func _compare_dps(a: WeaponData, b: WeaponData) -> bool:
	return a.get_dps() < b.get_dps()
