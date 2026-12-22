## Projectile qui part vers le curseur et touche le premier ennemi (Boule d'Arcane).
extends SkillAction

const PROJECTILE_SCENE: PackedScene = preload("res://combat/skill_projectile.tscn")
const SPAWN_DISTANCE: float = 0.8


func execute() -> void:
	var direction: Vector3 = skills.get_cursor_direction()
	var damage: int = _get_damage()

	var projectile := PROJECTILE_SCENE.instantiate() as SkillProjectile
	player.get_parent().add_child(projectile)
	projectile.global_position = player.global_position + direction * SPAWN_DISTANCE
	projectile.setup(direction, skill.projectile_speed, damage, player)

	player.face_now(direction)
	AudioManager.play_sfx("skill_projectile")
	CombatJuice.shake(0.1)
	print("[Skill] %s ! (Projectile %d dégâts)" % [skill.skill_name, damage])
