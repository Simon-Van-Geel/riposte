## Téléportation vers le curseur, qui blesse autour de l'arrivée (Transfert).
extends SkillAction

const HIT_COLOR: Color = Color(0.35, 0.75, 1.0)


func execute() -> void:
	var start: Vector3 = player.global_position
	var destination: Vector3 = _get_destination(start)
	var travel: Vector3 = destination - start
	travel.y = 0.0

	player.interrupt()
	SkillVFX.spawn_column(player, start, _get_color())
	player.global_position = destination
	SkillVFX.spawn_column(player, destination, _get_color())
	AudioManager.play_sfx("skill_teleport")
	if travel.length_squared() > 0.001:
		player.face_now(travel.normalized())

	var damage: int = _get_damage()
	var hit_count: int = _hit_around(damage) if damage > 0 else 0
	print("[Skill] %s ! (Téléportation %.1fm, AoE %d dégâts sur %d ennemi(s))" % [
		skill.skill_name,
		start.distance_to(destination),
		damage,
		hit_count,
	])


## Point visé, à portée et ramené sur le sol navigable.
func _get_destination(start: Vector3) -> Vector3:
	var wanted: Vector3 = start + player.get_facing_direction() * skill.dash_distance
	var cursor: Variant = skills.get_cursor_point()
	if cursor != null:
		var to_cursor: Vector3 = (cursor as Vector3) - start
		to_cursor.y = 0.0
		var distance: float = to_cursor.length()
		if distance > 0.001:
			wanted = start + (to_cursor / distance) * minf(distance, skill.dash_distance)

	var nav_map: RID = player.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav_map) == 0:
		return wanted
	var ground: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, wanted)
	return Vector3(ground.x, start.y, ground.z)


func _hit_around(damage: int) -> int:
	var targets: Array[HealthComponent] = skills.collect_enemies(skill.radius, player.global_position)
	for health: HealthComponent in targets:
		var enemy := health.get_parent() as Node3D
		_spawn_hit_vfx(enemy, HIT_COLOR, 1.15)
		health.take_damage(damage, player)
		_push(enemy, _get_push_from_player(enemy), skills.knockback_force * 0.7)
	SkillVFX.spawn_ring(player, skill.radius, _get_color())
	if not targets.is_empty():
		CombatJuice.shake(skills.hit_shake * 0.65)
	return targets.size()
