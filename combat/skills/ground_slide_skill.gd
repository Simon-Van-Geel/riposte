## Envoie un ennemi à terre glisser vers le curseur, comme un palet (Palet).
##
## Sur un ennemi debout ou un boss, c'est le Coup de bouclier habituel.
extends "res://combat/skills/shield_bash_skill.gd"

## Curseur trop près de l'ennemi : il part tout droit devant le joueur.
const MIN_CURSOR_DISTANCE: float = 0.8


func get_blocker() -> String:
	var blocker: String = super()
	var grounded: HealthComponent = skills.find_grounded_target(skill.dash_distance)
	if grounded == null or not player.has_clear_path(grounded.get_parent() as Node3D):
		return blocker
	_target = grounded
	return ""


func _hit(direction: Vector3) -> void:
	var enemy := _target.get_parent() as BaseEnemy
	if not enemy.is_down():
		super(direction)
		return
	if enemy is BaseBoss:
		player.show_text("Trop lourd !", HIT_COLOR)
		super(direction)
		return

	var cursor: Variant = skills.get_cursor_point()
	if cursor != null:
		var to_cursor: Vector3 = (cursor as Vector3) - enemy.global_position
		to_cursor.y = 0.0
		if to_cursor.length() >= MIN_CURSOR_DISTANCE:
			direction = to_cursor.normalized()
	player.face_now(direction)
	player.play_strike(skills.bash_attack)
	_delay_next_hit(skills.bash_attack.interval_mult)
	_spawn_hit_vfx(enemy, HIT_COLOR, 1.8)
	GroundSlide.start(player, skill, _target, direction, skill.slide_speed)
	AudioManager.play_sfx("guard_block")
	CombatJuice.shake(0.6)
	CombatJuice.hitstop(0.07)


## L'ennemi est parti : le joueur ne lui court pas après.
func finish() -> void:
	player.end_dash()
	if _is_alive(_target) and (_target.get_parent() as BaseEnemy).is_down():
		return
	_keep_attacking(_target)
