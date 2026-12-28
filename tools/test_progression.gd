## Vérifie l'expérience, les niveaux, les statistiques, leur sauvegarde et leur affichage.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_progression.gd
extends "res://tools/test_combat.gd"

const HUD_SCENE: String = "res://ui/hud.tscn"
const SHEET_PATH: String = "CharacterSheet"
const SAVE_FILE: String = "user://savegame.save"
const BACKUP_FILE: String = "user://savegame.save.bak"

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
	_test_interrupted_save()
	_test_new_game()
	_test_multipliers()
	await _test_strength_and_spirit()
	await _test_agility_attack()
	await _test_level_up_during_windup()
	await _test_hud_xp_bar()
	await _test_hud_level_up_message()
	await _test_level_up_celebration()
	await _test_sheet_opens_and_closes()
	await _test_sheet_stays_closed()
	await _test_sheet_spends_points()
	await _test_sheet_saves_once()
	await _test_sheet_stops_combat()
	await _test_sheet_stops_enemy_hit()
	await _test_sheet_keeps_projectile()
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


func _test_multipliers() -> void:
	_new_game()
	_state.call(&"add_xp", 1000000)
	for stat: StringName in [&"strength", &"spirit", &"agility"]:
		_spend(stat, 10)
	_check(is_equal_approx(_state.call(&"get_melee_multiplier"), 1.2), "10 en Force : +20 % sur les coups")
	_check(is_equal_approx(_state.call(&"get_skill_multiplier"), 1.2), "10 en Esprit : +20 % sur les compétences")
	_check(is_equal_approx(_state.call(&"get_attack_speed_multiplier"), 1.1), "10 en Agilité : +10 % de vitesse")
	_check(is_equal_approx(_state.call(&"get_skill_cooldown_multiplier"), 1.0 / 1.1),
		"10 en Agilité : recharge des compétences divisée par 1,1")


func _test_strength_and_spirit() -> void:
	var player: Node3D = await _spawn_player()
	_equip(BOSS_SWORD)
	_state.call(&"add_xp", 1000000)
	_spend(&"strength", 25)
	_spawn_enemy(player, 100000)
	await _spin_once(player)
	_check(_losses == [35], "la Force ne change pas les compétences (%s)" % [_losses])
	var enemy: Node3D = _spawn_enemy(player, 100000)
	_engage(player, enemy)
	await _wait_until(func() -> bool: return not _losses.is_empty(), 1.5)
	_check(_losses == [78], "25 en Force : 58 × 1,5 × 0,9 (%s)" % [_losses])

	player = await _spawn_player()
	_equip(BOSS_SWORD)
	_state.call(&"add_xp", 1000000)
	_spend(&"spirit", 25)
	_spawn_enemy(player, 100000)
	await _spin_once(player)
	_check(_losses == [52], "25 en Esprit : 58 × 1,5 × 0,6 (%s)" % [_losses])
	enemy = _spawn_enemy(player, 100000)
	_engage(player, enemy)
	await _wait_until(func() -> bool: return not _losses.is_empty(), 1.5)
	_check(_losses == [52], "l'Esprit ne change pas les coups (%s)" % [_losses])


## Premier coup du Tourbillon, puis arrêt.
func _spin_once(player: Node3D) -> void:
	player.get_node("Skills").call(&"try_use", 2)
	await _wait_until(func() -> bool: return not _losses.is_empty(), 1.5)
	player.call(&"stop")


func _test_agility_attack() -> void:
	var player: Node3D = await _spawn_player()
	var weapon_manager: Node = player.get(&"weapon_manager")
	_state.call(&"add_xp", 1000000)
	_spend(&"agility", 50)
	_check(is_equal_approx(weapon_manager.call(&"get_current_attack_speed"), 1.5), "50 en Agilité : 1,5 coup par seconde")
	_engage(player, _spawn_enemy(player, 100000))
	await _wait_until(func() -> bool: return _losses.size() >= 3, 4.0)
	_check(_impacts.size() == 3, "trois coups portés avec l'Agilité")
	for i: int in _impacts.size():
		var step: Resource = _load_steps()[i]
		_check(absf(_impacts[i]["position"] - step.get(&"anim_hit_time")) < 0.06,
			"impact %d synchronisé avec l'Agilité (%.2f)" % [i + 1, _impacts[i]["position"]])


func _test_level_up_during_windup() -> void:
	var player: Node3D = await _spawn_player()
	await _start_second_hit(player, _spawn_enemy(player, 1000))
	_state.call(&"add_xp", 100)
	_spend(&"agility", 3)
	await _wait_until(func() -> bool: return _losses.size() >= 2, 1.0)
	_check(_impacts.size() == 2 and _impacts[1]["animation"] == "Melee_1H_Attack_Stab",
		"un niveau gagné pendant l'élan laisse finir le coup")
	_check(player.get_node("HealthComponent").get(&"current_health") == 100, "les PV du joueur suivent le niveau")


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


## Coupure de courant ou plantage pendant l'écriture : la partie précédente est reprise.
func _test_interrupted_save() -> void:
	_new_game()
	_save_at_level(3)
	_save_at_level(5)
	_write_text(SAVE_FILE, "{ \"player\": { \"lev")
	_state.call(&"restore_progression", 1, 0, {})
	_check(_save.call(&"load_game") and _level() == 3, "une sauvegarde coupée en route est remplacée par la précédente")

	_save_at_level(6)
	_write_text(SAVE_FILE, "")
	_save.call(&"load_game")
	_check(_level() == 3, "une sauvegarde abîmée ne remplace jamais la copie de secours")

	_save_at_level(7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_FILE))
	_check(_save.call(&"has_save"), "la copie de secours suffit pour continuer")
	_save.call(&"load_game")
	_check(_level() == 3, "la copie de secours se charge sans la sauvegarde")

	_write_text(SAVE_FILE, "abc")
	_write_text(BACKUP_FILE, "abc")
	_check(not _save.call(&"load_game"), "deux fichiers illisibles ne se chargent pas")

	_save_at_level(8)
	_save_at_level(9)
	_save.call(&"reset_save")
	_check(not _save.call(&"has_save") and not _save.call(&"load_game"), "une nouvelle partie efface aussi la copie de secours")


func _save_at_level(level: int) -> void:
	_state.call(&"restore_progression", level, 0, {})
	_save.call(&"save_game")


func _write_text(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _test_new_game() -> void:
	_new_game()
	_state.call(&"add_xp", 1685)
	_spend(&"vitality", 5)
	_save.call(&"reset_save")
	_check(_level() == 1 and _xp() == 0 and _unspent() == 0, "une nouvelle partie repart du niveau 1")
	_check(_state.get(&"max_hp") == 100 and _hp() == 100, "une nouvelle partie repart à 100 PV")


# ── Affichage ────────────────────────────────────────────

func _test_hud_xp_bar() -> void:
	var hud: Node = await _spawn_hud()
	var bar: ProgressBar = hud.get_node("RootControl/XPBar")
	var label: Label = hud.get_node("RootControl/XPBar/XPLabel")
	var reminder: Control = hud.get_node("RootControl/PointsReminder")
	_check(label.text == "Niv. 1   0 / 100" and bar.value == 0.0, "barre vide au niveau 1 (%s)" % label.text)
	_check(not reminder.visible, "pas de rappel sans point à placer")

	_state.call(&"add_xp", 1685)
	_check(label.text == "Niv. 6   185 / 600", "niveau et expérience affichés (%s)" % label.text)
	_check(bar.max_value == 600.0 and bar.value == 185.0, "barre remplie à 185 sur 600")
	_check(reminder.visible and (reminder as Label).text == "[C] Points à répartir : 15", "rappel des points à placer")
	_spend(&"strength", 15)
	_check(not reminder.visible, "le rappel disparaît quand tout est placé")

	_state.call(&"add_xp", 1000000)
	_check(label.text == "Niv. 20   Niveau max" and bar.value == bar.max_value, "barre pleine au niveau maximum")
	_save.call(&"reset_save")
	_check(label.text == "Niv. 1   0 / 100", "barre remise à zéro pour une nouvelle partie")


func _test_hud_level_up_message() -> void:
	var hud: Node = await _spawn_hud()
	var panel: Control = hud.get_node("RootControl/LevelUpPanel")
	var label: Label = hud.get_node("RootControl/LevelUpPanel/LevelUpLabel")
	_check(not panel.visible, "pas de message au départ")
	_state.call(&"add_xp", 100)
	_check(panel.visible and label.text == "Niveau 2 !\n3 points à répartir", "message de niveau (%s)" % label.text)
	await create_timer(3.5).timeout
	_check(not panel.visible, "le message disparaît seul")
	_state.call(&"restore_progression", 8, 0, {})
	_check(not panel.visible, "pas de message au chargement d'une partie")


func _test_level_up_celebration() -> void:
	await _spawn_player()
	var library: Resource = load("res://data/audio_library.tres")
	_check(library.call(&"get_stream", "level_up") is AudioStream, "son de montée de niveau présent")
	var before: int = _world.get_child_count()
	_state.call(&"add_xp", 100)
	_check(_world.get_child_count() > before, "éclat de lumière autour du joueur")


# ── Fiche personnage ─────────────────────────────────────

func _test_sheet_opens_and_closes() -> void:
	var hud: Node = await _spawn_hud()
	var sheet: CanvasLayer = hud.get_node(SHEET_PATH)
	_check(not sheet.visible, "fiche fermée au départ")
	await _press(KEY_C)
	_check(sheet.visible and paused, "C ouvre la fiche et met le jeu en pause")
	await _press(KEY_C)
	_check(not sheet.visible and not paused, "C ferme la fiche et relance le jeu")
	await _press(KEY_C)
	await _press(KEY_ESCAPE)
	_check(not sheet.visible and not paused, "Échap ferme la fiche")
	_check(not (hud.get_node("PauseMenu") as CanvasLayer).visible, "Échap n'ouvre pas le menu pause en fermant la fiche")
	await _press(KEY_C)
	hud.queue_free()
	await process_frame
	await process_frame
	_check(not paused, "quitter la scène fiche ouverte relance le jeu")


func _test_sheet_stays_closed() -> void:
	var hud: Node = await _spawn_hud()
	var sheet: CanvasLayer = hud.get_node(SHEET_PATH)
	await _press(KEY_ESCAPE)
	await _press(KEY_C)
	_check(not sheet.visible and paused, "pas de fiche par-dessus le menu pause")
	await _press(KEY_ESCAPE)
	_check(not paused, "le menu pause se ferme normalement")
	_state.set(&"is_dead", true)
	await _press(KEY_C)
	_check(not sheet.visible and not paused, "pas de fiche quand le joueur est mort")
	_state.set(&"is_dead", false)


func _test_sheet_spends_points() -> void:
	var hud: Node = await _spawn_hud()
	var sheet: CanvasLayer = hud.get_node(SHEET_PATH)
	_state.call(&"add_xp", 1685)
	await _press(KEY_C)
	_check(_sheet_text(sheet, "LevelLabel") == "Niveau 6", "niveau affiché dans la fiche")
	_check(_sheet_text(sheet, "XPLabel") == "Expérience : 185 / 600", "expérience affichée dans la fiche")
	_check(_sheet_text(sheet, "PointsLabel") == "Points à répartir : 15", "points affichés dans la fiche")

	var add_strength: Button = _sheet_node(sheet, "StrengthButton")
	add_strength.pressed.emit()
	_check(_points(&"strength") == 1, "+ place un point")
	_check(_sheet_text(sheet, "StrengthValue") == "1" and _sheet_text(sheet, "StrengthEffect") == "+2 % de dégâts à l'épée",
		"effet de la Force affiché (%s)" % _sheet_text(sheet, "StrengthEffect"))
	sheet.call(&"spend", &"vitality", true)
	sheet.call(&"spend", &"spirit", true)
	_check(_points(&"vitality") == 5 and _points(&"spirit") == 5, "Maj + clic place 5 points")
	_check(_sheet_text(sheet, "VitalityEffect") == "+25 PV" \
			and _sheet_text(sheet, "SpiritEffect") == "+10 % de dégâts des compétences", "effets affichés")
	sheet.call(&"spend", &"agility", true)
	_check(_points(&"agility") == 4 and _unspent() == 0, "Maj + clic place ce qui reste")
	_check(_sheet_text(sheet, "AgilityEffect") == "+4 % de vitesse d'attaque et de recharge", "effet de l'Agilité affiché")
	_check(add_strength.disabled, "+ grisé sans point à placer")
	(_sheet_node(sheet, "ResetButton") as Button).pressed.emit()
	_check(_unspent() == 15 and not add_strength.disabled, "Réinitialiser rend les points")
	_check((_sheet_node(sheet, "ResetButton") as Button).disabled, "Réinitialiser grisé sans point placé")
	await _press(KEY_C)


func _test_sheet_saves_once() -> void:
	var hud: Node = await _spawn_hud()
	var sheet: CanvasLayer = hud.get_node(SHEET_PATH)
	var saves: Array[int] = [0]
	var on_saved := func() -> void: saves[0] += 1
	_save.connect(&"game_saved", on_saved)
	_state.call(&"add_xp", 300)
	await _press(KEY_C)
	await _press(KEY_C)
	_check(saves[0] == 0, "fermer sans changement ne sauvegarde pas")
	await _press(KEY_C)
	sheet.call(&"spend", &"strength", true)
	await _press(KEY_ESCAPE)
	_check(saves[0] == 1, "fermer après un changement sauvegarde une fois")
	_save.disconnect(&"game_saved", on_saved)
	_save.call(&"load_game")
	_check(_points(&"strength") == 5, "points de la fiche rechargés")


func _test_sheet_stops_combat() -> void:
	var hud: Node = await _spawn_hud()
	var player: Node3D = get_first_node_in_group(&"player")
	await _start_second_hit(player, _spawn_enemy(player, 1000))
	await _press(KEY_C)
	await create_timer(0.6).timeout
	_check(_losses.size() == 1, "aucun coup pendant que la fiche est ouverte")
	await _press(KEY_C)
	await _wait_until(func() -> bool: return _losses.size() >= 2, 1.0)
	_check(_losses.size() == 2, "le coup reprend à la fermeture de la fiche")
	hud.queue_free()


func _test_sheet_stops_enemy_hit() -> void:
	var hud: Node = await _spawn_hud()
	var player: Node3D = get_first_node_in_group(&"player")
	var enemy: Node3D = _spawn_enemy(player, 1000)
	enemy.set(&"_target", player)
	enemy.call(&"_perform_attack")
	await _press(KEY_C)
	await create_timer(1.0).timeout
	_check(paused and _hp() == 100, "un ennemi en plein élan ne touche pas pendant la fiche (%d PV)" % _hp())
	await _press(KEY_C)
	await _wait_until(func() -> bool: return _hp() < 100, 1.0)
	_check(_hp() < 100, "le coup de l'ennemi reprend à la fermeture de la fiche")
	hud.queue_free()


func _test_sheet_keeps_projectile() -> void:
	var hud: Node = await _spawn_hud()
	var projectile: Node3D = (load("res://combat/skill_projectile.tscn") as PackedScene).instantiate()
	_world.add_child(projectile)
	await _press(KEY_C)
	await create_timer(projectile.get(&"lifetime") + 0.3).timeout
	_check(is_instance_valid(projectile), "le projectile du joueur attend la fermeture de la fiche")
	await _press(KEY_C)
	hud.queue_free()


# ── Outils ───────────────────────────────────────────────

func _spawn_hud() -> Node:
	await _spawn_player()
	var hud: Node = (load(HUD_SCENE) as PackedScene).instantiate()
	_world.add_child(hud)
	await process_frame
	return hud


func _press(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		root.push_input(event)
	await process_frame


func _sheet_node(sheet: Node, node_name: String) -> Node:
	return sheet.find_child(node_name, true, false)


func _sheet_text(sheet: Node, node_name: String) -> String:
	return (_sheet_node(sheet, node_name) as Label).text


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
