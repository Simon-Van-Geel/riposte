## Vérifie l'expérience, les niveaux, les statistiques, leur sauvegarde et leur affichage.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_progression.gd
extends "res://tools/test_combat.gd"

const SAVE_FILE: String = "user://savegame.save"

var _state: Node
var _save: Node


func _run_tests() -> void:
	_suite = "test_progression"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")

	_test_level_up()
	_test_several_levels_at_once()
	_test_max_level()
	_test_level_up_heals_hp_only()
	_test_level_up_while_dead()
	_test_spend_and_reset()
	_test_vitality_keeps_hp_ratio()
	_test_save_round_trip()
	_test_old_save()
	_test_broken_save()
	_test_new_game()
	_save.call(&"reset_save")


# ── Expérience et niveaux ────────────────────────────────

func _test_level_up() -> void:
	_new_game()
	_state.call(&"add_xp", 99)
	_check(_level() == 1 and _xp() == 99, "99 points ne suffisent pas pour le niveau 2")
	_state.call(&"add_xp", 1)
	_check(_level() == 2 and _xp() == 0, "100 points donnent le niveau 2")
	_state.call(&"add_xp", 250)
	_check(_level() == 3 and _xp() == 50, "l'expérience en trop compte pour la suite")
	_check(_unspent() == 6, "3 points par niveau gagné")


func _test_several_levels_at_once() -> void:
	_new_game()
	var levels: Array[int] = []
	var on_level_up := func(level: int) -> void: levels.append(level)
	_state.connect(&"leveled_up", on_level_up)
	_state.call(&"add_xp", 1685)
	_state.disconnect(&"leveled_up", on_level_up)
	_check(_level() == 6 and _xp() == 185, "l'étage 1 complet mène au niveau 6")
	_check(levels == [6], "une seule célébration pour plusieurs niveaux")


func _test_max_level() -> void:
	_new_game()
	_state.call(&"add_xp", 1000000)
	_check(_level() == 20 and _xp() == 0, "niveau 20 au maximum")
	_check(_unspent() == 57, "57 points au niveau 20")
	_state.call(&"add_xp", 500)
	_check(_level() == 20 and _xp() == 0, "plus d'expérience au niveau maximum")


func _test_level_up_heals_hp_only() -> void:
	_new_game()
	_state.call(&"set_hp", 20)
	_state.set(&"current_potions", 1)
	_state.call(&"add_xp", 50)
	_check(_hp() == 20, "pas de soin sans niveau gagné")
	_state.call(&"add_xp", 50)
	_check(_hp() == 100, "un niveau rend tous les PV")
	_check(_state.get(&"current_potions") == 1, "un niveau ne rend pas les potions")


func _test_level_up_while_dead() -> void:
	_new_game()
	_state.set(&"current_hp", 0)
	_state.set(&"is_dead", true)
	_state.call(&"add_xp", 100)
	_check(_level() == 2, "l'expérience compte même après la mort")
	_check(_hp() == 0, "un niveau ne ressuscite pas le joueur")
	_state.set(&"is_dead", false)


# ── Points et statistiques ───────────────────────────────

func _test_spend_and_reset() -> void:
	_new_game()
	_check(not _spend(&"strength"), "aucun point à placer au niveau 1")
	_state.call(&"add_xp", 300)
	_check(_spend(&"strength") and _points(&"strength") == 1 and _unspent() == 5, "un point placé en Force")
	_check(_spend(&"agility", 10) and _points(&"agility") == 5 and _unspent() == 0,
		"on ne place pas plus de points qu'il n'en reste")
	_check(not _spend(&"spirit"), "plus aucun point à placer")
	_state.call(&"reset_points")
	_check(_unspent() == 6 and _points(&"strength") == 0, "la réinitialisation rend tous les points")
	_check(not _spend(&"inconnue") and _unspent() == 6, "une statistique inconnue ne coûte rien")


func _test_vitality_keeps_hp_ratio() -> void:
	_new_game()
	_state.call(&"add_xp", 1000000)
	_state.call(&"set_hp", 50)
	_spend(&"vitality", 20)
	_check(_state.get(&"max_hp") == 200 and _hp() == 100, "la Vitalité garde la proportion de PV")
	_state.call(&"reset_points")
	_check(_state.get(&"max_hp") == 100 and _hp() == 50, "la réinitialisation garde la proportion de PV")

	for start: int in [1, 2, 37]:
		_state.call(&"set_hp", start)
		for cycle: int in 30:
			for i: int in 11:
				_spend(&"vitality", 5)
			_state.call(&"reset_points")
		_check(_hp() == start, "répartir en boucle ne soigne pas et ne tue pas (%d PV)" % start)


# ── Sauvegarde ───────────────────────────────────────────

func _test_save_round_trip() -> void:
	_new_game()
	_state.call(&"add_xp", 1685)
	_spend(&"vitality", 4)
	_spend(&"spirit", 3)
	_state.call(&"set_hp", 60)
	_save.call(&"save_game")
	_forget_progression()
	_save.call(&"load_game")
	_check(_level() == 6 and _xp() == 185, "niveau et expérience rechargés")
	_check(_points(&"vitality") == 4 and _points(&"spirit") == 3 and _unspent() == 8, "points rechargés")
	_check(_state.get(&"max_hp") == 120 and _hp() == 60, "PV rechargés avec la Vitalité")


func _test_old_save() -> void:
	_new_game()
	_write_save(func(data: Dictionary) -> void:
		for key: String in ["level", "xp", "stat_points"]:
			data["player"].erase(key)
		data["player"]["current_hp"] = 40
		data["quests"]["completed"] = [
			{"quest_id": "quest_f1_mushnub"}, {"quest_id": "quest_f1_orc"}, {"quest_id": "quest_f1_boss"},
			{"quest_id": "quest_f2_warrior"}, {"quest_id": "quest_f2_mage"}, {"quest_id": "quest_f2_boss"},
		]
	)
	_save.call(&"load_game")
	_check(_level() == 8 and _xp() == 120 and _unspent() == 21, "une ancienne partie démarre au niveau 8")
	_check(_hp() == 40, "charger une ancienne partie ne soigne pas")
	for i: int in 3:
		_save.call(&"save_game")
		_save.call(&"load_game")
	_check(_level() == 8 and _xp() == 120, "l'expérience des anciennes quêtes n'est donnée qu'une fois")


func _test_broken_save() -> void:
	_new_game()
	_write_save(func(data: Dictionary) -> void:
		data["player"]["level"] = 3
		data["player"]["xp"] = 10
		data["player"]["stat_points"] = {"strength": 50, "vitality": 2}
	)
	_save.call(&"load_game")
	_check(_level() == 3 and _unspent() == 6, "des points en trop sont tous rendus")

	_write_save(func(data: Dictionary) -> void:
		data["player"]["level"] = 999
		data["player"]["xp"] = -5
		data["player"]["stat_points"] = {"strength": -4, "inconnue": 3, "spirit": "abc"}
	)
	_save.call(&"load_game")
	_check(_level() == 20 and _xp() == 0 and _unspent() == 57, "valeurs impossibles corrigées")


func _test_new_game() -> void:
	_new_game()
	_state.call(&"add_xp", 1685)
	_spend(&"vitality", 5)
	_save.call(&"reset_save")
	_check(_level() == 1 and _xp() == 0 and _unspent() == 0, "une nouvelle partie repart du niveau 1")
	_check(_state.get(&"max_hp") == 100 and _hp() == 100, "une nouvelle partie repart à 100 PV")


# ── Outils ───────────────────────────────────────────────

func _new_game() -> void:
	_save.call(&"reset_save")


## Remet la progression à zéro en mémoire, sans toucher au fichier.
func _forget_progression() -> void:
	_state.call(&"restore_progression", 1, 0, {})


## Sauvegarde la partie, puis modifie le fichier avec [param change].
func _write_save(change: Callable) -> void:
	_save.call(&"save_game")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_FILE))
	change.call(data)
	var file: FileAccess = FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _level() -> int:
	var level: Variant = _state.get(&"level")
	return level if level != null else -1


func _xp() -> int:
	var xp: Variant = _state.get(&"xp")
	return xp if xp != null else -1


func _hp() -> int:
	return _state.get(&"current_hp")


func _unspent() -> int:
	return _state.call(&"get_unspent_points")


func _points(stat: StringName) -> int:
	return (_state.get(&"stat_points") as Dictionary).get(stat, 0)


func _spend(stat: StringName, amount: int = 1) -> bool:
	return _state.call(&"spend_points", stat, amount)
