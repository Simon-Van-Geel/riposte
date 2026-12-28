## Lance le bouclier en l'air : il retombe plus tard sur l'ennemi visé (Enclume).
extends SkillAction

var _target: HealthComponent = null


func get_blocker() -> String:
	if not player.held_shield.is_shown():
		return "bouclier pas encore revenu"
	_target = skills.find_target(skill.dash_distance)
	return "aucune cible à portée" if _target == null else ""


## Le joueur garde l'ordre qu'il suivait.
func execute() -> void:
	var direction: Vector3 = _get_push_from_player(_target.get_parent() as Node3D)
	if direction.length_squared() > 0.001:
		player.face_now(direction.normalized())
	player.selection.select(_target)
	player.play_strike(skills.bash_attack)
	_delay_next_hit(skills.bash_attack.interval_mult)
	FallingShield.throw(player, skill, _target)
	AudioManager.play_sfx("skill_projectile")
	print("[Skill] %s ! (retombe dans %.1f s)" % [skill.skill_name, skill.fall_delay])
