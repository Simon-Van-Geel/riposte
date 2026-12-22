## Vérifie la spécialisation Assassin : déblocage, compétences, dague et animations.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_assassin.gd
extends "res://tools/test_progression.gd"

const ASSASSIN: String = "sp_assassin"

var _sps: Node


func _run_tests() -> void:
	_suite = "test_assassin"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")

	_test_unlock_by_quest()
	_test_old_save_gets_assassin()
	_test_active_sp_restored()
	_test_impossible_active_sp()
	_save.call(&"reset_save")


# ── Déblocage et sauvegarde ──────────────────────────────

func _test_unlock_by_quest() -> void:
	_new_game()
	var quest: Resource = load("res://data/quests/quest_f2_mage.tres")
	_check(quest.get(&"reward_sp_id") == ASSASSIN, "la quête des mages donne l'Assassin")
	root.get_node("QuestManager").emit_signal(&"quest_completed", quest)
	_check(_sps.call(&"is_sp_unlocked", ASSASSIN), "rendre la quête débloque l'Assassin")


func _test_old_save_gets_assassin() -> void:
	_new_game()
	_sps.call(&"unlock_sp", "sp_guerrier")
	_sps.call(&"unlock_sp", "sp_mage")
	_sps.set(&"selected_sp_index", 1)
	_write_save(func(data: Dictionary) -> void:
		data["quests"]["completed"] = [
			{"quest_id": "quest_f1_orc"}, {"quest_id": "quest_f1_boss"}, {"quest_id": "quest_f2_mage"},
		]
	)
	for i: int in 3:
		_save.call(&"load_game")
		_save.call(&"save_game")
	_check(_unlocked_ids() == ["sp_guerrier", "sp_mage", ASSASSIN],
		"une ancienne partie reçoit l'Assassin une seule fois (%s)" % [_unlocked_ids()])
	_check(_sps.call(&"get_selected_sp").get(&"sp_id") == "sp_mage", "la carte choisie ne change pas")


func _test_active_sp_restored() -> void:
	_new_game()
	_activate(ASSASSIN)
	_save.call(&"save_game")
	_sps.call(&"deactivate_sp")
	_save.call(&"load_game")
	_check(_active_id() == ASSASSIN, "la spécialisation active est rétablie (%s)" % _active_id())


func _test_impossible_active_sp() -> void:
	for id: String in ["", "inconnue", "sp_mage"]:
		_new_game()
		_sps.call(&"unlock_sp", "sp_guerrier")
		_write_save(func(data: Dictionary) -> void: data["sp"]["active_sp_id"] = id)
		_save.call(&"load_game")
		_check(_active_id() == "", "aucune spécialisation active avec « %s »" % id)


# ── Outils ───────────────────────────────────────────────

func _activate(sp_id: String) -> void:
	_sps.call(&"unlock_sp", sp_id)
	if _active_id() != sp_id:
		_sps.call(&"toggle_sp", sp_id)


func _active_id() -> String:
	var sp: Resource = _sps.get(&"active_sp")
	return sp.get(&"sp_id") if sp != null else ""


func _unlocked_ids() -> Array:
	return (_sps.get(&"unlocked_sps") as Array).map(func(sp: Resource) -> String: return sp.get(&"sp_id"))
