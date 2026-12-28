## Fiche personnage : niveau, expérience, points à répartir et variantes de la SP choisie.
## La touche C l'ouvre et la ferme.
class_name CharacterSheet
extends CanvasLayer

const SceneFaderScript := preload("res://ui/scene_fader.gd")
## Points placés d'un coup avec Maj.
const BULK_POINTS: int = 5

var _has_changes: bool = false

@onready var _level_label: Label = %LevelLabel
@onready var _xp_label: Label = %XPLabel
@onready var _points_label: Label = %PointsLabel
@onready var _variants_panel: Control = %VariantsPanel
@onready var _variants_title: Label = %VariantsTitle
@onready var _variants_scroll: ScrollContainer = %VariantsScroll
@onready var _variant_rows: VBoxContainer = %VariantRows
@onready var _reset_button: Button = %ResetButton
@onready var _close_button: Button = %CloseButton
@onready var _value_labels: Dictionary[StringName, Label] = {
	&"strength": %StrengthValue, &"vitality": %VitalityValue, &"spirit": %SpiritValue, &"agility": %AgilityValue,
}
@onready var _effect_labels: Dictionary[StringName, Label] = {
	&"strength": %StrengthEffect, &"vitality": %VitalityEffect, &"spirit": %SpiritEffect, &"agility": %AgilityEffect,
}
@onready var _add_buttons: Dictionary[StringName, Button] = {
	&"strength": %StrengthButton, &"vitality": %VitalityButton, &"spirit": %SpiritButton, &"agility": %AgilityButton,
}


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	visible = false
	for stat: StringName in _add_buttons:
		_add_buttons[stat].pressed.connect(_on_add_button_pressed.bind(stat))
	_reset_button.pressed.connect(_on_reset_button_pressed)
	_close_button.pressed.connect(close)


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false


## Fiche ouverte, elle passe avant le menu pause : Échap la ferme sans l'ouvrir.
func _input(event: InputEvent) -> void:
	if visible and (_is_key(event, KEY_C) or _is_key(event, KEY_ESCAPE)):
		get_viewport().set_input_as_handled()
		close()


func _unhandled_input(event: InputEvent) -> void:
	if not visible and _is_key(event, KEY_C):
		get_viewport().set_input_as_handled()
		open()


# ── Public API ───────────────────────────────────────────

## Ouvre la fiche et met le jeu en pause, sauf si le joueur est mort ou si un autre menu est ouvert.
func open() -> void:
	if visible or PlayerState.is_dead or get_tree().paused or SceneFaderScript.is_transitioning():
		return
	AudioManager.play_sfx("ui_click")
	Engine.time_scale = 1.0
	get_tree().paused = true
	_has_changes = false
	visible = true
	_build_variant_rows()
	_refresh()
	_focus_available_button()


## Ferme la fiche, relance le jeu et sauvegarde si des points ou une variante ont changé.
func close() -> void:
	if not visible:
		return
	AudioManager.play_sfx("ui_click")
	visible = false
	get_tree().paused = false
	if _has_changes:
		SaveManager.save_game()


## Place un point dans [param stat], ou jusqu'à [constant BULK_POINTS] si [param bulk].
func spend(stat: StringName, bulk: bool) -> void:
	if PlayerState.spend_points(stat, BULK_POINTS if bulk else 1):
		_on_points_changed()


# ── Internal helpers ─────────────────────────────────────

func _on_add_button_pressed(stat: StringName) -> void:
	spend(stat, Input.is_key_pressed(KEY_SHIFT))


func _on_reset_button_pressed() -> void:
	PlayerState.reset_points()
	_on_points_changed()


func _on_points_changed() -> void:
	_has_changes = true
	AudioManager.play_sfx("ui_click")
	_refresh()
	_focus_available_button()


## Une ligne par compétence de la SP choisie qui a des variantes.
func _build_variant_rows() -> void:
	for row: Node in _variant_rows.get_children():
		_variant_rows.remove_child(row)
		row.queue_free()
	var sp: SPData = SPManager.get_selected_sp()
	var skills: Array[SkillData] = SPManager.get_skills_with_variants(sp)
	_variants_panel.visible = not skills.is_empty()
	if skills.is_empty():
		return
	_variants_title.text = "Variantes : %s" % sp.sp_name
	# Sinon, elle se rouvre où elle avait défilé, et les flèches sautent les premières lignes.
	_variants_scroll.scroll_vertical = 0
	for skill: SkillData in skills:
		var row := VariantRow.new()
		_variant_rows.add_child(row)
		row.setup(sp, skill)
		row.version_chosen.connect(_on_version_chosen)
		row.focused.connect(_variants_scroll.ensure_control_visible.bind(row))


func _on_version_chosen() -> void:
	_has_changes = true
	AudioManager.play_sfx("ui_click")


func _refresh() -> void:
	var points: int = PlayerState.get_unspent_points()
	_level_label.text = "Niveau %d" % PlayerState.level
	_xp_label.text = "Niveau maximum atteint" if PlayerState.is_max_level() \
		else "Expérience : %d / %d" % [PlayerState.xp, PlayerState.get_xp_to_next()]
	_points_label.text = "Points à répartir : %d" % points

	var has_spent: bool = false
	for stat: StringName in ProgressionData.STATS:
		var spent: int = PlayerState.get_stat_points(stat)
		has_spent = has_spent or spent > 0
		_value_labels[stat].text = str(spent)
		_effect_labels[stat].text = _get_effect_text(stat, spent)
		_add_buttons[stat].disabled = points <= 0
	_reset_button.disabled = not has_spent


func _get_effect_text(stat: StringName, points: int) -> String:
	var settings: ProgressionData = PlayerState.PROGRESSION
	match stat:
		&"strength":
			return "+%d %% de dégâts à l'épée" % roundi(points * settings.strength_melee_bonus * 100.0)
		&"vitality":
			return "+%d PV" % (points * settings.vitality_hp)
		&"spirit":
			return "+%d %% de dégâts des compétences" % roundi(points * settings.spirit_skill_bonus * 100.0)
		_:
			return "+%d %% de vitesse d'attaque et de recharge" % roundi(points * settings.agility_speed_bonus * 100.0)


## Garde un bouton utilisable sélectionné, pour jouer au clavier.
func _focus_available_button() -> void:
	var focused: Button = get_viewport().gui_get_focus_owner() as Button
	if focused != null and is_ancestor_of(focused) and not focused.disabled:
		return
	var first: Button = _add_buttons[ProgressionData.STATS[0]]
	(_close_button if first.disabled else first).grab_focus()


func _is_key(event: InputEvent, keycode: Key) -> bool:
	var key: InputEventKey = event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == keycode
