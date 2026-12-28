## Une compétence dans la barre : son nom, sa touche et sa recharge.
class_name SkillSlot
extends PanelContainer

const COOLDOWN_ALPHA: float = 0.65
const READY_FLASH_COLOR: Color = Color(1.25, 1.3, 1.35, 1.0)
const READY_POP_SCALE: Vector2 = Vector2(1.08, 1.08)
const READY_DURATION: float = 0.18
const SECOND_PRESS_COLOR: Color = Color(1.0, 0.82, 0.35)

## Cadre de la case tant que la même touche attend une deuxième pression.
@export var second_press_style: StyleBox

@onready var _name_label: Label = $VBox/NameLabel
@onready var _key_label: Label = $VBox/KeyLabel
@onready var _cooldown_bar: ProgressBar = $VBox/CooldownBar
@onready var _cooldown_label: Label = $CooldownLabel
@onready var _normal_style: StyleBox = get_theme_stylebox(&"panel")
@onready var _normal_name_color: Color = _name_label.get_theme_color(&"font_color")

var _skill_name: String = ""
var _is_second_press: bool = false
var _is_on_cooldown: bool = false
var _ready_tween: Tween = null


func setup(skill_name: String, key_text: String) -> void:
	_skill_name = skill_name
	_name_label.text = skill_name
	_key_label.text = key_text


func show_cooldown(remaining: float, total: float) -> void:
	if _is_second_press:
		_set_second_press(false, _skill_name)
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


## La même touche déclenche la suite de la compétence, nommée [param label] : la case reste allumée.
func show_second_press(label: String) -> void:
	if _is_second_press:
		_name_label.text = label
		return
	_set_second_press(true, label)
	# Rechargée entre-temps, elle le signalera après.
	_is_on_cooldown = true
	_stop_ready_flash()
	modulate = Color.WHITE
	_cooldown_bar.value = 1.0
	_show_time(false)


func _set_second_press(is_shown: bool, label: String) -> void:
	_is_second_press = is_shown
	_name_label.text = label
	_name_label.add_theme_color_override(&"font_color", SECOND_PRESS_COLOR if is_shown else _normal_name_color)
	add_theme_stylebox_override(&"panel", second_press_style if is_shown else _normal_style)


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
