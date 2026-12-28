## Onde au sol autour d'un ennemi riposté : ceux qui l'entourent tombent, sans être blessés ni repoussés.
class_name KnockdownWave

const COLOR: Color = Color(1.0, 0.85, 0.35, 0.7)
const VISUAL_DURATION: float = 0.35
const GROUND_OFFSET_Y: float = 0.08
## Hauteur du rayon qui cherche les murs, à la poitrine des personnages.
const SIGHT_HEIGHT: float = 1.0


## Fait tomber pendant [param duration] secondes les ennemis à moins de [param radius] mètres de
## [param struck], celui qui a reçu le coup, sauf derrière un mur. Rayon 0 : pas d'onde.
static func release(player: PlayerController, struck: Node3D, radius: float, duration: float) -> void:
	if radius <= 0.0:
		return
	var center: Vector3 = struck.global_position
	var sight: Vector3 = Vector3.UP * SIGHT_HEIGHT
	for health: HealthComponent in player.skills.collect_enemies(radius, center):
		var enemy := health.get_parent() as Node3D
		if enemy != struck and enemy.has_method("knock_down") \
				and PlayerSkills.get_flat_distance(enemy.global_position, center) <= radius \
				and player.skills.has_line_of_sight(center + sight, enemy.global_position + sight):
			enemy.knock_down(duration)

	var disc: MeshInstance3D = AttackVFX.create_disc(radius, 0.04, COLOR)
	player.get_tree().current_scene.add_child(disc)
	disc.global_position = Vector3(center.x, player.ground_height + GROUND_OFFSET_Y, center.z)
	disc.scale = Vector3(0.2, 1.0, 0.2)
	AttackVFX.burst(disc, Vector3.ONE, VISUAL_DURATION)
	AudioManager.play_sfx("boss_slam")
