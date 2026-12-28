## Bond à travers tous les ennemis en ligne, qui les blesse et les fragilise (Percée).
##
## La ligne et la place d'arrivée sont choisies au départ : la mort de la cible n'arrête pas le bond.
extends "res://combat/skills/shield_bash_skill.gd"

## Un bond de 9 m dure 0,28 s : le reste sert si un obstacle l'a freiné ou si sa place a été prise.
const MAX_PIERCE_DURATION: float = 0.45
## Écart entre deux places essayées.
const PLACE_STEP: float = 0.1
## Ce qu'une place peut mordre sur un ennemi ou sur un mur. Le long d'un mur, le joueur glisse contre lui.
const ENEMY_MARGIN: float = 0.02
const WALL_MARGIN: float = 0.1
## Écart toléré entre une place et le sol navigable.
const GROUND_SNAP: float = 0.1
## Il est arrêté par un mur s'il avance moins que cette part du déplacement demandé.
const STUCK_RATIO: float = 0.2
const TRAIL_WIDTH: float = 1.0
const TRAIL_DURATION: float = 0.4

var _start: Vector3 = Vector3.ZERO
var _direction: Vector3 = Vector3.FORWARD
# Distances depuis le départ, le long de la ligne.
var _target_along: float = 0.0
var _last_along: float = 0.0
var _stop: float = 0.0
## Place à l'image précédente, et déplacement demandé depuis.
var _previous_position: Vector3 = Vector3.ZERO
var _asked_distance: float = 0.0

var _already_hit: Array[HealthComponent] = []
var _enemy_query: PhysicsShapeQueryParameters3D = null
var _wall_query: PhysicsShapeQueryParameters3D = null


func get_blocker() -> String:
	var blocker: String = super()
	if not blocker.is_empty():
		return blocker
	var enemy := _target.get_parent() as Node3D
	if not _is_in_sight(enemy):
		return "cible inatteignable"

	_start = player.global_position
	var offset: Vector3 = _get_push_from_player(enemy)
	_direction = offset.normalized() if offset.length_squared() > 0.001 else player.get_facing_direction()
	_enemy_query = _create_body_query(player.enemy_mask, ENEMY_MARGIN)
	_wall_query = _create_body_query(skills.wall_mask, WALL_MARGIN)
	_target_along = offset.length()
	_last_along = _target_along
	for health: HealthComponent in _get_line_enemies():
		_last_along = maxf(_last_along, _get_along(health.get_parent() as Node3D))
	_stop = _find_stop()
	return ""


func execute() -> void:
	super()
	_time_left = MAX_PIERCE_DURATION
	player.face_now(_direction)
	_spawn_trail()


func update(delta: float) -> bool:
	_time_left -= delta
	if _get_way_left().length() <= ARRIVAL_GAP and not _is_free(_stop):
		# Un ennemi vient de prendre la place.
		_stop = _find_stop()

	var traveled: float = _get_along(player)
	var way: Vector3 = _get_way_left()
	var moved: float = PlayerSkills.get_flat_distance(player.global_position, _previous_position)
	if way.length() <= ARRIVAL_GAP or moved < _asked_distance * STUCK_RATIO or _time_left <= 0.0:
		# Ceux qu'il ne dépasse pas : jusqu'à la cible, ou juste devant lui.
		_hit_line(maxf(_target_along, traveled + player.get_reach()) + MAX_HIT_GAP)
		if not _already_hit.is_empty():
			CombatJuice.hitstop(skills.bash_attack.hitstop)
		return true

	_hit_line(traveled)
	_previous_position = player.global_position
	_asked_distance = minf(SPEED * delta, way.length())
	var velocity: Vector3 = way.normalized() * (_asked_distance / delta)
	player.velocity.x = velocity.x
	player.velocity.z = velocity.z
	return false


func finish() -> void:
	if _is_alive(_target):
		if player.get_selected_health() == _target:
			_target = _find_next_opponent()
			player.selection.select(_target)
		var to_target: Vector3 = _get_push_from_player(_target.get_parent() as Node3D)
		if to_target.length_squared() > 0.001:
			player.face_now(to_target.normalized())
	super()


## La cible, si elle est à portée d'épée. Sinon l'ennemi touché le plus proche : les autres
## lui barreraient la route.
func _find_next_opponent() -> HealthComponent:
	var nearest: HealthComponent = _target
	var nearest_distance: float = _get_distance_to(_target)
	if nearest_distance <= player.attack_range:
		return _target
	# Non typé : un ennemi touché peut avoir été libéré entre-temps.
	for health: Variant in _already_hit:
		if _is_alive(health) and _get_distance_to(health) < nearest_distance:
			nearest = health
			nearest_distance = _get_distance_to(health)
	return nearest


func _get_distance_to(health: HealthComponent) -> float:
	return _get_push_from_player(health.get_parent() as Node3D).length()


## Frappe les ennemis de la ligne pas encore touchés, jusqu'à [param along] mètres du départ.
func _hit_line(along: float) -> void:
	for health: HealthComponent in _get_line_enemies():
		if _already_hit.has(health) or _get_along(health.get_parent() as Node3D) > along:
			continue
		_already_hit.append(health)
		_strike(health)
		CombatJuice.shake(skills.bash_attack.shake * 0.5)


# ── Ligne ────────────────────────────────────────────────

## Ennemis vivants assez près de la ligne, qu'aucun mur ne sépare du joueur.
func _get_line_enemies() -> Array[HealthComponent]:
	var result: Array[HealthComponent] = []
	for health: HealthComponent in skills.collect_enemies(skill.pierce_distance + skill.pierce_radius, _start):
		var enemy := health.get_parent() as Node3D
		var along: float = _get_along(enemy)
		if along >= 0.0 and along <= skill.pierce_distance \
				and PlayerSkills.get_flat_distance(enemy.global_position, _get_point(along)) <= skill.pierce_radius \
				and _is_in_sight(enemy):
			result.append(health)
	return result


func _is_in_sight(enemy: Node3D) -> bool:
	return skills.has_line_of_sight(player.global_position, enemy.global_position + Vector3.UP)


func _get_along(body: Node3D) -> float:
	return (body.global_position - _start).dot(_direction)


func _get_point(along: float) -> Vector3:
	return _start + _direction * along


func _get_way_left() -> Vector3:
	var way: Vector3 = _get_point(_stop) - player.global_position
	way.y = 0.0
	return way


# ── Arrivée ──────────────────────────────────────────────

## À portée d'épée derrière le dernier ennemi. Sans place derrière lui : plus tôt, mais derrière
## la cible. Sinon devant elle.
func _find_stop() -> float:
	var behind: float = minf(_last_along + player.get_reach(), skill.pierce_distance)
	var before: float = maxf(_target_along - player.get_reach(), 0.0)
	for bounds: Vector2 in [
		Vector2(behind, _last_along),
		Vector2(behind, skill.pierce_distance),
		Vector2(_last_along, _target_along),
		Vector2(before, 0.0),
	]:
		var place: float = _find_place(bounds.x, bounds.y)
		if place >= 0.0:
			return place
	return 0.0


## Première place libre de [param from] à [param to], ou -1.
func _find_place(from: float, to: float) -> float:
	for i: int in floori(absf(to - from) / PLACE_STEP) + 1:
		var along: float = move_toward(from, to, i * PLACE_STEP)
		if _is_free(along):
			return along
	return -1.0


func _is_free(along: float) -> bool:
	var point: Vector3 = _get_point(along)
	return _fits(_enemy_query, point) and _fits(_wall_query, point) \
		and skills.has_line_of_sight(_start, point) and _is_on_direct_ground(point)


func _fits(query: PhysicsShapeQueryParameters3D, point: Vector3) -> bool:
	query.transform = Transform3D(Basis.IDENTITY, point)
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Vrai si [param point] est sur le sol navigable, sans grand détour à pied pour y aller.
func _is_on_direct_ground(point: Vector3) -> bool:
	var map: RID = player.nav_agent.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return true
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, _start, point, true)
	if path.is_empty() or PlayerSkills.get_flat_distance(path[path.size() - 1], point) > GROUND_SNAP:
		return false
	var length: float = 0.0
	for i: int in range(1, path.size()):
		length += PlayerSkills.get_flat_distance(path[i - 1], path[i])
	return length <= PlayerSkills.get_flat_distance(_start, point) + PlayerController.MAX_DETOUR


## Corps du joueur, réduit de [param margin].
func _create_body_query(mask: int, margin: float) -> PhysicsShapeQueryParameters3D:
	var collision := player.get_node("CollisionShape3D") as CollisionShape3D
	var body := collision.shape.duplicate() as CapsuleShape3D
	body.radius -= margin
	body.height -= margin * 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = mask
	return query


# ── Effets ───────────────────────────────────────────────

## Bande claire au sol, du départ à l'arrivée prévue : on voit aussitôt où finit le bond.
func _spawn_trail() -> void:
	var trail: MeshInstance3D = AttackVFX.create_box(Vector3(TRAIL_WIDTH, 0.04, _stop), Color(HIT_COLOR, 0.55))
	player.get_tree().current_scene.add_child(trail)
	var middle: Vector3 = _get_point(_stop * 0.5)
	trail.global_position = Vector3(middle.x, player.ground_height + 0.08, middle.z)
	trail.rotation.y = atan2(-_direction.x, -_direction.z)
	AttackVFX.burst(trail, Vector3(0.2, 1.0, 1.0), TRAIL_DURATION)
