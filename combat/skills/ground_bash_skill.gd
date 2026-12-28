## Coup de bouclier qui se sert de l'ennemi quand il est à terre. Base de Palet et d'Otage.
##
## Sur un ennemi debout ou un boss, trop lourd, c'est le Coup de bouclier habituel.
extends "res://combat/skills/shield_bash_skill.gd"


func get_blocker() -> String:
	var blocker: String = super()
	var grounded: HealthComponent = skills.find_grounded_target(skill.dash_distance)
	if grounded == null or not player.has_clear_path(grounded.get_parent() as Node3D):
		return blocker
	_target = grounded
	return ""


func _hit(direction: Vector3) -> void:
	var enemy := _target.get_parent() as BaseEnemy
	if enemy.is_down() and not enemy is BaseBoss:
		_use_body(enemy, direction)
		return
	if enemy.is_down():
		player.show_text("Trop lourd !", HIT_COLOR)
	super(direction)


## Le joueur arrive sur [param enemy], à terre, en venant de [param direction]. À redéfinir.
func _use_body(_enemy: BaseEnemy, _direction: Vector3) -> void:
	pass
