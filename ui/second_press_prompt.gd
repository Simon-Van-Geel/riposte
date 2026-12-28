## Rappel sous le joueur : la touche à presser de nouveau, ce qu'elle fait, et le temps qui reste.
class_name SecondPressPrompt
extends PanelContainer

@export var frame_style: StyleBoxFlat
@export var key_style: StyleBoxFlat
@export var fill_style: StyleBoxFlat

@onready var _key_label: Label = $HBox/KeyPanel/KeyLabel
@onready var _name_label: Label = $HBox/VBox/NameLabel
@onready var _time_bar: ProgressBar = $HBox/VBox/TimeBar


func setup(key_text: String) -> void:
	_key_label.text = key_text
	visible = false


## Se cache si [param second_press] vaut [code]null[/code].
func refresh(second_press: SecondPress) -> void:
	visible = second_press != null
	if not visible:
		return
	var color: Color = second_press.get_color()
	_name_label.text = second_press.label
	frame_style.border_color = color
	key_style.bg_color = color
	fill_style.bg_color = color
	_time_bar.value = second_press.time_ratio
	pivot_offset = size * 0.5
	scale = second_press.get_scale()
