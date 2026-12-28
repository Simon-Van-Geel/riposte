## Global singleton managing Specialist cards (SP) unlocking, selection, and activation.
##
## Register as an Autoload named "SPManager" in project.godot (after QuestManager):
##   SPManager="*res://autoloads/sp_manager.gd"
extends Node

# ── Signals ──────────────────────────────────────────────
signal sp_unlocked(sp: SPData)
## Une carte vient d'être gagnée : à annoncer au joueur (pas émis pour les cartes déjà connues).
signal sp_gained
signal sp_activated(sp: SPData)
signal sp_deactivated(sp: SPData)
signal sp_toggled(sp: SPData, is_active: bool)
signal selected_sp_changed(sp: SPData)
## Une compétence a changé de version, ou les choix viennent d'être rechargés.
signal variants_changed

# ── Constants ────────────────────────────────────────────
const SP_FOLDER: String = "res://data/sps/"
const DEFAULT_SP_PATHS: PackedStringArray = [
	"res://data/sps/sp_guerrier.tres",
	"res://data/sps/sp_mage.tres",
	"res://data/sps/sp_assassin.tres",
]

# ── State ────────────────────────────────────────────────
## sp_id (String) -> SPData
var _known_sps: Dictionary = {}
## Ordered list of unlocked SP cards.
var unlocked_sps: Array[SPData] = []
## Index of the currently equipped SP inside [member unlocked_sps].
var selected_sp_index: int = 0
## Currently active SP transformation (null = normal form).
var active_sp: SPData = null
## Cartes gagnées pas encore annoncées : le chargement précède l'écran de jeu.
var unannounced_sps: Array[SPData] = []
## Variante choisie pour chaque compétence : "sp_id/skill_id" -> variant_id. Absente : version de départ.
var _variant_choices: Dictionary[String, String] = {}


# ── Lifecycle ────────────────────────────────────────────

func _ready() -> void:
	_load_known_sps()
	QuestManager.quest_completed.connect(_on_quest_completed)


# ── Public API ───────────────────────────────────────────

## Registers an [SPData] asset so it can be unlocked by quests.
func register_sp(sp: SPData) -> void:
	if sp == null or sp.sp_id.is_empty():
		return
	_known_sps[sp.sp_id] = sp


## Unlocks the SP matching [param sp_id] if known and not yet unlocked.
func unlock_sp(sp_id: String) -> bool:
	if sp_id.is_empty():
		return false

	if not _known_sps.has(sp_id):
		push_warning("[SPManager] SP inconnue : '%s'" % sp_id)
		return false

	var sp: SPData = _known_sps[sp_id] as SPData
	if is_sp_unlocked(sp_id):
		print("[SPManager] SP déjà débloquée : %s (%s)" % [sp.sp_name, sp_id])
		return false

	unlocked_sps.append(sp)
	if unlocked_sps.size() == 1:
		selected_sp_index = 0
		selected_sp_changed.emit(sp)

	print("[SPManager] SP débloquée : %s (%s) ! [T] Activer | [R] Changer" % [
		sp.sp_name,
		sp_id,
	])
	sp_unlocked.emit(sp)
	announce_sp(sp)
	return true


## Garde [param sp] à annoncer jusqu'à ce que l'écran de jeu l'affiche.
func announce_sp(sp: SPData) -> void:
	if not unannounced_sps.has(sp):
		unannounced_sps.append(sp)
	sp_gained.emit()


## Renvoie les cartes à annoncer et vide la liste.
func take_unannounced_sps() -> Array[SPData]:
	var result: Array[SPData] = unannounced_sps.duplicate()
	unannounced_sps.clear()
	return result


## Returns the currently equipped [SPData], or [code]null[/code] if none is unlocked.
func get_selected_sp() -> SPData:
	if unlocked_sps.is_empty():
		return null
	selected_sp_index = clampi(selected_sp_index, 0, unlocked_sps.size() - 1)
	return unlocked_sps[selected_sp_index]


## Activates or deactivates the currently selected SP.
func toggle_selected_sp() -> void:
	var sp: SPData = get_selected_sp()
	if sp == null:
		print("[SPManager] Aucune SP débloquée pour le moment.")
		return
	toggle_sp(sp.sp_id)


## Cycles to the next unlocked SP (preserving active/inactive state).
func cycle_selected_sp() -> void:
	if unlocked_sps.is_empty():
		print("[SPManager] Aucune SP débloquée.")
		return

	if unlocked_sps.size() == 1:
		print("[SPManager] Une seule SP débloquée : %s" % unlocked_sps[0].sp_name)
		return

	var was_active: bool = active_sp != null
	if was_active:
		deactivate_sp()

	selected_sp_index = (selected_sp_index + 1) % unlocked_sps.size()
	var next_sp: SPData = unlocked_sps[selected_sp_index]
	print("[SPManager] SP équipée : %s" % next_sp.sp_name)
	selected_sp_changed.emit(next_sp)

	if was_active:
		toggle_sp(next_sp.sp_id)


## Activates [param sp_id] if unlocked, or deactivates it if already active.
func toggle_sp(sp_id: String) -> void:
	if active_sp != null and active_sp.sp_id == sp_id:
		deactivate_sp()
		return

	var target_index: int = _find_unlocked_index(sp_id)
	if target_index == -1:
		print("[SPManager] Impossible d'activer '%s' : SP non débloquée." % sp_id)
		return

	if active_sp != null:
		deactivate_sp()

	selected_sp_index = target_index
	var sp: SPData = unlocked_sps[target_index]
	active_sp = sp
	print("[SPManager] SP activée : %s (Dégâts x%.2f | Vitesse x%.2f)" % [
		sp.sp_name,
		sp.damage_multiplier,
		sp.speed_multiplier,
	])
	sp_activated.emit(sp)
	sp_toggled.emit(sp, true)


## Returns to normal form if a SP is currently active.
func deactivate_sp() -> void:
	if active_sp == null:
		return

	var previous: SPData = active_sp
	active_sp = null
	print("[SPManager] SP désactivée : %s (retour à la forme normale)" % previous.sp_name)
	sp_deactivated.emit(previous)
	sp_toggled.emit(previous, false)


func is_sp_unlocked(sp_id: String) -> bool:
	return _find_unlocked_index(sp_id) != -1


func is_sp_active() -> bool:
	return active_sp != null


## Returns the [SPData] matching [param sp_id] if registered, or [code]null[/code].
func get_sp(sp_id: String) -> SPData:
	if _known_sps.has(sp_id):
		return _known_sps[sp_id] as SPData
	return null


func get_damage_multiplier() -> float:
	if active_sp != null:
		return active_sp.damage_multiplier
	return 1.0


func get_speed_multiplier() -> float:
	if active_sp != null:
		return active_sp.speed_multiplier
	return 1.0


# ── Variantes ────────────────────────────────────────────

## Compétences de [param sp] qui ont des variantes, dans l'ordre des touches, défense d'abord.
func get_skills_with_variants(sp: SPData) -> Array[SkillData]:
	var result: Array[SkillData] = []
	if sp == null:
		return result
	if not get_variants(sp, sp.defense_skill).is_empty():
		result.append(sp.defense_skill)
	for skill: SkillData in sp.skills:
		if not get_variants(sp, skill).is_empty():
			result.append(skill)
	return result


## Variantes de [param base_skill], sans la version de départ.
func get_variants(sp: SPData, base_skill: SkillData) -> Array[SkillData]:
	var result: Array[SkillData] = []
	if sp == null or base_skill == null:
		return result
	for variant: SkillData in sp.variants:
		if variant.skill_id == base_skill.skill_id:
			result.append(variant)
	return result


## Version choisie de [param base_skill], la version de départ d'une compétence de [param sp].
func get_chosen_skill(sp: SPData, base_skill: SkillData) -> SkillData:
	if sp == null or base_skill == null or _variant_choices.is_empty():
		return base_skill
	return _find_variant(sp, base_skill, _variant_choices.get(_get_variant_key(sp, base_skill), ""))


## Choisit une version de [param base_skill]. [param variant_id] vide : la version de départ.
## Renvoie [code]true[/code] si le choix a changé.
func choose_variant(sp: SPData, base_skill: SkillData, variant_id: String) -> bool:
	var chosen: SkillData = _find_variant(sp, base_skill, variant_id)
	if chosen.variant_id != variant_id or chosen == get_chosen_skill(sp, base_skill):
		return false
	if variant_id.is_empty():
		_variant_choices.erase(_get_variant_key(sp, base_skill))
	else:
		_variant_choices[_get_variant_key(sp, base_skill)] = variant_id
	variants_changed.emit()
	return true


## Copie des choix, à sauvegarder.
func get_variant_choices() -> Dictionary[String, String]:
	return _variant_choices.duplicate()


## Remplace tous les choix. Une variante qui n'existe plus redevient la version de départ.
func restore_variant_choices(choices: Dictionary[String, String]) -> void:
	_variant_choices = choices.duplicate()
	variants_changed.emit()


func _get_variant_key(sp: SPData, base_skill: SkillData) -> String:
	return "%s/%s" % [sp.sp_id, base_skill.skill_id]


func _find_variant(sp: SPData, base_skill: SkillData, variant_id: String) -> SkillData:
	for variant: SkillData in get_variants(sp, base_skill):
		if variant.variant_id == variant_id:
			return variant
	return base_skill


# ── Internals ────────────────────────────────────────────

func _find_unlocked_index(sp_id: String) -> int:
	for i: int in range(unlocked_sps.size()):
		if unlocked_sps[i] != null and unlocked_sps[i].sp_id == sp_id:
			return i
	return -1


func _on_quest_completed(quest: QuestData) -> void:
	if quest == null or quest.reward_sp_id.is_empty():
		return
	unlock_sp(quest.reward_sp_id)


func _load_known_sps() -> void:
	for path: String in DEFAULT_SP_PATHS:
		var sp: SPData = load(path) as SPData
		register_sp(sp)

	var dir: DirAccess = DirAccess.open(SP_FOLDER)
	if dir == null:
		return

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir():
			var clean_name: String = file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres"):
				var sp: SPData = load(SP_FOLDER + clean_name) as SPData
				register_sp(sp)
		file_name = dir.get_next()
	dir.list_dir_end()
