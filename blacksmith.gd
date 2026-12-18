## Blacksmith NPC allowing the player to upgrade weapon ([E]) and armor ([F]) with "minerai".
class_name BlacksmithNPC
extends StaticBody3D

const DEFAULT_IDLE_ANIM_PATH: String = "res://assets/models/players/anims/Idle_A.res"
const WEAPON_TIER_PATHS: PackedStringArray = [
	"res://data/weapons/epee_basique.tres",
	"res://data/weapons/sword_floor1_mid.tres",
	"res://data/weapons/sword_floor1_boss.tres",
	"res://data/weapons/sword_floor2_mid.tres",
	"res://data/weapons/sword_floor2_boss.tres",
]

# ── Inspector configuration ──────────────────────────────
@export var npc_name: String = "Forgeron"

@export_group("Animations")
@export var anim_idle: StringName = &"Idle_A"
@export var idle_anim_resource: Animation

# ── Node references ──────────────────────────────────────
@onready var _label_3d: Label3D = $Label3D
@onready var _interaction_zone: Area3D = $InteractionZone
@onready var _visual_root: Node3D = get_node_or_null("VisualRoot") as Node3D

# ── Internal state ───────────────────────────────────────
var _player_in_zone: bool = false
var _weapon_manager: WeaponManager = null


func _ready() -> void:
	_setup_idle_animation()
	InventoryManager.resource_changed.connect(_on_resource_changed)
	if not InventoryManager.equipped_weapon_changed.is_connected(_on_equipped_weapon_changed):
		InventoryManager.equipped_weapon_changed.connect(_on_equipped_weapon_changed)
	PlayerState.hp_changed.connect(_on_player_hp_changed)
	if not PlayerState.floor_unlocked.is_connected(_on_floor_unlocked):
		PlayerState.floor_unlocked.connect(_on_floor_unlocked)

	if _interaction_zone != null:
		_interaction_zone.body_entered.connect(_on_interaction_zone_body_entered)
		_interaction_zone.body_exited.connect(_on_interaction_zone_body_exited)

	_refresh_label()

	await get_tree().physics_frame
	if not is_inside_tree():
		return

	_resolve_weapon_manager()
	if _interaction_zone != null:
		for body: Node3D in _interaction_zone.get_overlapping_bodies():
			if body.is_in_group(&"player"):
				_player_in_zone = true
				break
	_refresh_label()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_zone:
		return

	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return

	if key_event.keycode == KEY_E or key_event.physical_keycode == KEY_E:
		_interact()
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_F or key_event.physical_keycode == KEY_F:
		_upgrade_armor()
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_G or key_event.physical_keycode == KEY_G:
		_buy_next_weapon()
		get_viewport().set_input_as_handled()


func _interact() -> void:
	_resolve_weapon_manager()
	if _weapon_manager == null:
		push_warning("[%s] Aucun WeaponManager trouvé sur le joueur." % npc_name)
		return

	if _weapon_manager.upgrade_weapon():
		AudioManager.play_sfx("forge_upgrade")
		SaveManager.save_game()
	_refresh_label()


func _upgrade_armor() -> void:
	if PlayerState.upgrade_armor():
		AudioManager.play_sfx("forge_upgrade")
		SaveManager.save_game()
	_refresh_label()


func _buy_next_weapon() -> void:
	_resolve_weapon_manager()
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

	if _weapon_manager != null and is_instance_valid(_weapon_manager):
		_weapon_manager.equip_weapon(next_weapon)
	else:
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


func _get_active_weapon() -> WeaponData:
	var active_weapon: WeaponData = InventoryManager.equipped_weapon
	if active_weapon == null and _weapon_manager != null and is_instance_valid(_weapon_manager):
		active_weapon = _weapon_manager.current_weapon
	return active_weapon


func _get_available_weapons() -> Array[WeaponData]:
	var available: Array[WeaponData] = []
	var active_weapon: WeaponData = _get_active_weapon()
	var active_path: String = active_weapon.resource_path if active_weapon != null else ""

	for weapon_path: String in WEAPON_TIER_PATHS:
		if not ResourceLoader.exists(weapon_path):
			continue
		var weapon: WeaponData = load(weapon_path) as WeaponData
		if weapon == null:
			continue
		var is_owned: bool = (not active_path.is_empty() and weapon.resource_path == active_path)
		if is_owned or PlayerState.is_floor_unlocked(maxi(1, weapon.required_floor)):
			available.append(weapon)

	available.sort_custom(func(a: WeaponData, b: WeaponData) -> bool:
		if a.sp_cost == b.sp_cost:
			return a.base_damage < b.base_damage
		return a.sp_cost < b.sp_cost
	)
	return available


func _get_current_weapon_tier_index(weapons: Array[WeaponData] = []) -> int:
	if weapons.is_empty():
		return -1
	var active_weapon: WeaponData = _get_active_weapon()
	if active_weapon == null:
		return 0

	var active_path: String = active_weapon.resource_path
	for i: int in range(weapons.size()):
		if weapons[i].resource_path == active_path:
			return i
	return 0


func _get_next_weapon_tier() -> WeaponData:
	var available: Array[WeaponData] = _get_available_weapons()
	var current_index: int = _get_current_weapon_tier_index(available)
	if current_index < 0:
		return null
	var next_index: int = current_index + 1
	if next_index >= available.size():
		return null
	return available[next_index]


func _resolve_weapon_manager() -> void:
	if _weapon_manager != null and is_instance_valid(_weapon_manager):
		return

	var player: Node = get_tree().get_first_node_in_group(&"player")
	if player == null:
		return

	for child: Node in player.get_children():
		if child is WeaponManager:
			_weapon_manager = child as WeaponManager
			return


func _on_interaction_zone_body_entered(body: Node3D) -> void:
	if not body.is_in_group(&"player"):
		return
	_player_in_zone = true
	_resolve_weapon_manager()
	_refresh_label()


func _on_interaction_zone_body_exited(body: Node3D) -> void:
	if not body.is_in_group(&"player"):
		return
	_player_in_zone = false
	_refresh_label()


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
	if _label_3d == null:
		return

	var weapon_level: int = InventoryManager.weapon_upgrade_level
	var weapon_cost: int = 1 + weapon_level
	if _weapon_manager != null and is_instance_valid(_weapon_manager):
		weapon_level = _weapon_manager.upgrade_level
		weapon_cost = _weapon_manager.get_upgrade_cost()

	var armor_level: int = PlayerState.armor_level
	var armor_cost: int = PlayerState.get_armor_upgrade_cost()
	var ore: int = InventoryManager.get_resource("minerai")
	var gold: int = InventoryManager.get_gold()
	var available: Array[WeaponData] = _get_available_weapons()
	var current_index: int = _get_current_weapon_tier_index(available)
	var next_weapon: WeaponData = null
	if current_index >= 0 and current_index + 1 < available.size():
		next_weapon = available[current_index + 1]
	var next_tier_num: int = current_index + 2

	if _player_in_zone:
		var weapon_shop_line: String = "\nArme Palier max atteinte"
		if next_weapon != null:
			weapon_shop_line = "\n[G] Acheter Palier %d (%.1f DMG) : %d or" % [
				next_tier_num,
				next_weapon.base_damage,
				next_weapon.sp_cost,
			]
		_label_3d.text = "%s (%d minerai | %d or)\n[E] Arme (+%d) : %d minerai(s)\n[F] Armure (+%d, %d PV) : %d minerai(s)%s" % [
			npc_name,
			ore,
			gold,
			weapon_level,
			weapon_cost,
			armor_level,
			PlayerState.max_hp,
			armor_cost,
			weapon_shop_line,
		]
	else:
		_label_3d.text = "%s\nArme +%d | Armure +%d" % [npc_name, weapon_level, armor_level]


func _setup_idle_animation() -> void:
	if _visual_root == null or anim_idle.is_empty():
		return

	var anim_player: AnimationPlayer = _visual_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player == null:
		var model_node: Node = _visual_root.get_node_or_null("Model")
		if model_node == null:
			return
		anim_player = AnimationPlayer.new()
		anim_player.name = "AnimationPlayer"
		model_node.add_child(anim_player)

	if not anim_player.has_animation(anim_idle):
		var source_anim: Animation = idle_anim_resource
		if source_anim == null and ResourceLoader.exists(DEFAULT_IDLE_ANIM_PATH):
			source_anim = load(DEFAULT_IDLE_ANIM_PATH) as Animation
		if source_anim == null:
			return

		var anim_copy: Animation = source_anim.duplicate() as Animation
		anim_copy.loop_mode = Animation.LOOP_LINEAR
		var lib: AnimationLibrary = _get_or_create_global_library(anim_player)
		if lib.has_animation(anim_idle):
			lib.remove_animation(anim_idle)
		lib.add_animation(anim_idle, anim_copy)
	else:
		var existing: Animation = anim_player.get_animation(anim_idle)
		if existing != null and existing.loop_mode != Animation.LOOP_LINEAR:
			var anim_copy: Animation = existing.duplicate() as Animation
			anim_copy.loop_mode = Animation.LOOP_LINEAR
			var lib: AnimationLibrary = _get_or_create_global_library(anim_player)
			if lib.has_animation(anim_idle):
				lib.remove_animation(anim_idle)
			lib.add_animation(anim_idle, anim_copy)

	anim_player.play(anim_idle)
	var anim: Animation = anim_player.get_animation(anim_idle)
	if anim != null and anim.length > 0.0:
		anim_player.seek(randf() * anim.length, true)


func _get_or_create_global_library(anim_player: AnimationPlayer) -> AnimationLibrary:
	if anim_player.has_animation_library(&""):
		return anim_player.get_animation_library(&"")
	var lib := AnimationLibrary.new()
	anim_player.add_animation_library(&"", lib)
	return lib
