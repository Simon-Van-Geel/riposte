## Bridge between [WeaponData] stats and the Player's combat loop.
##
## Add this node as a child of the Player (CharacterBody3D).
## It owns the attack Timer, exposes the active weapon's damage,
## and emits [signal weapon_changed] so UI / VFX can react.
##
## Scene tree:
##   Player (CharacterBody3D, PlayerController)
##   ├── …
##   └── WeaponManager (Node, this script)
##       └── AttackCooldownTimer  ← created automatically
class_name WeaponManager
extends Node

# ── Signals ──────────────────────────────────────────────
## Emitted whenever [method equip_weapon] swaps the active weapon.
signal weapon_changed(new_weapon: WeaponData)
## Emitted whenever [method upgrade_weapon] increases the weapon level.
signal weapon_upgraded(new_level: int, new_damage: int)

# ── Exported ─────────────────────────────────────────────
## The weapon equipped on spawn.  Leave empty for bare-fist start.
@export var starting_weapon: WeaponData

## Fallback damage when no weapon is equipped (bare fists).
@export var unarmed_damage: int = 5

## Fallback attacks per second when unarmed.
@export var unarmed_attack_speed: float = 1.0

## Bonus damage added per weapon upgrade level before SP multiplier.
@export_range(1, 500, 1) var damage_bonus_per_level: int = 5

# ── Runtime state ────────────────────────────────────────
## Currently equipped weapon resource (null = unarmed).
var current_weapon: WeaponData = null

## Persisted weapon upgrade level (backed by InventoryManager across scenes).
var upgrade_level: int:
	get:
		return InventoryManager.weapon_upgrade_level
	set(value):
		InventoryManager.weapon_upgrade_level = maxi(0, value)

## True once the cooldown timer has elapsed and the next hit can land.
var can_attack: bool = true

var _cooldown_timer: Timer


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	_cooldown_timer = Timer.new()
	_cooldown_timer.name = "AttackCooldownTimer"
	_cooldown_timer.one_shot = true
	_cooldown_timer.timeout.connect(_on_cooldown_timeout)
	add_child(_cooldown_timer)

	if InventoryManager.equipped_weapon != null:
		equip_weapon(InventoryManager.equipped_weapon)
	elif starting_weapon != null:
		equip_weapon(starting_weapon)

	if not InventoryManager.equipped_weapon_changed.is_connected(_on_inventory_weapon_changed):
		InventoryManager.equipped_weapon_changed.connect(_on_inventory_weapon_changed)
	SPManager.sp_activated.connect(_on_sp_changed)
	SPManager.sp_deactivated.connect(_on_sp_changed)


# ── Public API ───────────────────────────────────────────

## Equip [param weapon] and reconfigure the cooldown timer.
## Pass [code]null[/code] to go back to unarmed.
func equip_weapon(weapon: WeaponData) -> void:
	current_weapon = weapon
	if InventoryManager.equipped_weapon != weapon:
		InventoryManager.equip_weapon(weapon)

	# Reset the cooldown so the player can attack immediately
	# after switching weapons (feels responsive).
	_cooldown_timer.stop()
	can_attack = true

	var weapon_name: String = weapon.name if weapon != null else "Unarmed"
	print("[WeaponManager] Equipped: %s  (DPS %.1f)" % [
		weapon_name,
		get_current_dps(),
	])

	weapon_changed.emit(current_weapon)


## Returns the damage value that should be applied per hit
## (base + upgrade bonus, multiplied by active SP bonus).
func get_current_damage() -> int:
	var base: float = float(unarmed_damage)
	if current_weapon != null:
		base = current_weapon.base_damage
	var upgraded_base: float = base + float(upgrade_level * damage_bonus_per_level)
	return roundi(upgraded_base * SPManager.get_damage_multiplier())


## Dégâts d'un coup d'épée, Force comprise. L'arrondi se fait à l'impact.
func get_melee_damage() -> float:
	return get_current_damage() * PlayerState.get_melee_multiplier()


## Dégâts de base d'une compétence, Esprit compris. L'arrondi se fait à l'impact.
func get_skill_damage() -> float:
	return get_current_damage() * PlayerState.get_skill_multiplier()


## Returns the effective attacks-per-second (including Agility).
func get_current_attack_speed() -> float:
	var speed: float = current_weapon.attack_speed if current_weapon != null else unarmed_attack_speed
	return speed * PlayerState.get_attack_speed_multiplier()


## Returns the theoretical DPS of the current loadout (including upgrades & SP bonus).
func get_current_dps() -> float:
	var base: float = float(unarmed_damage)
	if current_weapon != null:
		base = current_weapon.base_damage
	var upgraded_base: float = base + float(upgrade_level * damage_bonus_per_level)
	return upgraded_base * get_current_attack_speed() * SPManager.get_damage_multiplier()


## Returns the "minerai" cost required for the next upgrade level.
func get_upgrade_cost() -> int:
	return 1 + upgrade_level


## Consumes "minerai" via InventoryManager to upgrade the weapon by +1 level.
func upgrade_weapon() -> bool:
	var cost: int = get_upgrade_cost()
	if not InventoryManager.consume_resource("minerai", cost):
		var owned: int = InventoryManager.get_resource("minerai")
		print("[WeaponManager] Minerai insuffisant pour +%d (%d/%d requis)" % [
			upgrade_level + 1,
			owned,
			cost,
		])
		return false

	upgrade_level += 1
	var new_damage: int = get_current_damage()
	print("[WeaponManager] Arme améliorée à +%d ! Nouveaux dégâts : %d (DPS : %.1f)" % [
		upgrade_level,
		new_damage,
		get_current_dps(),
	])
	weapon_upgraded.emit(upgrade_level, new_damage)
	return true


## Returns the cooldown duration (seconds) between two hits.
func get_cooldown_duration() -> float:
	var speed := get_current_attack_speed()
	if speed <= 0.0:
		return 1.0  # safety
	return 1.0 / speed


## Call this from the combat loop when a hit lands.
## Starts the cooldown timer and blocks further hits until it expires.
## [param interval_mult] stretches or shortens this hit's cooldown (combo steps).
func start_cooldown(interval_mult: float = 1.0) -> void:
	can_attack = false
	_cooldown_timer.start(get_cooldown_duration() * maxf(interval_mult, 0.01))


## Returns the time (seconds) left before the next hit can start.
func get_cooldown_remaining() -> float:
	return _cooldown_timer.time_left


# ── Internals ────────────────────────────────────────────

func _on_cooldown_timeout() -> void:
	can_attack = true


func _on_sp_changed(_sp: SPData) -> void:
	print("[WeaponManager] Nouveaux dégâts par coup : %d (DPS : %.1f)" % [
		get_current_damage(),
		get_current_dps(),
	])


func _on_inventory_weapon_changed(new_weapon: WeaponData) -> void:
	if new_weapon != current_weapon:
		equip_weapon(new_weapon)
