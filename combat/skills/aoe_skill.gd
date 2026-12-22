## Frappe tous les ennemis autour du joueur (Tourbillon).
extends SkillAction

const HIT_COLOR: Color = Color(0.45, 0.85, 1.0)


func execute() -> void:
	var damage: int = _get_damage()
	var targets: Array[HealthComponent] = skills.collect_enemies(skill.radius, player.global_position)

	for health: HealthComponent in targets:
		var enemy := health.get_parent() as Node3D
		_mark_heavy(enemy)
		_spawn_hit_vfx(enemy, HIT_COLOR, 1.4)
		health.take_damage(damage, player)
		_push(enemy, _get_push_from_player(enemy), skills.knockback_force)

	AudioManager.play_sfx("skill_aoe")
	SkillVFX.spawn_ring(player, skill.radius, _get_color())
	if not targets.is_empty():
		CombatJuice.shake(skills.hit_shake)
		CombatJuice.hitstop(skills.hitstop_duration)
	print("[Skill] %s ! (%d dégâts sur %d ennemi(s), rayon %.1fm)" % [skill.skill_name, damage, targets.size(), skill.radius])
