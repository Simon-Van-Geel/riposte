## Apparaît derrière l'ennemi visé, le frappe et continue de l'attaquer (Pas de l'ombre).
extends SkillAction

## Écart toléré entre la place voulue derrière un ennemi et le sol navigable.
const GROUND_SNAP: float = 0.3
## Places essayées autour de l'ennemi, en degrés depuis son dos.
const ANGLES: Array[float] = [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]
const HIT_COLOR: Color = Color(0.75, 0.5, 1.0)

var _target: HealthComponent = null
var _destination: Vector3 = Vector3.ZERO


func get_blocker() -> String:
	_target = skills.find_target(skill.dash_distance)
	if _target == null:
		return "aucune cible à portée"
	var place: Variant = _find_place_behind(_target.get_parent() as Node3D)
	if place == null:
		return "cible inatteignable"
	_destination = place as Vector3
	return ""


func execute() -> void:
	var enemy := _target.get_parent() as Node3D
	var damage: int = _get_damage()
	player.interrupt()

	SkillVFX.spawn_column(player, player.global_position, _get_color())
	player.global_position = _destination
	SkillVFX.spawn_column(player, _destination, _get_color())
	AudioManager.play_sfx("skill_teleport")

	var direction: Vector3 = enemy.global_position - _destination
	direction.y = 0.0
	direction = direction.normalized()
	player.face_now(direction)
	player.play_strike(skills.shadow_step_attack)

	var weapon_manager: WeaponManager = player.weapon_manager
	if weapon_manager.get_cooldown_remaining() < weapon_manager.get_cooldown_duration() * skills.shadow_step_recovery:
		weapon_manager.start_cooldown(skills.shadow_step_recovery)
	player.set_target(enemy, _target)

	_spawn_hit_vfx(enemy, HIT_COLOR, 1.25)
	_mark_heavy(enemy)
	# Si l'ennemi meurt, le joueur arrête de lui-même de l'attaquer.
	_target.take_damage(damage, player)
	_push(enemy, direction, player.melee_knockback_force)
	CombatJuice.shake(skills.hit_shake * 0.75)
	CombatJuice.hitstop(skills.hitstop_duration)
	print("[Skill] %s ! (%d dégâts)" % [skill.skill_name, damage])


## Place libre à portée d'épée, derrière [param enemy] si possible, que le joueur pourrait
## rejoindre à pied. [code]null[/code] s'il n'y en a pas.
func _find_place_behind(enemy: Node3D) -> Variant:
	var nav_map: RID = player.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav_map) == 0:
		return null
	var start: Vector3 = player.global_position
	var behind: Vector3 = _get_push_from_player(enemy)
	behind = behind.normalized() if behind.length_squared() > 0.001 else player.get_facing_direction()

	for angle: float in ANGLES:
		var wanted: Vector3 = enemy.global_position + behind.rotated(Vector3.UP, deg_to_rad(angle)) * (player.attack_range - 0.1)
		var ground: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, wanted)
		if PlayerSkills.get_flat_distance(ground, wanted) > GROUND_SNAP:
			continue
		var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, start, ground, true)
		if not path.is_empty() and PlayerSkills.get_flat_distance(path[path.size() - 1], ground) <= GROUND_SNAP:
			return Vector3(ground.x, start.y, ground.z)
	return null
