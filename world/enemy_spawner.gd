## Reusable enemy spawner with automatic timed respawn.
class_name EnemySpawner
extends Node3D

# ── Inspector configuration ──────────────────────────────
@export var enemy_scene: PackedScene
@export_range(0.5, 300.0, 0.5, "suffix:s") var respawn_delay: float = 8.0
@export var auto_spawn_on_ready: bool = true
@export_range(0.0, 20.0, 0.25, "suffix:m") var spawn_radius: float = 1.0

# ── Internal state ───────────────────────────────────────
var _current_enemy: Node = null


func _ready() -> void:
	if auto_spawn_on_ready:
		spawn_enemy()


## Instantiates [member enemy_scene] into the spawner's parent and schedules respawn on exit.
func spawn_enemy() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return

	if is_instance_valid(_current_enemy):
		return

	if enemy_scene == null:
		push_warning("[EnemySpawner] Aucune enemy_scene assignée sur '%s'." % name)
		return

	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var enemy: Node = enemy_scene.instantiate()

	if enemy is Node3D:
		var offset := Vector3.ZERO
		if spawn_radius > 0.0:
			var angle: float = randf() * TAU
			var dist: float = sqrt(randf()) * spawn_radius
			offset = Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)

		var world_pos: Vector3 = global_position + offset
		var enemy_3d := enemy as Node3D
		if parent_node is Node3D:
			enemy_3d.position = (parent_node as Node3D).to_local(world_pos)
		else:
			enemy_3d.position = world_pos

	_current_enemy = enemy
	enemy.tree_exited.connect(_on_enemy_exited, CONNECT_ONE_SHOT)
	parent_node.call_deferred(&"add_child", enemy)


func _on_enemy_exited() -> void:
	_current_enemy = null
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_schedule_respawn()


func _schedule_respawn() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return

	await tree.create_timer(respawn_delay).timeout
	if not is_inside_tree() or is_queued_for_deletion():
		return
	spawn_enemy()
