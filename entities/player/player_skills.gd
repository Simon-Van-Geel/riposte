## Compétences du joueur : emplacements, recharges et visée.
##
## L'effet de chaque compétence est dans une [SkillAction] de `combat/skills/`.
class_name PlayerSkills
extends Node

signal skill_used(slot_index: int, cooldown: float)

## Effet de chaque type de compétence.
const ACTIONS: Dictionary[SkillData.SkillType, GDScript] = {
	SkillData.SkillType.AOE: preload("res://combat/skills/aoe_skill.gd"),
	SkillData.SkillType.DASH: preload("res://combat/skills/dash_skill.gd"),
	SkillData.SkillType.PROJECTILE: preload("res://combat/skills/projectile_skill.gd"),
	SkillData.SkillType.TELEPORT: preload("res://combat/skills/teleport_skill.gd"),
	SkillData.SkillType.SHADOW_STEP: preload("res://combat/skills/shadow_step_skill.gd"),
	SkillData.SkillType.MARK: preload("res://combat/skills/mark_skill.gd"),
}

## Un ennemi à cette distance du curseur compte comme visé.
@export var aim_radius: float = 1.5
@export var knockback_force: float = 8.5
@export var hit_shake: float = 0.40
@export var hitstop_duration: float = 0.055

@export_group("Pas de l'ombre")
## Geste joué à partir de l'impact.
@export var shadow_step_attack: AttackStep
## Temps avant le coup suivant, en part du délai de l'arme : laisse voir le geste.
@export var shadow_step_recovery: float = 0.5

@onready var player: PlayerController = get_parent() as PlayerController

## skill_id -> temps de recharge restant.
var _cooldowns: Dictionary[String, float] = {}
## Compétence qui dure, comme la Charge.
var _active: SkillAction = null


func _physics_process(delta: float) -> void:
	for skill_id: String in _cooldowns.keys():
		_cooldowns[skill_id] -= delta
		if _cooldowns[skill_id] <= 0.0:
			_cooldowns.erase(skill_id)


## Lance la compétence de l'emplacement, si elle est prête et peut partir.
func try_use(slot_index: int) -> void:
	var skill: SkillData = _get_skill(slot_index)
	if skill == null or PlayerState.is_dead:
		return

	var cooldown_left: float = get_cooldown_left(slot_index)
	if cooldown_left > 0.0:
		print("[Skill] %s en recharge (%.1fs)" % [skill.skill_name, cooldown_left])
		return
	if player.is_dashing_or_dodging():
		return

	var action: SkillAction = create_action(skill)
	var blocker: String = action.get_blocker()
	if not blocker.is_empty():
		print("[Skill] %s : %s" % [skill.skill_name, blocker])
		return

	_cooldowns[skill.skill_id] = skill.cooldown
	_active = action
	action.execute()
	skill_used.emit(slot_index, skill.cooldown)


func create_action(skill: SkillData) -> SkillAction:
	var action: SkillAction = ACTIONS[skill.skill_type].new()
	action.setup(skill, self)
	return action


## Fait avancer la compétence qui dure. Renvoie [code]true[/code] quand elle est finie.
func update_active(delta: float) -> bool:
	return _active == null or _active.update(delta)


func cancel_active() -> void:
	_active = null


func get_cooldown_left(slot_index: int) -> float:
	var skill: SkillData = _get_skill(slot_index)
	return _cooldowns.get(skill.skill_id, 0.0) if skill != null else 0.0


func _get_skill(slot_index: int) -> SkillData:
	if SPManager.active_sp == null or slot_index < 0 or slot_index >= SPManager.active_sp.skills.size():
		return null
	return SPManager.active_sp.skills[slot_index]


# ── Visée ────────────────────────────────────────────────

## Ennemi visé : sous le curseur, sinon près de lui, sinon celui que le joueur attaque déjà.
## Renvoie [code]null[/code] si cet ennemi est à plus de [param max_range] mètres.
func find_target(max_range: float, screen_pos: Vector2 = _get_cursor_screen_pos()) -> HealthComponent:
	var health: HealthComponent = _find_enemy_at_cursor(screen_pos)
	if health == null:
		health = player.get_target_health()
	if health == null:
		return null
	var enemy := health.get_parent() as Node3D
	return health if get_flat_distance(enemy.global_position, player.global_position) <= max_range else null


func _find_enemy_at_cursor(screen_pos: Vector2) -> HealthComponent:
	var picked: HealthComponent = player.pick_enemy(player.camera, screen_pos)
	if picked != null:
		return picked

	var hit: Variant = get_cursor_point(screen_pos)
	if hit == null:
		return null
	var cursor: Vector3 = hit as Vector3
	var nearest: HealthComponent = null
	var nearest_distance: float = INF
	for health: HealthComponent in collect_enemies(aim_radius, cursor):
		var distance: float = get_flat_distance((health.get_parent() as Node3D).global_position, cursor)
		if distance <= aim_radius and distance < nearest_distance:
			nearest = health
			nearest_distance = distance
	return nearest


## Point sous le curseur, à la hauteur du joueur. [code]null[/code] si le curseur vise le ciel.
func get_cursor_point(screen_pos: Vector2 = _get_cursor_screen_pos()) -> Variant:
	var camera: Camera3D = player.camera
	var player_plane := Plane(Vector3.UP, player.global_position.y)
	return player_plane.intersects_ray(camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))


## Direction du curseur, ou celle du regard si le curseur est sur le joueur.
func get_cursor_direction() -> Vector3:
	var cursor: Variant = get_cursor_point()
	if cursor != null:
		var to_cursor: Vector3 = (cursor as Vector3) - player.global_position
		to_cursor.y = 0.0
		if to_cursor.length_squared() > 0.001:
			return to_cursor.normalized()
	return player.get_facing_direction()


func _get_cursor_screen_pos() -> Vector2:
	return get_viewport().get_mouse_position()


## Ennemis vivants à moins de [param radius] mètres de [param center].
func collect_enemies(radius: float, center: Vector3) -> Array[HealthComponent]:
	var result: Array[HealthComponent] = []

	# 1. Les corps physiques, même si seul leur bord est dans la zone.
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 4.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = player.enemy_mask
	for hit: Dictionary in player.get_world_3d().direct_space_state.intersect_shape(query):
		_add_living(HealthComponent.find_on(hit["collider"] as Node), result)

	# 2. Sécurité via le groupe "enemy", si un ennemi est sur un autre calque physique.
	for enemy: Node in get_tree().get_nodes_in_group(&"enemy"):
		if enemy is Node3D and get_flat_distance((enemy as Node3D).global_position, center) <= radius:
			_add_living(HealthComponent.find_on(enemy), result)
	return result


func _add_living(health: HealthComponent, to: Array[HealthComponent]) -> void:
	if health != null and health.current_health > 0 and not to.has(health):
		to.append(health)


static func get_flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
