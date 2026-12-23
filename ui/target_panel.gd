## Barre de vie de l'ennemi sélectionné, en haut de l'écran, avec une croix pour le désélectionner.
class_name TargetPanel
extends PanelContainer

const DEFAULT_NAME: String = "Ennemi"

@onready var name_label: Label = $VBox/NameLabel
@onready var health_bar: ProgressBar = $VBox/HealthBar
@onready var hp_label: Label = $VBox/HealthBar/HPLabel
@onready var deselect_button: Button = $DeselectButton

var _health: HealthComponent = null


## Affiche cet ennemi, ou cache la barre avec [code]null[/code].
func show_target(health: HealthComponent) -> void:
	if is_instance_valid(_health) and _health.health_changed.is_connected(_on_health_changed):
		_health.health_changed.disconnect(_on_health_changed)
	_health = health
	visible = health != null
	if health == null:
		return
	health.health_changed.connect(_on_health_changed)
	var enemy := health.get_parent() as BaseEnemy
	name_label.text = enemy.display_name if enemy != null else DEFAULT_NAME
	_on_health_changed(health.current_health, health.max_health)


func _on_health_changed(current: int, maximum: int) -> void:
	health_bar.max_value = maxi(1, maximum)
	health_bar.value = current
	hp_label.text = "%d / %d" % [current, maximum]
