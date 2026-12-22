## Effet d'une compétence. Créé par PlayerSkills à chaque utilisation.
##
## Une nouvelle compétence hérite de cette classe, puis s'ajoute à SkillData.SkillType
## et à PlayerSkills.ACTIONS.
class_name SkillAction
extends RefCounted

var skill: SkillData
var skills: PlayerSkills
var player: PlayerController


func setup(p_skill: SkillData, p_skills: PlayerSkills) -> void:
	skill = p_skill
	skills = p_skills
	player = p_skills.player


## Raison pour laquelle la compétence ne peut pas partir, ou une chaîne vide.
func get_blocker() -> String:
	return ""


func execute() -> void:
	pass


## Suite d'une compétence qui dure, à chaque image physique après
## [method PlayerController.begin_dash]. Renvoie [code]true[/code] quand elle est finie.
func update(_delta: float) -> bool:
	return true


func _get_damage() -> int:
	return roundi(player.weapon_manager.get_skill_damage() * skill.damage_multiplier)


func _get_color() -> Color:
	return SPManager.active_sp.sp_color if SPManager.active_sp != null else Color.WHITE


func _get_push_from_player(enemy: Node3D) -> Vector3:
	var push: Vector3 = enemy.global_position - player.global_position
	push.y = 0.0
	return push


func _spawn_hit_vfx(enemy: Node3D, color: Color, size: float) -> void:
	HitVFX.spawn(player.get_tree().current_scene, enemy.global_position + Vector3(0.0, 1.0, 0.0), color, size)


## Annonce un coup fort à l'ennemi, avant de le blesser.
func _mark_heavy(enemy: Node3D) -> void:
	if enemy.has_method("mark_next_hit_heavy"):
		enemy.mark_next_hit_heavy()


func _push(enemy: Node3D, direction: Vector3, force: float) -> void:
	if enemy.has_method("apply_knockback"):
		enemy.apply_knockback(direction, force)
