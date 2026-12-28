## Lance le bouclier sur l'ennemi visé ; il rebondit ensuite tout seul (Lancer de bouclier),
## ou attend d'être rappelé par la même touche (Rappel).
extends SkillAction

var _target: HealthComponent = null


func get_blocker() -> String:
	if not player.held_shield.is_shown():
		return "bouclier pas encore revenu"
	_target = skills.find_target(skill.dash_distance)
	if _target == null:
		return "aucune cible à portée"
	return "" if _is_in_sight(_target) else "cible derrière un mur"


## Le joueur garde l'ordre qu'il suivait : il peut lancer de loin sans courir au contact.
func execute() -> void:
	var damage: int = _get_damage()
	var direction: Vector3 = _get_push_from_player(_target.get_parent() as Node3D)
	if direction.length_squared() > 0.001:
		player.face_now(direction.normalized())
	player.selection.select(_target)
	player.play_strike(skills.bash_attack)
	_delay_next_hit(skills.bash_attack.interval_mult)
	_throw(damage)
	AudioManager.play_sfx("skill_projectile")
	print("[Skill] %s ! (%d dégâts, %d rebonds)" % [skill.skill_name, damage, skill.bounce_count])


func _throw(damage: int) -> void:
	ThrownShield.throw(player, skill, damage, _target)


func _is_in_sight(target: HealthComponent) -> bool:
	var from: Vector3 = ThrownShield.get_flight_point(player, player)
	return skills.has_line_of_sight(from, ThrownShield.get_flight_point(player, target.get_parent() as Node3D))
