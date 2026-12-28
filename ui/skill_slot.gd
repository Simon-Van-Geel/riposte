## Une compétence dans la barre : son nom, sa touche et sa recharge.
##
## Tant que la même touche attend une deuxième pression, la case reste allumée et une ligne fait le tour
## du cadre : ce qu'il en reste est le temps qu'il reste.
class_name SkillSlot
extends PanelContainer

const COOLDOWN_ALPHA: float = 0.65
const READY_FLASH_COLOR: Color = Color(1.25, 1.3, 1.35, 1.0)
const READY_POP_SCALE: Vector2 = Vector2(1.08, 1.08)
const READY_DURATION: float = 0.18
const SECOND_PRESS_COLOR: Color = Color(1.0, 0.82, 0.35)
const SECOND_PRESS_ENDING_COLOR: Color = Color(1.0, 0.36, 0.3)
const COUNTDOWN_WIDTH: float = 4.0
const COUNTDOWN_GLOW_WIDTH: float = 10.0
const COUNTDOWN_GLOW_ALPHA: float = 0.3
const CORNER_RADIUS: float = 6.0
const CORNER_STEPS: int = 4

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
var _countdown_ratio: float = 0.0
var _countdown_color: Color = SECOND_PRESS_COLOR
var _is_on_cooldown: bool = false
var _ready_tween: Tween = null


func setup(skill_name: String, key_text: String) -> void:
	_skill_name = skill_name
	_name_label.text = skill_name
	_key_label.text = key_text


func show_cooldown(remaining: float, total: float) -> void:
	if _is_second_press:
		_hide_second_press()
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


## La même touche déclenche la suite de la compétence : la case reste allumée, avec son décompte.
func show_second_press(second_press: SecondPress) -> void:
	if not _is_second_press:
		_is_second_press = true
		# Rechargée entre-temps, elle le signalera après.
		_is_on_cooldown = true
		_show_time(false)
		add_theme_stylebox_override(&"panel", second_press_style)
		_name_label.add_theme_color_override(&"font_color", SECOND_PRESS_COLOR)
		# La ligne autour du cadre est le seul décompte.
		_cooldown_bar.modulate.a = 0.0
		_stop_ready_flash()
		modulate = Color.WHITE
	_countdown_ratio = second_press.time_ratio
	_countdown_color = SECOND_PRESS_ENDING_COLOR if second_press.is_ending else SECOND_PRESS_COLOR
	_name_label.text = second_press.label
	queue_redraw()


func _hide_second_press() -> void:
	_is_second_press = false
	_name_label.text = _skill_name
	_name_label.add_theme_color_override(&"font_color", _normal_name_color)
	add_theme_stylebox_override(&"panel", _normal_style)
	_cooldown_bar.modulate.a = 1.0
	queue_redraw()


func _draw() -> void:
	if not _is_second_press:
		return
	var line: PackedVector2Array = _get_countdown_line()
	if line.size() < 2:
		return
	draw_polyline(line, Color(_countdown_color, COUNTDOWN_GLOW_ALPHA), COUNTDOWN_GLOW_WIDTH, true)
	draw_polyline(line, _countdown_color, COUNTDOWN_WIDTH, true)


## Ce qui reste du tour du cadre. Il se vide depuis le milieu du haut, dans le sens des aiguilles d'une montre.
func _get_countdown_line() -> PackedVector2Array:
	var outline: PackedVector2Array = _get_outline()
	var length: float = 0.0
	for i: int in outline.size() - 1:
		length += outline[i].distance_to(outline[i + 1])

	var skipped: float = length * (1.0 - _countdown_ratio)
	var line := PackedVector2Array()
	for i: int in outline.size() - 1:
		var step: float = outline[i].distance_to(outline[i + 1])
		if skipped >= step:
			skipped -= step
			continue
		line.append(outline[i].move_toward(outline[i + 1], skipped))
		skipped = 0.0
	if not line.is_empty():
		line.append(outline[outline.size() - 1])
	return line


## Tour du cadre, coins arrondis, du milieu du haut au milieu du haut.
func _get_outline() -> PackedVector2Array:
	var top := Vector2(size.x * 0.5, 0.0)
	var outline := PackedVector2Array([top])
	var centers: Array[Vector2] = [
		Vector2(size.x - CORNER_RADIUS, CORNER_RADIUS), size - Vector2.ONE * CORNER_RADIUS,
		Vector2(CORNER_RADIUS, size.y - CORNER_RADIUS), Vector2.ONE * CORNER_RADIUS]
	for corner: int in centers.size():
		for step: int in CORNER_STEPS + 1:
			var angle: float = (corner - 1 + float(step) / CORNER_STEPS) * PI * 0.5
			outline.append(centers[corner] + Vector2.from_angle(angle) * CORNER_RADIUS)
	outline.append(top)
	return outline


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
