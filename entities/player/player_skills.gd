## Compétences du joueur : emplacements, recharges et visée.
##
## L'effet de chaque compétence est dans une [SkillAction] de `combat/skills/`.
class_name PlayerSkills
extends Node

signal skill_used(slot_index: int, cooldown: float)

## Emplacement de la défense, sur Espace. Les suivants portent le numéro de leur touche.
const DEFENSE_SLOT: int = 0

## Effet de chaque type de compétence.
const ACTIONS: Dictionary[SkillData.SkillType, GDScript] = {
	SkillData.SkillType.SPIN: preload("res://combat/skills/spin_skill.gd"),
	SkillData.SkillType.DASH: preload("res://combat/skills/dash_skill.gd"),
	SkillData.SkillType.PROJECTILE: preload("res://combat/skills/projectile_skill.gd"),
	SkillData.SkillType.TELEPORT: preload("res://combat/skills/teleport_skill.gd"),
	SkillData.SkillType.SHADOW_STEP: preload("res://combat/skills/shadow_step_skill.gd"),
	SkillData.SkillType.MARK: preload("res://combat/skills/mark_skill.gd"),
	SkillData.SkillType.RIPOSTE: preload("res://combat/skills/riposte_skill.gd"),
	SkillData.SkillType.EXECUTION: preload("res://combat/skills/execution_skill.gd"),
	SkillData.SkillType.SHIELD_BASH: preload("res://combat/skills/shield_bash_skill.gd"),
	SkillData.SkillType.SHIELD_THROW: preload("res://combat/skills/shield_throw_skill.gd"),
	SkillData.SkillType.SHIELD_PIERCE: preload("res://combat/skills/shield_pierce_skill.gd"),
	SkillData.SkillType.GROUND_FRENZY: preload("res://combat/skills/ground_frenzy_skill.gd"),
	SkillData.SkillType.GROUND_SLIDE: preload("res://combat/skills/ground_slide_skill.gd"),
	SkillData.SkillType.SHIELD_ANVIL: preload("res://combat/skills/shield_anvil_skill.gd"),
	SkillData.SkillType.HOSTAGE: preload("res://combat/skills/hostage_skill.gd"),
	SkillData.SkillType.HARPOON: preload("res://combat/skills/harpoon_skill.gd"),
}

@export_group("Classe de base")
## Défense, gardée avec une SP qui n'a pas la sienne.
@export var defense_skill: SkillData
## Compétences sans SP active, dans l'ordre des touches 1, 2…
@export var base_skills: Array[SkillData] = []

@export_group("Visée et impact")
## Calque des murs, qui arrêtent un bouclier lancé.
@export_flags_3d_physics var wall_mask: int = 1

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

@export_group("Tourbillon")
## Un tour complet, en boucle. Il est accéléré pour durer autant que le temps entre deux coups.
@export var anim_spin: StringName = &""
## Recul de chaque coup, sauf le dernier : assez léger pour garder les ennemis dans la zone.
@export var spin_push: float = 2.0
@export var spin_shake: float = 0.12
@export var spin_hitstop: float = 0.02

@export_group("Riposte")
@export var anim_guard: StringName = &""
## Joué quand un coup est bloqué sans personne à qui le rendre.
@export var anim_block: StringName = &""
## Contre-coup : geste, impact, recul et secousse. Les dégâts viennent de la compétence.
@export var riposte_attack: AttackStep
@export var block_shake: float = 0.5
@export var block_hitstop: float = 0.07

@export_group("Bouclier et Exécution")
## Élan, impact et secousse de l'Exécution. Les dégâts viennent de la compétence.
@export var execution_attack: AttackStep
## Impact du Coup de bouclier, au bout du bond. Sert aussi au Palet et de geste au Lancer de bouclier.
@export var bash_attack: AttackStep

@onready var player: PlayerController = get_parent() as PlayerController

## skill_id -> temps de recharge restant.
var _cooldowns: Dictionary[String, float] = {}
## Compétence qui dure, comme la Charge ou le Tourbillon.
var _active: SkillAction = null
## Compétences déjà lancées dont la même touche déclenche la suite, et le mot montré dans la barre.
var _second_presses: Dictionary[SkillData, SecondPress] = {}


func _physics_process(delta: float) -> void:
	for skill_id: String in _cooldowns.keys():
		_cooldowns[skill_id] -= delta
		if _cooldowns[skill_id] <= 0.0:
			_cooldowns.erase(skill_id)


## Lance la compétence de l'emplacement. Renvoie [code]false[/code] si elle ne part pas.
func try_use(slot_index: int) -> bool:
	if not can_use(slot_index):
		return false
	var skill: SkillData = _get_skill(slot_index)
	var action: SkillAction = create_action(skill)
	var blocker: String = action.get_blocker()
	if not blocker.is_empty():
		print("[Skill] %s : %s" % [skill.skill_name, blocker])
		return false

	var cooldown: float = get_cooldown(slot_index)
	_cooldowns[skill.skill_id] = cooldown
	# Après execute() : s'arrêter pour lancer une compétence annule celle qui était en cours.
	action.execute()
	_active = action
	skill_used.emit(slot_index, cooldown)
	return true


## Vrai si la compétence est rechargée et que le joueur est libre.
func can_use(slot_index: int) -> bool:
	return _get_skill(slot_index) != null and not PlayerState.is_dead \
		and get_cooldown_left(slot_index) <= 0.0 and _is_player_free(slot_index)


## Seule la défense coupe le Tourbillon, une prise d'otage et l'élan d'une Exécution.
func _is_player_free(slot_index: int) -> bool:
	if slot_index == DEFENSE_SLOT:
		return not player.is_busy() or player.is_casting()
	return not player.is_busy() and not player.is_spinning()


func create_action(skill: SkillData) -> SkillAction:
	var action: SkillAction = ACTIONS[skill.skill_type].new()
	action.setup(skill, self)
	return action


## Fait avancer la compétence qui dure. Renvoie [code]true[/code] quand elle est finie.
func update_active(delta: float) -> bool:
	return _active == null or _active.update(delta)


func finish_active() -> void:
	var action: SkillAction = _active
	_active = null
	if action != null:
		action.finish()


func cancel_active() -> void:
	var action: SkillAction = _active
	_active = null
	if action != null:
		action.cancel()


# ── Deuxième pression ────────────────────────────────────

## La prochaine pression sur la touche de [param skill] appellera [param on_press] au lieu de la lancer,
## même si le joueur est occupé. [param label] nomme cette suite dans la barre.
func expect_second_press(skill: SkillData, label: String, on_press: Callable) -> void:
	if not _second_presses.has(skill):
		_second_presses[skill] = SecondPress.new()
	_second_presses[skill].label = label
	_second_presses[skill].on_press = on_press


## Montre le temps qui reste pour cette pression. [param is_ending] : il va manquer.
func show_second_press_time(skill: SkillData, time_ratio: float, is_ending: bool) -> void:
	if _second_presses.has(skill):
		_second_presses[skill].time_ratio = clampf(time_ratio, 0.0, 1.0)
		_second_presses[skill].is_ending = is_ending


func forget_second_press(skill: SkillData) -> void:
	_second_presses.erase(skill)


## Déclenche la suite de la compétence de l'emplacement. Renvoie [code]false[/code] si elle n'en attend pas.
func press_again(slot_index: int) -> bool:
	var skill: SkillData = _get_skill(slot_index)
	if not _second_presses.has(skill):
		return false
	var on_press: Callable = _second_presses[skill].on_press
	forget_second_press(skill)
	on_press.call()
	return true


## Suite attendue par l'emplacement, ou [code]null[/code].
func get_second_press(slot_index: int) -> SecondPress:
	return _second_presses.get(_get_skill(slot_index))


# ── Emplacements ─────────────────────────────────────────

## Compétences disponibles, dans l'ordre des emplacements : la défense, puis celles de la SP active
## ou de la classe de base. Chacune dans sa version choisie.
func get_skills() -> Array[SkillData]:
	var result: Array[SkillData] = []
	for slot_index: int in _get_numbered_skills().size() + 1:
		result.append(_get_skill(slot_index))
	return result


## Nom de la touche d'un emplacement.
static func get_key_label(slot_index: int) -> String:
	return "Espace" if slot_index == DEFENSE_SLOT else str(slot_index)


## Temps de recharge complet, Agilité comprise.
func get_cooldown(slot_index: int) -> float:
	var skill: SkillData = _get_skill(slot_index)
	return skill.cooldown * PlayerState.get_skill_cooldown_multiplier() if skill != null else 0.0


func get_cooldown_left(slot_index: int) -> float:
	var skill: SkillData = _get_skill(slot_index)
	return _cooldowns.get(skill.skill_id, 0.0) if skill != null else 0.0


## Rend [param skill] utilisable aussitôt.
func recharge(skill: SkillData) -> void:
	_cooldowns.erase(skill.skill_id)


func _get_defense_skill() -> SkillData:
	var sp: SPData = SPManager.active_sp
	return sp.defense_skill if sp != null and sp.defense_skill != null else defense_skill


func _get_numbered_skills() -> Array[SkillData]:
	return SPManager.active_sp.skills if SPManager.active_sp != null else base_skills


func _get_skill(slot_index: int) -> SkillData:
	if slot_index == DEFENSE_SLOT:
		return SPManager.get_chosen_skill(SPManager.active_sp, _get_defense_skill())
	var numbered: Array[SkillData] = _get_numbered_skills()
	if slot_index < 1 or slot_index > numbered.size():
		return null
	return SPManager.get_chosen_skill(SPManager.active_sp, numbered[slot_index - 1])


# ── Visée ────────────────────────────────────────────────

## Ennemi visé à moins de [param max_range] mètres : celui qui est sélectionné, sinon celui sous
## le curseur ou près de lui. Renvoie [code]null[/code] s'il n'y en a pas.
func find_target(max_range: float, screen_pos: Vector2 = _get_cursor_screen_pos()) -> HealthComponent:
	var selected: HealthComponent = player.get_selected_health()
	if _is_within(selected, max_range):
		return selected
	var aimed: HealthComponent = _find_enemy_at_cursor(screen_pos)
	return aimed if _is_within(aimed, max_range) else null


## Ennemi à terre à moins de [param max_range] mètres : celui qui est sélectionné, sinon le plus proche.
## Celui qui tombe est celui qui a attaqué, pas forcément celui qui est sélectionné.
func find_grounded_target(max_range: float, min_time_left: float = 0.0) -> HealthComponent:
	var nearest: HealthComponent = null
	var nearest_distance: float = INF
	for health: HealthComponent in collect_enemies(max_range, player.global_position):
		var enemy := health.get_parent() as BaseEnemy
		if enemy == null or enemy.get_down_time_left() <= min_time_left or not _is_within(health, max_range):
			continue
		if health == player.get_selected_health():
			return health
		var distance: float = get_flat_distance(enemy.global_position, player.global_position)
		if distance < nearest_distance:
			nearest = health
			nearest_distance = distance
	return nearest


func _is_within(health: HealthComponent, max_range: float) -> bool:
	return health != null \
		and get_flat_distance((health.get_parent() as Node3D).global_position, player.global_position) <= max_range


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


## Vrai si aucun mur ne sépare les deux points.
func has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, wall_mask)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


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
