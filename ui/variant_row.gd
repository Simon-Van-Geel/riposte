## Une compétence dans la fiche personnage : sa touche, ses versions au choix et l'effet de celle choisie.
##
## Les couleurs viennent du thème du panneau, dans `character_sheet.tscn`.
class_name VariantRow
extends VBoxContainer

## Le joueur a changé de version. Pas émis s'il reprend celle déjà choisie.
signal version_chosen
## Un de ses boutons est sélectionné : la ligne doit être visible en entier.
signal focused

const KEY_WIDTH: float = 64.0
const BUTTON_HEIGHT: float = 36.0

var _sp: SPData = null
## Version de départ de la compétence.
var _base_skill: SkillData = null
## Un bouton par version, avec son variant_id.
var _buttons: Dictionary[Button, String] = {}
var _description_label: Label = null


## Construit la ligne de [param base_skill], une compétence de [param sp].
func setup(sp: SPData, base_skill: SkillData) -> void:
	_sp = sp
	_base_skill = base_skill
	add_theme_constant_override(&"separation", 3)

	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 8)
	add_child(line)

	var key_label := Label.new()
	key_label.name = "KeyLabel"
	key_label.theme_type_variation = &"KeyLabel"
	key_label.custom_minimum_size.x = KEY_WIDTH
	key_label.text = PlayerSkills.get_key_label(_get_slot_index())
	line.add_child(key_label)

	_add_button(line, base_skill)
	for variant: SkillData in SPManager.get_variants(sp, base_skill):
		_add_button(line, variant)

	_description_label = Label.new()
	_description_label.name = "DescriptionLabel"
	_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_description_label)
	_refresh()


# ── Internal helpers ─────────────────────────────────────

func _add_button(line: HBoxContainer, version: SkillData) -> void:
	var button := Button.new()
	button.text = version.skill_name
	button.toggle_mode = true
	button.custom_minimum_size.y = BUTTON_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Dès l'appui : la liste peut défiler sous le curseur avant qu'il soit relâché.
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.pressed.connect(_on_version_pressed.bind(version.variant_id))
	button.focus_entered.connect(focused.emit)
	line.add_child(button)
	_buttons[button] = version.variant_id


func _get_slot_index() -> int:
	return PlayerSkills.DEFENSE_SLOT if _base_skill == _sp.defense_skill else _sp.skills.find(_base_skill) + 1


func _on_version_pressed(variant_id: String) -> void:
	if SPManager.choose_variant(_sp, _base_skill, variant_id):
		version_chosen.emit()
	_refresh()


## Seul le bouton de la version choisie reste enfoncé.
func _refresh() -> void:
	var chosen: SkillData = SPManager.get_chosen_skill(_sp, _base_skill)
	for button: Button in _buttons:
		button.set_pressed_no_signal(_buttons[button] == chosen.variant_id)
	_description_label.text = chosen.description
