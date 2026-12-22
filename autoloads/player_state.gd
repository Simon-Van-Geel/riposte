## Global singleton managing persistent player HP, potions, and death/respawn flow.
##
## Register as an Autoload named "PlayerState" in project.godot:
##   PlayerState="*res://autoloads/player_state.gd"
extends Node

# ── Signals ──────────────────────────────────────────────
signal hp_changed(current: int, max_val: int)
signal potions_changed(current: int, max_val: int)
signal armor_upgraded(new_level: int, new_max_hp: int)
signal player_died
signal player_respawned
signal floor_unlocked(floor_index: int)

# ── Constants ────────────────────────────────────────────
const VILLAGE_SCENE_PATH: String = "res://scenes/village.tscn"
const RESPAWN_DELAY: float = 1.5
const BASE_MAX_HP: int = 100
const ARMOR_HP_PER_LEVEL: int = 25
const SceneFaderScript := preload("res://ui/scene_fader.gd")

# ── State ────────────────────────────────────────────────
var armor_level: int = 0
var max_hp: int = 100
var current_hp: int = 100

var max_potions: int = 3
var current_potions: int = 3
var potion_heal_amount: int = 40
var potion_cooldown: float = 2.0

var is_dead: bool = false
var max_unlocked_floor: int = 1

var _potion_cooldown_left: float = 0.0


# ── Lifecycle ────────────────────────────────────────────

func _process(delta: float) -> void:
	if _potion_cooldown_left > 0.0:
		_potion_cooldown_left = maxf(0.0, _potion_cooldown_left - delta)


# ── Public API ───────────────────────────────────────────

## Sets persistent HP (clamped to [0, max_hp]) and notifies listeners.
func set_hp(new_hp: int) -> void:
	current_hp = clampi(new_hp, 0, max_hp)
	hp_changed.emit(current_hp, max_hp)


## Returns the "minerai" cost required for the next armor upgrade level.
func get_armor_upgrade_cost() -> int:
	return 1 + armor_level


## Consumes "minerai" via InventoryManager to upgrade armor by +1 level (+25 max HP).
func upgrade_armor() -> bool:
	var cost: int = get_armor_upgrade_cost()
	if not InventoryManager.consume_resource(&"minerai", cost):
		var owned: int = InventoryManager.get_resource("minerai")
		print("[PlayerState] Minerai insuffisant pour Armure +%d (%d/%d requis)" % [
			armor_level + 1,
			owned,
			cost,
		])
		return false

	armor_level += 1
	apply_armor_stats()
	print("[PlayerState] Armure améliorée à +%d ! PV max : %d/%d" % [
		armor_level,
		current_hp,
		max_hp,
	])
	armor_upgraded.emit(armor_level, max_hp)
	return true


## Recalculates max_hp from armor_level, clamps current_hp, and emits hp_changed.
func apply_armor_stats() -> void:
	max_hp = BASE_MAX_HP + armor_level * ARMOR_HP_PER_LEVEL
	current_hp = mini(current_hp, max_hp)
	hp_changed.emit(current_hp, max_hp)


## Sets armor_level directly (clamped >= 0) and updates max_hp / hp_changed.
func set_armor_level(level: int) -> void:
	armor_level = maxi(0, level)
	apply_armor_stats()


## Returns [code]true[/code] if [param floor_index] is currently unlocked.
func is_floor_unlocked(floor_index: int) -> bool:
	return floor_index >= 1 and floor_index <= max_unlocked_floor


## Unlocks [param floor_index], emits [signal floor_unlocked], and returns [code]true[/code] only if newly unlocked.
func unlock_floor(floor_index: int) -> bool:
	if floor_index <= max_unlocked_floor:
		return false
	max_unlocked_floor = maxi(max_unlocked_floor, floor_index)
	floor_unlocked.emit(floor_index)
	return true


## Returns remaining potion cooldown in seconds.
func get_potion_cooldown_left() -> float:
	return _potion_cooldown_left


## Consumes 1 potion and heals the player if alive, not full HP, and off cooldown.
func use_potion() -> bool:
	if is_dead:
		return false

	if _potion_cooldown_left > 0.0:
		print("[PlayerState] Potion en recharge (%.1fs)" % _potion_cooldown_left)
		return false

	if current_potions <= 0:
		print("[PlayerState] Plus aucune potion disponible !")
		return false

	if current_hp >= max_hp:
		print("[PlayerState] PV déjà au maximum (%d/%d)." % [current_hp, max_hp])
		return false

	current_potions -= 1
	var previous_hp: int = current_hp
	current_hp = mini(current_hp + potion_heal_amount, max_hp)
	var healed: int = current_hp - previous_hp
	_potion_cooldown_left = potion_cooldown

	print("[PlayerState] Potion utilisée : +%d PV (%d/%d) — Potions : %d/%d" % [
		healed,
		current_hp,
		max_hp,
		current_potions,
		max_potions,
	])

	AudioManager.play_sfx("potion_drink")
	potions_changed.emit(current_potions, max_potions)
	hp_changed.emit(current_hp, max_hp)
	return true


## Fully restores HP and potions when resting at a fountain (or respawning).
func rest_at_fountain() -> void:
	current_hp = max_hp
	current_potions = max_potions
	_potion_cooldown_left = 0.0

	print("[PlayerState] Repos à la fontaine : PV (%d/%d) et potions (%d/%d) restaurés." % [
		current_hp,
		max_hp,
		current_potions,
		max_potions,
	])

	hp_changed.emit(current_hp, max_hp)
	potions_changed.emit(current_potions, max_potions)


## Handles player death, waits 1.5s, restores state, and respawns in the village.
func trigger_death() -> void:
	if is_dead:
		return

	is_dead = true
	current_hp = 0
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false
	SPManager.deactivate_sp()
	hp_changed.emit(current_hp, max_hp)

	print("[PlayerState] Le joueur est mort ! Retour au village dans %.1fs..." % RESPAWN_DELAY)
	player_died.emit()

	await get_tree().create_timer(RESPAWN_DELAY, true, false, true).timeout
	if not is_inside_tree():
		return

	rest_at_fountain()
	is_dead = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	player_respawned.emit()
	SceneFaderScript.change_scene(get_tree(), VILLAGE_SCENE_PATH)
