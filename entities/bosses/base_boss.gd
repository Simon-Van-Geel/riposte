## Base des boss : barre de vie à l'écran, musique de combat et étage débloqué.
class_name BaseBoss
extends BaseEnemy

## Le HUD affiche la barre du boss à chaque émission.
signal boss_hp_changed(current: int, max_val: int, boss_name: String)
signal boss_defeated

@export_group("Boss")
@export var boss_name: String = "Boss"
## Étage ouvert par sa mort, 0 pour aucun.
@export_range(0, 100, 1) var unlocks_floor_index: int = 0
@export var unlock_message: String = "Etage suivant debloque !"
## Musique qui reprend à la fin du combat.
@export var restore_music_id: StringName = &"floor_1"

const BOSS_MUSIC_ID: StringName = &"boss"
## Remplace [member unlock_message] si l'étage ouvert n'est pas encore construit.
const MISSING_FLOOR_MESSAGE: String = "La suite du donjon n'est pas encore ouverte"


func _ready() -> void:
	super()
	add_to_group(&"boss")
	health_component.health_changed.connect(_on_health_changed)


## Un coup reçu n'interrompt ni la charge d'une attaque, ni son animation.
func _is_busy() -> bool:
	return _is_winding_up or (not _action_anim.is_empty() and _action_anim != anim_hit)


func _lock_target(player: PlayerController) -> void:
	super(player)
	if AudioManager.get_current_music_id() != BOSS_MUSIC_ID:
		AudioManager.play_music(BOSS_MUSIC_ID, 0.8)
	_on_health_changed(health_component.current_health, health_component.max_health)


func _clear_target() -> void:
	super()
	_restore_floor_music()


func _on_health_changed(current: int, max_val: int) -> void:
	boss_hp_changed.emit(current, max_val, boss_name)


func _on_died() -> void:
	_restore_floor_music()
	super()


func _grant_rewards() -> void:
	boss_defeated.emit()
	super()
	if unlocks_floor_index > 0 and PlayerState.unlock_floor(unlocks_floor_index):
		SaveManager.save_game()
		FloorUnlockBanner.show_text(get_tree(), unlock_message if GameData.has_floor(unlocks_floor_index) else MISSING_FLOOR_MESSAGE)


func _restore_floor_music() -> void:
	AudioManager.play_music(restore_music_id, 1.2)
