## Une compétence dans la barre : son nom, sa touche et sa recharge.
class_name SkillSlot
extends PanelContainer

const COOLDOWN_ALPHA: float = 0.65
const READY_FLASH_COLOR: Color = Color(1.25, 1.3, 1.35, 1.0)
const READY_POP_SCALE: Vector2 = Vector2(1.08, 1.08)
const READY_DURATION: float = 0.18

@onready var _name_label: Label = $VBox/NameLabel
@onready var _key_label: Label = $VBox/KeyLabel
@onready var _cooldown_bar: ProgressBar = $VBox/CooldownBar
@onready var _cooldown_label: Label = $CooldownLabel

var _is_on_cooldown: bool = false
var _ready_tween: Tween = null


func setup(skill_name: String, key_text: String) -> void:
	_name_label.text = skill_name
	_key_label.text = key_text


func show_cooldown(remaining: float, total: float) -> void:
	if remaining > 0.0 and total > 0.0:
		_is_on_cooldown = true
		_stop_ready_flash()
		modulate = Color(1.0, 1.0, 1.0, COOLDOWN_ALPHA)
		_cooldown_bar.value = clampf(1.0 - remaining / total, 0.0, 1.0)
		_cooldown_label.text = "%.1f" % remaining
		_show_time(true)
	elif _is_on_cooldown:
		_is_on_cooldown = false
		_cooldown_bar.value = 1.0
		_show_time(false)
		_flash_ready()


## Le temps restant prend la place du nom de la touche.
func _show_time(is_shown: bool) -> void:
	_cooldown_label.visible = is_shown
	_key_label.self_modulate.a = 0.0 if is_shown else 1.0


## Attire l'œil quand la compétence est de nouveau prête.
func _flash_ready() -> void:
	pivot_offset = size * 0.5
	modulate = READY_FLASH_COLOR
	scale = READY_POP_SCALE
	_ready_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ready_tween.tween_property(self, "modulate", Color.WHITE, READY_DURATION)
	_ready_tween.tween_property(self, "scale", Vector2.ONE, READY_DURATION)


func _stop_ready_flash() -> void:
	if _ready_tween != null:
		_ready_tween.kill()
		_ready_tween = null
		scale = Vector2.ONE
