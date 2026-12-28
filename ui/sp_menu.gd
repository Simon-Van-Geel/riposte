## Menu de la SP équipée : son principe, ses compétences, et les deux versions au choix de chacune.
## La touche P l'ouvre et la ferme.
##
## Les compétences de la classe de base n'y sont pas : il n'y a rien à y choisir.
class_name SPMenu
extends KeyMenu

@onready var _title: Label = %TitleLabel
@onready var _description: Label = %DescriptionLabel
@onready var _status: Label = %StatusLabel
@onready var _rows: VBoxContainer = %SkillRows
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	super()
	_close_button.pressed.connect(close)


func _show_content() -> void:
	for row: Node in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()

	var sp: SPData = SPManager.get_selected_sp()
	_title.text = sp.sp_name.to_upper() if sp != null else "SPÉCIALISATION"
	_description.text = sp.description if sp != null else "Aucune SP débloquée pour l'instant."
	_description.visible = not _description.text.is_empty()
	_status.visible = sp != null and SPManager.active_sp != sp

	var first_choice: Button = null
	for skill: SkillData in SPManager.get_sp_skills(sp):
		var row := SkillChoiceRow.new()
		_rows.add_child(row)
		row.setup(sp, skill)
		row.version_chosen.connect(_mark_changed)
		if first_choice == null:
			first_choice = row.get_chosen_button()
	(first_choice if first_choice != null else _close_button).grab_focus()
