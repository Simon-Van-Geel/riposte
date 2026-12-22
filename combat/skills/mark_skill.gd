## L'ennemi visé reçoit plus de dégâts pendant quelques secondes (Marque).
extends SkillAction

var target: HealthComponent = null


func get_blocker() -> String:
	target = skills.find_target(skill.dash_distance)
	return "aucune cible à portée" if target == null else ""


func execute() -> void:
	var enemy := target.get_parent() as Node3D
	target.apply_mark(skill.mark_bonus, skill.mark_duration)
	MarkIndicator.attach(enemy, target, _get_color(), player.ground_height)
	_spawn_hit_vfx(enemy, _get_color(), 1.2)
	AudioManager.play_sfx("skill_projectile")
	print("[Skill] %s sur %s ! (+%d %% de dégâts pendant %.1fs)" % [
		skill.skill_name,
		enemy.name,
		roundi(skill.mark_bonus * 100.0),
		skill.mark_duration,
	])
