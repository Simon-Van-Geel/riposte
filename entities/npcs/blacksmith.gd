## Blacksmith NPC allowing the player to upgrade weapon ([E]) and armor ([F]) with "minerai".
class_name BlacksmithNPC
extends BaseNPC

const WEAPON_TIER_PATHS: PackedStringArray = [
	"res://data/weapons/epee_basique.tres",
	"res://data/weapons/sword_floor1_mid.tres",
	"res://data/weapons/sword_floor1_boss.tres",
	"res://data/weapons/sword_floor2_mid.tres",
	"res://data/weapons/sword_floor2_boss.tres",
]


func _ready() -> void:
	super()
	_key_actions = {KEY_E: _upgrade_weapon, KEY_F: _upgrade_armor, KEY_G: _buy_next_weapon}
	InventoryManager.resource_changed.connect(_on_resource_changed)
	InventoryManager.equipped_weapon_changed.connect(_on_equipped_weapon_changed)
	PlayerState.hp_changed.connect(_on_player_hp_changed)
	PlayerState.floor_unlocked.connect(_on_floor_unlocked)


func _upgrade_weapon() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as PlayerController
	if player.weapon_manager.upgrade_weapon():
		AudioManager.play_sfx("forge_upgrade")
		SaveManager.save_game()
	_refresh_label()


func _upgrade_armor() -> void:
	if PlayerState.upgrade_armor():
		AudioManager.play_sfx("forge_upgrade")
		SaveManager.save_game()
	_refresh_label()


func _buy_next_weapon() -> void:
	var next_weapon: WeaponData = _get_next_weapon_tier()
	if next_weapon == null:
		print("[%s] Tu possèdes déjà l'arme de palier maximal !" % npc_name)
		_refresh_label()
		return

	var cost: int = maxi(0, next_weapon.sp_cost)
	if cost > 0 and not InventoryManager.consume_gold(cost):
		var owned_gold: int = InventoryManager.get_gold()
		print("[%s] Or insuffisant pour %s (%d/%d or)" % [
			npc_name,
			next_weapon.name,
			owned_gold,
			cost,
		])
		_refresh_label()
		return

	InventoryManager.equip_weapon(next_weapon)
	AudioManager.play_sfx("forge_upgrade")
	SaveManager.save_game()
	print("[%s] Nouvelle arme forgée : %s (%.1f DMG) pour %d or !" % [
		npc_name,
		next_weapon.name,
		next_weapon.base_damage,
		cost,
	])
	_refresh_label()


## Armes déjà permises par les étages débloqués, de la moins chère à la plus chère.
func _get_available_weapons() -> Array[WeaponData]:
	var available: Array[WeaponData] = []
	for weapon_path: String in WEAPON_TIER_PATHS:
		var weapon: WeaponData = load(weapon_path) as WeaponData
		if weapon == InventoryManager.equipped_weapon or PlayerState.is_floor_unlocked(weapon.required_floor):
			available.append(weapon)

	available.sort_custom(func(a: WeaponData, b: WeaponData) -> bool:
		if a.sp_cost == b.sp_cost:
			return a.base_damage < b.base_damage
		return a.sp_cost < b.sp_cost
	)
	return available


## Place de l'arme équipée dans [param weapons]. Une arme inconnue compte comme la première.
func _get_current_weapon_tier_index(weapons: Array[WeaponData]) -> int:
	return maxi(0, weapons.find(InventoryManager.equipped_weapon))


func _get_next_weapon_tier() -> WeaponData:
	var available: Array[WeaponData] = _get_available_weapons()
	var next_index: int = _get_current_weapon_tier_index(available) + 1
	return available[next_index] if next_index < available.size() else null


func _on_resource_changed(resource_id: String, _new_amount: int) -> void:
	if resource_id == "minerai" or resource_id == "gold":
		_refresh_label()


func _on_equipped_weapon_changed(_new_weapon: WeaponData) -> void:
	_refresh_label()


func _on_player_hp_changed(_current: int, _max_val: int) -> void:
	_refresh_label()


func _on_floor_unlocked(_floor_index: int) -> void:
	_refresh_label()


func _refresh_label() -> void:
	var weapon_level: int = InventoryManager.weapon_upgrade_level
	var armor_level: int = PlayerState.armor_level
	if _player_in_zone:
		var next_weapon: WeaponData = _get_next_weapon_tier()
		var weapon_shop_line: String = "\nArme Palier max atteinte"
		if next_weapon != null:
			weapon_shop_line = "\n[G] Acheter Palier %d (%.1f DMG) : %d or" % [
				_get_available_weapons().find(next_weapon) + 1,
				next_weapon.base_damage,
				next_weapon.sp_cost,
			]
		_label_3d.text = "%s (%d minerai | %d or)\n[E] Arme (+%d) : %d minerai(s)\n[F] Armure (+%d, %d PV) : %d minerai(s)%s" % [
			npc_name,
			InventoryManager.get_resource("minerai"),
			InventoryManager.get_gold(),
			weapon_level,
			weapon_level + 1,
			armor_level,
			PlayerState.max_hp,
			PlayerState.get_armor_upgrade_cost(),
			weapon_shop_line,
		]
	else:
		_label_3d.text = "%s\nArme +%d | Armure +%d" % [npc_name, weapon_level, armor_level]
