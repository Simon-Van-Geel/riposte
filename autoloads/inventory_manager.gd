## Global singleton managing player crafting resources and persistent gear progression.
##
## Register as an Autoload named "InventoryManager" in project.godot:
##   InventoryManager="*res://autoloads/inventory_manager.gd"
extends Node

# ── Signals ──────────────────────────────────────────────
signal resource_changed(resource_id: String, new_amount: int)

# ── State ────────────────────────────────────────────────
## resource_id (String) -> amount (int)
var resources: Dictionary = {
	"minerai": 0,
}

## Persisted weapon upgrade level across scene transitions (Village <-> Donjon).
var weapon_upgrade_level: int = 0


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
