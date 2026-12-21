## Reusable healing fountain that restores player HP and potions on [E].
class_name HealingFountain
extends StaticBody3D

# ── Inspector configuration ──────────────────────────────
@export var fountain_name: String = "Fontaine de Soin"

# ── Node references ──────────────────────────────────────
@onready var _label_3d: Label3D = $Label3D
@onready var _interaction_zone: Area3D = $InteractionZone
@onready var _crystal_mesh: MeshInstance3D = get_node_or_null("VisualRoot/CrystalMesh") as MeshInstance3D

# ── Internal state ───────────────────────────────────────
var _player_in_zone: bool = false
var _crystal_base_y: float = 1.38
var _time: float = 0.0


func _ready() -> void:
	if _crystal_mesh != null:
		_crystal_base_y = _crystal_mesh.position.y

	if _interaction_zone != null:
		_interaction_zone.body_entered.connect(_on_interaction_zone_body_entered)
		_interaction_zone.body_exited.connect(_on_interaction_zone_body_exited)

	_refresh_label()

	await get_tree().physics_frame
	if not is_inside_tree():
		return
	if _interaction_zone != null:
		for body: Node3D in _interaction_zone.get_overlapping_bodies():
			if body.is_in_group(&"player"):
				_player_in_zone = true
				_refresh_label()
				break


func _process(delta: float) -> void:
	if _crystal_mesh == null:
		return
	_time += delta
	_crystal_mesh.position.y = _crystal_base_y + sin(_time * 2.5) * 0.09
	_crystal_mesh.rotate_y(0.85 * delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_zone or PlayerState.is_dead:
		return

	var key_event := event as InputEventKey
	if key_event != null \
			and key_event.pressed \
			and not key_event.echo \
			and (key_event.keycode == KEY_E or key_event.physical_keycode == KEY_E):
		PlayerState.rest_at_fountain()
		AudioManager.play_sfx("fountain_heal")
		SaveManager.save_game()
		get_viewport().set_input_as_handled()


func _on_interaction_zone_body_entered(body: Node3D) -> void:
	if not body.is_in_group(&"player"):
		return
	_player_in_zone = true
	_refresh_label()


func _on_interaction_zone_body_exited(body: Node3D) -> void:
	if not body.is_in_group(&"player"):
		return
	_player_in_zone = false
	_refresh_label()


func _refresh_label() -> void:
	if _label_3d == null:
		return
	_label_3d.text = "%s\n[E] Se reposer" % fountain_name if _player_in_zone else fountain_name
