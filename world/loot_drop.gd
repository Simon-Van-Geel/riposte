## Collectible 3D loot drop that grants resources when the player walks into it.
class_name LootDrop
extends Area3D

# ── Inspector configuration ──────────────────────────────
@export var resource_id: String = "minerai"
@export_range(1, 999, 1) var amount: int = 1
@export var spin_speed: float = 2.2

# ── Node references ──────────────────────────────────────
@onready var _mesh: MeshInstance3D = get_node_or_null("VisualRoot/CrystalMesh") as MeshInstance3D

# ── Internal state ───────────────────────────────────────
var _collected: bool = false
var _base_y: float = 0.58
var _time: float = 0.0


func _ready() -> void:
	if _mesh != null:
		_base_y = _mesh.position.y
	body_entered.connect(_on_body_entered)

	await get_tree().physics_frame
	if _collected or not is_inside_tree():
		return
	for body: Node3D in get_overlapping_bodies():
		if body.is_in_group(&"player"):
			_collect()
			break


func _process(delta: float) -> void:
	if _mesh == null:
		return
	_time += delta
	_mesh.position.y = _base_y + sin(_time * 2.8) * 0.08
	_mesh.rotate_y(spin_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.is_in_group(&"player"):
		return
	_collect()


func _collect() -> void:
	_collected = true
	InventoryManager.add_resource(resource_id, amount)
	AudioManager.play_sfx("loot_pickup")
	print("[LootDrop] Ramassé : +%d %s (Total : %d)" % [
		amount,
		resource_id,
		InventoryManager.get_resource(resource_id),
	])
	queue_free()
