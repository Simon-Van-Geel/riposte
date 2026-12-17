## Global singleton managing player crafting resources and persistent gear progression.
##
## Register as an Autoload named "InventoryManager" in project.godot:
##   InventoryManager="*res://autoloads/inventory_manager.gd"
extends Node

# ── Signals ──────────────────────────────────────────────
signal resource_changed(resource_id: String, new_amount: int)
signal equipped_weapon_changed(new_weapon: WeaponData)

# ── State ────────────────────────────────────────────────
## resource_id (String) -> amount (int)
var resources: Dictionary = {
	"minerai": 0,
	"gold": 0,
}

## Persisted weapon upgrade level across scene transitions (Village <-> Donjon).
var weapon_upgrade_level: int = 0

## Persisted equipped weapon resource across scene transitions (Village <-> Donjon).
var equipped_weapon: WeaponData = null


# ── Public API ───────────────────────────────────────────

## Adds [param amount] of [param id] to the inventory and emits [signal resource_changed].
func add_resource(id: String, amount: int) -> void:
	if id.is_empty() or amount <= 0:
		return

	var current: int = get_resource(id)
	var updated: int = current + amount
	resources[id] = updated
	resource_changed.emit(id, updated)


## Returns the owned amount for [param id] (0 if unknown).
func get_resource(id: String) -> int:
	if resources.has(id):
		return resources[id] as int
	return 0


## Consumes [param amount] of [param id] if enough is owned; returns true on success.
func consume_resource(id: String, amount: int) -> bool:
	if id.is_empty() or amount <= 0:
		return false

	var current: int = get_resource(id)
	if current < amount:
		return false

	var updated: int = current - amount
	resources[id] = updated
	resource_changed.emit(id, updated)
	return true


## Adds [param amount] gold to the inventory.
func add_gold(amount: int) -> void:
	add_resource("gold", amount)


## Returns the owned gold amount.
func get_gold() -> int:
	return get_resource("gold")


## Consumes [param amount] gold if enough is owned; returns true on success.
func consume_gold(amount: int) -> bool:
	return consume_resource("gold", amount)


## Persists [param weapon] as the currently equipped weapon and notifies listeners.
func equip_weapon(weapon: WeaponData) -> void:
	equipped_weapon = weapon
	equipped_weapon_changed.emit(weapon)


## Returns the currently persisted [WeaponData] (or [code]null[/code]).
func get_equipped_weapon() -> WeaponData:
	return equipped_weapon
