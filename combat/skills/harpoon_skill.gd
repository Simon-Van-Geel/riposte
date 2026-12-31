## Accroche le bouclier à un ennemi à terre ; la même touche le tire ensuite jusqu'au joueur (Harpon).
extends "res://combat/skills/shield_throw_skill.gd"


func get_blocker() -> String:
	var blocker: String = super()
	var grounded: HealthComponent = skills.find_grounded_target(skill.dash_distance)
	if not player.held_shield.is_shown() or grounded == null or not _is_in_sight(grounded):
		return blocker
	_target = grounded
	return ""


func _throw(damage: int) -> void:
	HarpoonShield.hook(player, skill, damage, _target)
