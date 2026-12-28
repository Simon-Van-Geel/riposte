## Une compétence dans le menu de la SP : sa touche, son nom, et une carte par version au choix.
##
## Sans choix, elle montre seulement son effet. Les couleurs viennent du thème de `sp_menu.tscn`.
class_name SkillChoiceRow
extends VBoxContainer

## Le joueur a changé de version. Pas émis s'il reprend celle déjà choisie.
signal version_chosen

const KEY_WIDTH: float = 60.0
const CARD_SIZE: Vector2 = Vector2(300.0, 84.0)
const CARD_MARGIN: int = 10

var _sp: SPData = null
var _skill: SkillData = null
## Une carte par version, avec son variant_id.
var _cards: Dictionary[Button, String] = {}


## Construit la ligne de [param skill], une compétence de [param sp].
func setup(sp: SPData, skill: SkillData) -> void:
	_sp = sp
	_skill = skill
	add_theme_constant_override(&"separation", 4)

	var heading := HBoxContainer.new()
	add_child(heading)
	var key_label: Label = _add_label(heading, "KeyLabel", PlayerSkills.get_key_label(_get_slot_index()), &"KeyLabel")
	key_label.custom_minimum_size.x = KEY_WIDTH
	var choices: Array[SkillData] = SPManager.get_choices(sp, skill)
	_add_label(heading, "SkillLabel", _get_title(choices), &"SkillLabel")

	if choices.size() < 2:
		if not skill.description.is_empty():
			_add_label(self, "DescriptionLabel", skill.description)
		return
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 10)
	add_child(line)
	for version: SkillData in choices:
		_add_card(line, version)
	_refresh()


## Carte de la version choisie, ou [code]null[/code] s'il n'y a pas de choix.
func get_chosen_button() -> Button:
	return _cards.find_key(SPManager.get_chosen_skill(_sp, _skill).variant_id)


# ── Internal helpers ─────────────────────────────────────

func _add_card(line: HBoxContainer, version: SkillData) -> void:
	var card := Button.new()
	card.toggle_mode = true
	card.custom_minimum_size = CARD_SIZE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.pressed.connect(_on_card_pressed.bind(version.variant_id))
	line.add_child(card)
	_cards[card] = version.variant_id

	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override(&"separation", 2)
	card.add_child(text)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, CARD_MARGIN)
	_add_label(text, "NameLabel", version.skill_name, &"VersionLabel")
	_add_label(text, "DescriptionLabel", version.description)


func _add_label(parent: Container, label_name: String, text: String, variation: StringName = &"") -> Label:
	var label := Label.new()
	label.name = label_name
	label.text = text
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if variation.is_empty():
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


## Nom de la compétence. Si c'est aussi celui d'une carte, les noms des deux cartes.
func _get_title(choices: Array[SkillData]) -> String:
	if choices.size() < 2 or not choices.has(_skill):
		return _skill.skill_name
	return " ou ".join(choices.map(func(version: SkillData) -> String: return version.skill_name))


func _get_slot_index() -> int:
	return PlayerSkills.DEFENSE_SLOT if _skill == _sp.defense_skill else _sp.skills.find(_skill) + 1


func _on_card_pressed(variant_id: String) -> void:
	if SPManager.choose_variant(_sp, _skill, variant_id):
		version_chosen.emit()
	_refresh()


## Seule la carte de la version choisie reste enfoncée, avec son nom en doré.
func _refresh() -> void:
	var chosen: Button = get_chosen_button()
	for card: Button in _cards:
		card.set_pressed_no_signal(card == chosen)
		(card.find_child("NameLabel", true, false) as Label).theme_type_variation = &"ChosenLabel" if card == chosen else &"VersionLabel"
