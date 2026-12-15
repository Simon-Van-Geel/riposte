## Blacksmith NPC allowing the player to upgrade weapon ([E]) and armor ([F]) with "minerai".
class_name BlacksmithNPC
extends StaticBody3D

# ── Inspector configuration ──────────────────────────────
@export var npc_name: String = "Forgeron"

# ── Node references ──────────────────────────────────────
@onready var _label_3d: Label3D = $Label3D
@onready var _interaction_zone: Area3D = $InteractionZone

# ── Internal state ───────────────────────────────────────
var _player_in_zone: bool = false
var _weapon_manager: WeaponManager = null


func _ready() -> void:
	InventoryManager.resource_changed.connect(_on_resource_changed)
	PlayerState.hp_changed.connect(_on_player_hp_changed)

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
	if resource_id == "minerai":
		_refresh_label()


func _on_player_hp_changed(_current: int, _max_val: int) -> void:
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

	if _player_in_zone:
		_label_3d.text = "%s (%d minerai)\n[E] Arme (+%d) : %d minerai(s)\n[F] Armure (+%d, %d PV) : %d minerai(s)" % [
			npc_name,
			ore,
			weapon_level,
			weapon_cost,
			armor_level,
			PlayerState.max_hp,
			armor_cost,
		]
	else:
		_label_3d.text = "%s\nArme +%d | Armure +%d" % [npc_name, weapon_level, armor_level]
