## Vérifie la SP 1 du Guerrier : mise à terre, Riposte renforcée, Exécution, Coup de bouclier et ses variantes.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_warrior_sp.gd
extends "res://tools/test_riposte.gd"

const DOWN: int = 5
const DASHING: int = 4
const CASTING: int = 6
## Temps à terre demandé par la Riposte renforcée ; un boss en garde 60 %.
const DOWN_TIME: float = 2.5
const RISE_TIME: float = 0.4
## Épée de départ avec le bonus de la SP : 15 × 1,5.
const WEAPON: int = 23
const RECHARGED: String = "Rechargée !"


func _run_tests() -> void:
	_suite = "test_warrior_sp"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")
	_offer_every_version()

	for scene_path: String in FOES:
		await _test_falls_and_rises(scene_path)
		await _test_fall_stops_attack(scene_path)
		await _test_dies_on_the_ground(scene_path)
	await _test_dies_while_moving()
	await _test_no_fall()
	await _test_player_dies_meanwhile()
	await _test_pause_keeps_enemy_down()

	for scene_path: String in FOES:
		await _test_riposte_knocks_down(scene_path)
	await _test_base_riposte_does_not()
	await _test_thrown_back_line_knocks_down()
	await _test_shared_riposte_cooldown()

	await _test_execution_timing()
	await _test_execution_on_grounded()
	await _test_execution_no_target()
	await _test_execution_lunge_and_click()
	await _test_execution_only_target()
	await _test_execution_misses()
	await _test_riposte_interrupts_execution()
	await _test_nothing_else_interrupts_execution()
	await _test_execution_player_dies()
	await _test_execution_pause_and_sp_change()

	await _test_bash()
	await _test_bash_range_and_wall()
	await _test_bash_crosses_enemies()
	await _test_bash_up_close()
	await _test_bash_target_disappears()
	await _test_bash_player_dies()

	await _test_pierce()
	await _test_pierce_diagonal()
	await _test_pierce_width()
	await _test_pierce_keeps_fighting()
	await _test_pierce_fights_nearest()
	await _test_pierce_up_close()
	await _test_pierce_length()
	await _test_pierce_against_wall()
	await _test_pierce_wall_behind_last()
	await _test_pierce_along_wall()
	await _test_pierce_place_taken()
	await _test_pierce_ground_edge()
	await _test_pierce_target_disappears()
	await _test_pierce_player_dies()
	await _test_pierce_needs_clear_target()
	await _test_pierce_not_in_base_version()

	await _test_execution_ignores_cursor()

	await _test_sentence_recharges()
	await _test_sentence_keeps_cooldown()
	await _test_base_execution_never_recharges()
	await _test_sentence_target_dies_meanwhile()
	await _test_sentence_twice_in_a_row()
	await _test_variant_change_keeps_cooldown()

	await _test_throw_bounces()
	await _test_throw_pair()
	await _test_throw_range()
	await _test_throw_walls()
	await _test_throw_leaves_player_free()
	await _test_throw_target_disappears()
	await _test_throw_player_dies()
	await _test_throw_sp_change()
	await _test_throw_keys()

	await _test_early_keys()
	await _test_full_combo()
	await _test_wave_then_sentences()
	_save.call(&"reset_save")


# ── À terre ──────────────────────────────────────────────

func _test_falls_and_rises(scene_path: String) -> void:
	var foe: Node3D = await _spawn_duel(scene_path, FOES[scene_path]["near"], true)
	foe.set_physics_process(true)
	_health(foe).call(&"take_damage", 1, _player)
	var standing: float = _height(foe)
	foe.call(&"knock_down", DOWN_TIME)
	_check(_is_down(foe) and foe.get(&"_state") == DOWN, "%s : tombe" % foe.name)
	await _wait(0.5)
	var lying: float = _height(foe)
	_check(lying < standing * 0.8, "%s : couché (%.2f, debout %.2f)" % [foe.name, lying, standing])
	_health(foe).call(&"take_damage", 5, _player)
	await _wait(_down_time(scene_path) - 0.6)
	_check(_is_down(foe) and absf(_height(foe) - lying) < 0.05, "%s : un coup ne le relève pas" % foe.name)
	await _wait(0.1 + RISE_TIME * 0.5)
	_check(_is_down(foe) and _height(foe) > lying, "%s : se relève" % foe.name)
	await _wait(RISE_TIME * 0.5 + 0.05)
	_check(not _is_down(foe) and _hurts.is_empty(), "%s : debout sans avoir attaqué (%s)" % [foe.name, _hurts])
	await _wait(0.4)
	_check(_hurts.is_empty() and _height(foe) > standing * 0.85, "%s : laisse un instant de répit (%s, %.2f)" % [foe.name, _hurts, _height(foe)])
	await _wait_until(func() -> bool: return not _hurts.is_empty(), 5.0)
	_check(_hurts == [FOES[scene_path]["damage"]], "%s : reprend le combat (%s)" % [foe.name, _hurts])


func _test_fall_stops_attack(scene_path: String) -> void:
	var foe: Node3D = await _spawn_duel(scene_path, FOES[scene_path]["near"])
	await _wait_attack(foe)
	await _wait(0.1)
	foe.call(&"knock_down", DOWN_TIME)
	await _wait(1.2)
	_check(_hurts.is_empty(), "%s : tomber annule son attaque (%s)" % [foe.name, _hurts])
	_check(_effects().is_empty(), "%s : rien ne reste au sol (%s)" % [foe.name, _effects()])


func _test_dies_on_the_ground(scene_path: String) -> void:
	var foe: Node3D = await _spawn_duel(scene_path, 6.0, true)
	foe.set(&"loot_drop_chance", 0.0)
	foe.set_physics_process(true)
	foe.call(&"knock_down", DOWN_TIME)
	await _wait(0.6)
	var foe_name: String = foe.name
	var lying: float = _height(foe)
	_health(foe).call(&"take_damage", 99999, _player)
	await _wait(0.2)
	_check(is_instance_valid(foe) and foe.get(&"_state") == DEAD and absf(_height(foe) - lying) < 0.05, "%s : tué à terre, il y reste" % foe_name)
	await _wait(1.0)
	_check(not is_instance_valid(foe), "%s : tué à terre, il disparaît" % foe_name)


## Tué pendant la chute ou en se relevant : il finit au sol, sans se redresser.
func _test_dies_while_moving() -> void:
	for moment: float in [0.1, DOWN_TIME + 0.2]:
		var foe: Node3D = await _spawn_duel(WARRIOR, 6.0, true)
		foe.set(&"loot_drop_chance", 0.0)
		foe.set_physics_process(true)
		foe.call(&"knock_down", DOWN_TIME)
		await _wait(moment)
		var before: float = _height(foe)
		_health(foe).call(&"take_damage", 99999, _player)
		await _wait(0.1)
		_check(is_instance_valid(foe) and _height(foe) < before, "tué à %.1f s de la chute : il retombe" % moment)
		await _wait(1.2)
		_check(not is_instance_valid(foe), "tué à %.1f s de la chute : il disparaît" % moment)


func _test_no_fall() -> void:
	var foe: Node3D = await _spawn_duel(WARRIOR, 6.0, true)
	for state: int in [RETURNING, DEAD]:
		foe.set(&"_state", state)
		foe.call(&"knock_down", DOWN_TIME)
		_check(foe.get(&"_state") == state, "état %d : ne tombe pas" % state)
	foe.set(&"_state", CHASE)
	foe.set(&"knockdown_resistance", 1.0)
	foe.call(&"knock_down", DOWN_TIME)
	_check(not _is_down(foe), "résistance complète : ne tombe pas")


func _test_player_dies_meanwhile() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 3.0)
	await _wait_attack(foe)
	foe.call(&"knock_down", DOWN_TIME)
	await _wait(0.3)
	_player_health().set(&"current_health", 0)
	await _wait(2.5)
	_check(foe.get(&"_state") == IDLE, "joueur mort entre-temps : le boss se calme")


func _test_pause_keeps_enemy_down() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 3.0)
	foe.call(&"knock_down", DOWN_TIME)
	await _wait(0.5)
	paused = true
	await create_timer(1.5).timeout
	paused = false
	await _wait(0.7)
	_check(_is_down(foe), "la pause arrête le temps à terre")


# ── Riposte renforcée ────────────────────────────────────

func _test_riposte_knocks_down(scene_path: String) -> void:
	var foe: Node3D = await _spawn_warrior_duel(scene_path, FOES[scene_path]["near"])
	# Un shroom mourrait sur le coup.
	_health(foe).set(&"max_health", 1000)
	_health(foe).set(&"current_health", 1000)
	await _wait_attack(foe)
	# L'incantation et le vol du projectile durent plus que la garde.
	await _wait(0.6 if scene_path == MAGE else 0.0)
	_cast(_player, 0)
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 2.0)
	_check(_hurts.is_empty() and _is_down(foe), "%s : la Riposte renforcée le fait tomber (%s)" % [foe.name, _hurts])
	await _wait(0.4)
	_check(scene_path == MAGE or _distance(foe) <= 3.0, "%s : il tombe à portée d'Exécution (%.1f m)" % [foe.name, _distance(foe)])
	await _wait(_down_time(scene_path) - 0.5)
	_check(_is_down(foe), "%s : encore à terre juste avant la fin" % foe.name)
	await _wait(0.1 + RISE_TIME + 0.05)
	_check(not _is_down(foe), "%s : puis debout" % foe.name)


func _test_base_riposte_does_not() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 1.5, true)
	_cast(_player, 0)
	_hit_player(38, foe)
	await _wait(0.3)
	_check(_foe_lost(foe) > 0 and not _is_down(foe), "sans SP, la Riposte ne fait pas tomber")


func _test_thrown_back_line_knocks_down() -> void:
	var boss: Node3D = await _spawn_warrior_duel(GUARDIAN, 3.0)
	_start_line(boss)
	_player.global_position.z += 3.0
	_cast(_player, 0)
	await _wait_until(func() -> bool: return _foe_lost(boss) > 0, 2.0)
	_check(_is_down(boss), "un coup renvoyé de loin fait aussi tomber")


## Sinon, changer de SP rendrait une deuxième garde aussitôt.
func _test_shared_riposte_cooldown() -> void:
	await _spawn_warrior_duel(GUARDIAN, 12.0, true)
	_cast(_player, 0)
	_check(absf(_cooldown(_player, 0) - 6.0) < 0.05, "Riposte renforcée : recharge de 6 s")
	await _wait(1.1)
	_sps.call(&"deactivate_sp")
	_check(absf(_cooldown(_player, 0) - 4.9) < 0.1, "les deux Ripostes partagent leur recharge (%.2f)" % _cooldown(_player, 0))


# ── Exécution ────────────────────────────────────────────

func _test_execution_timing() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 1.4, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 1)
	_check(_player.get(&"_state") == CASTING and _anim(_player) == "Melee_2H_Attack_Chop", "l'épée se lève (%s)" % _anim(_player))
	_check(_glows() == 1, "la lame s'illumine pendant l'élan")
	_check(absf(_cooldown(_player, 1) - 8.0) < 0.05, "Exécution : recharge de 8 s")
	await _wait(0.55)
	_check(_foe_lost(foe) == 0, "pas de dégâts avant 0,6 s (%d)" % _foe_lost(foe))
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 0.2)
	_check(_foe_lost(foe) == WEAPON * 2, "Exécution : × 2 (%d)" % _foe_lost(foe))
	_check_position(_player.get(&"anim_player"), 0.85, "impact de l'Exécution calé sur l'animation")
	await _wait(0.4)
	_check(_player.get(&"current_target") == foe and _player.get(&"_state") == PLAYER_ATTACKING, "il continue d'attaquer cet ennemi")
	await _wait_until(func() -> bool: return _foe_lost(foe) > WEAPON * 2, 2.0)
	_check(_foe_lost(foe) > WEAPON * 2 and _glows() == 0, "l'épée reprend ensuite, sans éclat")


## Le bonus se décide à l'impact : tombé pendant l'élan, il compte ; relevé à temps, non.
func _test_execution_on_grounded() -> void:
	for case: Array in [[0.0, DOWN_TIME, 4], [0.3, DOWN_TIME, 4], [0.0, 0.3, 4], [0.0, 0.05, 2]]:
		var foe: Node3D = await _spawn_warrior_duel(WARRIOR, 1.4, true)
		_health(foe).set(&"max_health", 1000)
		_health(foe).set(&"current_health", 1000)
		foe.set_physics_process(true)
		foe.set(&"attack_damage", 0)
		_player.call(&"set_target", foe, _health(foe))
		_cast(_player, 1)
		await _wait(case[0])
		foe.call(&"knock_down", case[1])
		await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 0.8)
		_check(_foe_lost(foe) == WEAPON * case[2], "à terre %.2f s, %.1f s après le départ : × %d (%d)" % [case[1], case[0], case[2], _foe_lost(foe)])


func _test_execution_no_target() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 3.4, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 1)
	_check(_player.get(&"_state") != CASTING and _cooldown(_player, 1) == 0.0, "à plus de 3 m, l'Exécution ne part pas")


func _test_execution_lunge_and_click() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 2.9, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 1)
	await _wait(0.1)
	_click(Vector3(6.0, 0.0, 0.0))
	await _wait(0.3)
	_check(_flat(_player.global_position) < 0.01 and _player.get(&"_state") == CASTING, "il ne bouge pas pendant l'élan (%s)" % _player.global_position)
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 0.4)
	_check(_foe_lost(foe) > 0 and _distance(foe) < 1.8, "un pas en avant amène l'épée au contact (%.2f m)" % _distance(foe))
	await _wait(2.0)
	_check(_flat(_player.global_position - Vector3(6.0, 0.0, 0.0)) < 0.3, "le clic est exécuté ensuite (%s)" % _player.global_position)


func _test_execution_only_target() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 1.4, true)
	var other: Node3D = await _add_foe(WARRIOR, Vector3(1.2, 0.0, -1.0))
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 1)
	await _wait(0.8)
	_check(_foe_lost(foe) > 0 and _foe_lost(other) == 0, "seul l'ennemi visé est touché (%d, %d)" % [_foe_lost(foe), _foe_lost(other)])


func _test_execution_misses() -> void:
	for is_freed: bool in [false, true]:
		var foe: Node3D = await _spawn_warrior_duel(WARRIOR, 1.4, true)
		_player.call(&"set_target", foe, _health(foe))
		_cast(_player, 1)
		await _wait(0.4)
		if is_freed:
			foe.free()
		else:
			foe.global_position.z = -6.0
		await _wait(0.25)
		_check(is_freed or _foe_lost(foe) == 0, "cible partie : le coup est dans le vide")
		await _wait(0.3)
		_check(_player.get(&"_state") != CASTING, "cible partie ou disparue (%s) : il reprend la main" % is_freed)


func _test_riposte_interrupts_execution() -> void:
	var foe: Node3D = await _spawn_warrior_duel(GUARDIAN, 1.4, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 1)
	await _wait(0.3)
	await _press(KEY_SPACE)
	_check(_player.get(&"_state") == GUARDING and _anim(_player) == "Melee_Blocking", "Espace interrompt l'Exécution (%s)" % _anim(_player))
	await _wait(0.5)
	_check(_foe_lost(foe) == 0 and _cooldown(_player, 1) > 7.0, "le coup est annulé et sa recharge perdue (%d, %.1f)" % [_foe_lost(foe), _cooldown(_player, 1)])
	_hit_player(38, foe)
	await _wait(0.3)
	_check(_hurts.is_empty() and _is_down(foe), "la garde levée protège et fait tomber")


func _test_nothing_else_interrupts_execution() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 1.4, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 1)
	await _wait(0.2)
	_cast(_player, 2)
	_check(_cooldown(_player, 2) == 0.0 and _player.get(&"_state") == CASTING, "le Coup de bouclier n'interrompt pas l'Exécution")
	_hit_player(10, foe)
	await _wait(0.5)
	_check(_hurts == [10] and _foe_lost(foe) == WEAPON * 2, "un coup reçu blesse sans l'interrompre (%s, %d)" % [_hurts, _foe_lost(foe)])


func _test_execution_player_dies() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 1.4, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 1)
	await _wait(0.3)
	# Sans trigger_death(), qui chargerait le village.
	_state.set(&"is_dead", true)
	_player.call(&"_on_player_died")
	await _wait(0.6)
	_check(_foe_lost(foe) == 0 and _anim(_player) == "Death_A", "mourir annule l'Exécution (%d, %s)" % [_foe_lost(foe), _anim(_player)])
	_check(_glows() == 0, "il ne reste rien de l'élan")
	_state.set(&"is_dead", false)


func _test_execution_pause_and_sp_change() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 1.4, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 1)
	await _wait(0.2)
	paused = true
	await create_timer(1.0).timeout
	paused = false
	_check(_foe_lost(foe) == 0, "la pause arrête l'élan")
	_sps.call(&"deactivate_sp")
	await _wait(0.5)
	_check(_foe_lost(foe) == WEAPON * 2, "changer de SP ne change pas une Exécution lancée (%d)" % _foe_lost(foe))


# ── Coup de bouclier ─────────────────────────────────────

func _test_bash() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 5.5, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 2)
	_check(absf(_cooldown(_player, 2) - 8.0) < 0.05, "Coup de bouclier : recharge de 8 s")
	await _wait(0.2)
	_check(_distance(foe) < 1.7 and _foe_lost(foe) == WEAPON, "il bondit au contact et frappe (%.2f m, %d)" % [_distance(foe), _foe_lost(foe)])
	_check(_anim(_player) == "Melee_Block_Attack", "geste du bouclier (%s)" % _anim(_player))
	_check(_rings(foe) == 1 and not _is_down(foe), "l'ennemi est fragilisé, pas à terre")
	_health(foe).call(&"take_damage", 100)
	_check(_foe_lost(foe) == WEAPON + 120, "+ 20 %% de dégâts reçus (%d)" % (_foe_lost(foe) - WEAPON))
	_player.call(&"stop")
	await _wait(4.7)
	_check(_health(foe).call(&"is_marked"), "encore fragilisé avant 5 s")
	await _wait(0.4)
	_check(not _health(foe).call(&"is_marked") and _rings(foe) == 0, "plus après 5 s")
	_check(_player.get(&"collision_mask") == 5, "les ennemis l'arrêtent de nouveau")


func _test_bash_range_and_wall() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 6.4, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 2)
	_check(_cooldown(_player, 2) == 0.0, "à plus de 6 m, le Coup de bouclier ne part pas")
	# De l'autre côté du vide, l'ennemi est proche mais sans chemin direct.
	foe.global_position = Vector3(0.0, 0.0, 0.0)
	_check(_player.call(&"has_clear_path", foe), "chemin direct : il peut bondir")
	foe.global_position = Vector3(60.0, 0.0, 0.0)
	_check(not _player.call(&"has_clear_path", foe), "hors du sol navigable : il ne bondit pas")


func _test_bash_crosses_enemies() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 5.5, true)
	var between: Node3D = await _add_foe(WARRIOR, Vector3(0.0, 0.0, -2.5))
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 2)
	await _wait(0.3)
	_check(_foe_lost(foe) == WEAPON and _foe_lost(between) == 0, "il passe entre les autres ennemis (%d, %d)" % [_foe_lost(foe), _foe_lost(between)])


func _test_bash_up_close() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 1.3, true)
	var start: Vector3 = _player.global_position
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 2)
	await _wait(0.1)
	_check(_foe_lost(foe) == WEAPON and _flat(_player.global_position - start) < 0.3, "déjà au contact : il frappe sur place (%d)" % _foe_lost(foe))


func _test_bash_target_disappears() -> void:
	var foe: Node3D = await _spawn_warrior_duel(WARRIOR, 5.5, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 2)
	await _wait(0.05)
	foe.free()
	await _wait(0.4)
	_check(_player.get(&"_state") == IDLE and _player.get(&"collision_mask") == 5, "cible disparue pendant le bond : retour au repos")


func _test_bash_player_dies() -> void:
	var foe: Node3D = await _spawn_warrior_duel(WARRIOR, 5.5, true)
	_player.call(&"set_target", foe, _health(foe))
	_cast(_player, 2)
	await _wait(0.05)
	_state.set(&"is_dead", true)
	_player.call(&"_on_player_died")
	await _wait(0.3)
	_check(_foe_lost(foe) == 0 and _player.get(&"collision_mask") == 5, "mourir annule le bond (%d)" % _foe_lost(foe))
	_state.set(&"is_dead", false)


# ── Percée ───────────────────────────────────────────────

func _test_pierce() -> void:
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 2.5)
	var foes: Array[Node3D] = [foe, await _pierce_add_foe(WARRIOR, Vector3(0.5, 0.0, -3.8)), await _pierce_add_foe(WARRIOR, Vector3(-0.6, 0.0, -5.0))]
	var beside: Node3D = await _pierce_add_foe(WARRIOR, Vector3(1.7, 0.0, -3.0))
	var places: Array = foes.map(func(other: Node3D) -> Vector3: return other.global_position)
	_cast(_player, 2)
	_check(absf(_cooldown(_player, 2) - 10.0) < 0.05, "Percée : recharge de 10 s (%.2f)" % _cooldown(_player, 2))
	await _wait(0.12)
	_check(foes.map(_foe_lost) == [WEAPON, 0, 0], "il touche chaque ennemi quand il passe à sa hauteur (%s)" % [foes.map(_foe_lost)])
	await _pierce_end()
	_check(foes.map(_foe_lost) == [WEAPON, WEAPON, WEAPON], "trois ennemis en ligne, touchés une fois chacun (%s)" % [foes.map(_foe_lost)])
	_check(foes.map(_rings) == [1, 1, 1] and _foe_lost(beside) == 0 and _rings(beside) == 0, "tous fragilisés, sauf celui à côté de la ligne (%s, %d)" % [foes.map(_rings), _foe_lost(beside)])
	_pierce_check_stop(6.4, "il s'arrête derrière le dernier")
	_check(_player.get(&"collision_mask") == 5, "les ennemis l'arrêtent de nouveau")
	var to_last: Vector3 = (foes[2].global_position - _player.global_position) * Vector3(1.0, 0.0, 1.0)
	_check((_player.call(&"get_facing_direction") as Vector3).dot(to_last.normalized()) > 0.99, "il se retourne vers le dernier")
	_check(foes.map(_push) == [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO] and not foes.any(_is_down)
		and foes.map(func(other: Node3D) -> Vector3: return other.global_position) == places, "ni recul, ni mise à terre")
	_health(foes[2]).call(&"take_damage", 100)
	_check(_foe_lost(foes[2]) == WEAPON + 120, "+ 20 %% de dégâts reçus (%d)" % (_foe_lost(foes[2]) - WEAPON))
	_forget_variants()


func _test_pierce_diagonal() -> void:
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 3.5)
	foe.global_position = Vector3(2.5, 0.0, -2.5)
	var last: Node3D = await _pierce_add_foe(WARRIOR, Vector3(4.0, 0.0, -4.0))
	_cast(_player, 2)
	await _wait(0.1)
	var trails: Array[Node] = _pierce_trails()
	_check(trails.size() == 1 and absf(((trails[0] as MeshInstance3D).mesh as BoxMesh).size.z - 7.06) < 0.1
		and (trails[0] as Node3D).global_basis.z.normalized().distance_to(Vector3(-1.0, 0.0, 1.0).normalized()) < 0.01,
		"une bande au sol montre toute la ligne (%d)" % trails.size())
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and _foe_lost(last) == WEAPON, "en diagonale : les deux sont touchés (%d, %d)" % [_foe_lost(foe), _foe_lost(last)])
	_pierce_check_stop(7.06, "en diagonale")
	_check(absf(_player.global_position.x + _player.global_position.z) < 0.05, "en diagonale : il suit sa ligne")
	await _wait(0.4)
	_check(_pierce_trails().is_empty(), "la bande au sol disparaît")
	_forget_variants()


func _test_pierce_width() -> void:
	await _pierce_spawn_duel(WARRIOR, 3.0)
	var inside: Node3D = await _pierce_add_foe(WARRIOR, Vector3(1.1, 0.0, -4.0))
	var outside: Node3D = await _pierce_add_foe(WARRIOR, Vector3(-1.3, 0.0, -4.0))
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(inside) == WEAPON and _foe_lost(outside) == 0, "il touche à 1,1 m de sa ligne, pas à 1,3 m (%d, %d)" % [_foe_lost(inside), _foe_lost(outside)])
	_pierce_check_stop(5.4, "l'ennemi au bord de la ligne compte pour l'arrivée")
	_forget_variants()


func _test_pierce_keeps_fighting() -> void:
	for scene_path: String in [WARRIOR, GUARDIAN, LORD]:
		var foe: Node3D = await _pierce_spawn_duel(scene_path, 4.0)
		_cast(_player, 2)
		await _pierce_end()
		_check(_foe_lost(foe) == WEAPON and not _is_down(foe), "%s seul : traversé, touché une fois (%d)" % [foe.name, _foe_lost(foe)])
		_pierce_check_stop(5.4, "%s seul" % foe.name)
		await _wait(1.0)
		_check(_foe_lost(foe) > WEAPON and _player.get(&"current_target") == foe, "%s : il continue de l'attaquer (%d)" % [foe.name, _foe_lost(foe)])
	_forget_variants()


## La cible est restée derrière les autres : il se bat contre celui qu'il a devant lui.
func _test_pierce_fights_nearest() -> void:
	for pick: int in 3:
		var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 2.5)
		var foes: Array[Node3D] = [foe, await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -3.8)), await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -5.2))]
		_player.get(&"selection").call(&"select", _health(foes[pick]))
		_cast(_player, 2)
		await _pierce_end()
		_check(foes.map(_foe_lost) == [WEAPON, WEAPON, WEAPON], "cible n°%d : les trois sont touchés (%s)" % [pick + 1, foes.map(_foe_lost)])
		_check(_player.call(&"get_selected_health") == _health(foes[2]), "cible n°%d : le dernier est sélectionné" % (pick + 1))
		await _wait(1.0)
		_check(_player.get(&"current_target") == foes[2] and _foe_lost(foes[2]) > WEAPON, "cible n°%d : il attaque le dernier (%s)" % [pick + 1, foes.map(_foe_lost)])

	# Un autre choix fait pendant le bond est respecté.
	var target: Node3D = await _pierce_spawn_duel(WARRIOR, 2.5)
	await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -5.2))
	var chosen: Node3D = await _pierce_add_foe(WARRIOR, Vector3(6.0, 0.0, -3.0))
	_cast(_player, 2)
	await _wait(0.05)
	_player.get(&"selection").call(&"select", _health(chosen))
	await _pierce_end()
	_check(_foe_lost(target) == WEAPON and _player.call(&"get_selected_health") == _health(chosen) and _player.get(&"current_target") == null,
		"un ennemi sélectionné pendant le bond le reste")
	_forget_variants()


func _test_pierce_up_close() -> void:
	var foe: Node3D = await _pierce_spawn_duel(LORD, 1.3)
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON, "déjà au contact : il traverse et frappe (%d)" % _foe_lost(foe))
	_pierce_check_stop(2.7, "déjà au contact")

	foe = await _pierce_spawn_duel(LORD, 1.3)
	await _add_wall(Vector3(0.0, 1.0, -2.3), Vector3(8.0, 4.0, 0.3))
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON, "déjà au contact, contre un mur : il frappe sur place (%d)" % _foe_lost(foe))
	_pierce_check_stop(0.0, "déjà au contact, contre un mur")
	_forget_variants()


func _test_pierce_length() -> void:
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 4.0)
	var last: Node3D = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -7.5))
	_cast(_player, 2)
	var frames: int = Engine.get_physics_frames()
	await _pierce_end()
	frames = Engine.get_physics_frames() - frames
	_check(_foe_lost(last) == WEAPON and frames <= 20, "dernier ennemi à 7,5 m : bond de 0,3 s (%d images)" % frames)
	_pierce_check_stop(8.9, "dernier ennemi à 7,5 m")

	foe = await _pierce_spawn_duel(WARRIOR, 4.0)
	last = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -8.5))
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and _foe_lost(last) == WEAPON, "dernier ennemi à 8,5 m : touché sans être dépassé (%d, %d)" % [_foe_lost(foe), _foe_lost(last)])
	_pierce_check_stop(7.55, "dernier ennemi à 8,5 m : pas de place derrière avant 9 m")

	foe = await _pierce_spawn_duel(WARRIOR, 4.0)
	last = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -9.6))
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and _foe_lost(last) == 0, "un ennemi à plus de 9 m n'est pas sur la ligne (%d)" % _foe_lost(last))
	_pierce_check_stop(5.4, "un ennemi à plus de 9 m")
	_forget_variants()


func _test_pierce_against_wall() -> void:
	for scene_path: String in [WARRIOR, GUARDIAN]:
		var foe: Node3D = await _pierce_spawn_duel(scene_path, 4.0)
		await _add_wall(Vector3(0.0, 1.0, -4.0 - _pierce_radius_of(foe) - 0.2), Vector3(8.0, 4.0, 0.3))
		_cast(_player, 2)
		await _pierce_end()
		_check(_foe_lost(foe) == WEAPON and _rings(foe) == 1 and _push(foe) == Vector3.ZERO, "%s contre un mur : touché sans recul (%d)" % [foe.name, _foe_lost(foe)])
		_pierce_check_stop(2.6, "%s contre un mur : il s'arrête devant" % foe.name)

	# Un mur tout juste trop près de l'arrivée ne le retient pas.
	var near: Node3D = await _pierce_spawn_duel(WARRIOR, 2.0)
	await _add_wall(Vector3(0.0, 1.0, -3.97), Vector3(8.0, 4.0, 0.3))
	_cast(_player, 2)
	var frames: int = Engine.get_physics_frames()
	await _pierce_end()
	frames = Engine.get_physics_frames() - frames
	_check(_foe_lost(near) == WEAPON and frames <= 12, "mur au ras de l'arrivée : le bond finit aussitôt (%d images)" % frames)
	_pierce_check_stop(3.32, "mur au ras de l'arrivée")

	# Un ennemi collé à la cible occupe la place devant elle.
	var target: Node3D = await _pierce_spawn_duel(WARRIOR, 3.2)
	var front: Node3D = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -2.0))
	await _add_wall(Vector3(0.0, 1.0, -3.85), Vector3(8.0, 4.0, 0.3))
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(front) == WEAPON and _foe_lost(target) == WEAPON, "deux ennemis serrés contre un mur : touchés tous les deux (%d, %d)" % [_foe_lost(front), _foe_lost(target)])
	_pierce_check_stop(1.05, "deux ennemis serrés contre un mur")
	_forget_variants()


func _test_pierce_wall_behind_last() -> void:
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 2.5)
	var last: Node3D = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -5.5))
	await _add_wall(Vector3(0.0, 1.0, -6.2), Vector3(8.0, 4.0, 0.3))
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and _foe_lost(last) == WEAPON, "mur derrière le dernier : les deux sont touchés (%d, %d)" % [_foe_lost(foe), _foe_lost(last)])
	_pierce_check_stop(4.55, "mur derrière le dernier : il s'arrête entre les deux")

	foe = await _pierce_spawn_duel(WARRIOR, 3.0)
	var hidden: Node3D = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -6.0))
	await _add_wall(Vector3(0.0, 1.0, -5.2), Vector3(8.0, 4.0, 0.3))
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and _foe_lost(hidden) == 0, "un ennemi derrière un mur est épargné (%d, %d)" % [_foe_lost(foe), _foe_lost(hidden)])
	_pierce_check_stop(4.4, "un ennemi derrière un mur ne change pas l'arrivée")
	_forget_variants()


## Contre un mur, au bord du sol navigable : il glisse le long au lieu de s'arrêter.
func _test_pierce_along_wall() -> void:
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 4.0)
	await _add_wall(Vector3(20.65, 1.0, 0.0), Vector3(0.3, 4.0, 20.0))
	_player.global_position.x = 20.0
	foe.global_position.x = 20.05
	await _wait(0.1)
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and absf(_player.global_position.z + 5.4) < 0.12, "le long d'un mur : il traverse l'ennemi (%.2f, %d)" % [_player.global_position.z, _foe_lost(foe)])
	_check(_player.global_position.x < 20.05, "le long d'un mur : il n'y entre pas (%.2f)" % _player.global_position.x)
	_forget_variants()


func _test_pierce_place_taken() -> void:
	# Hors de la ligne, mais son grand corps couvre l'arrivée.
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 3.0)
	var boss: Node3D = await _pierce_add_foe(GUARDIAN, Vector3(1.3, 0.0, -4.2))
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and _foe_lost(boss) == 0, "arrivée occupée : seul l'ennemi en ligne est touché (%d, %d)" % [_foe_lost(foe), _foe_lost(boss)])
	_pierce_check_stop(4.75, "arrivée occupée : il s'arrête à la première place libre derrière")

	# Un ennemi arrive à cette place pendant le bond.
	foe = await _pierce_spawn_duel(WARRIOR, 4.0)
	var walker: Node3D = await _pierce_add_foe(WARRIOR, Vector3(4.0, 0.0, -5.4))
	_cast(_player, 2)
	await _wait(0.05)
	walker.global_position = Vector3(0.2, 0.0, -5.4)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and _pierce_overlaps().is_empty(), "arrivée prise pendant le bond : il finit à côté (%.2f m, %s)" % [_pierce_length(), _pierce_overlaps()])
	_check(_player.get(&"collision_mask") == 5, "arrivée prise pendant le bond : les ennemis l'arrêtent de nouveau")
	_forget_variants()


## Le sol navigable s'arrête à z = -20.
func _test_pierce_ground_edge() -> void:
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 5.0)
	_player.global_position.z = -14.0
	foe.global_position.z = -19.2
	await _wait(0.1)
	_cast(_player, 2)
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and absf(_player.global_position.z + 17.8) < 0.1, "au bord du sol : il s'arrête devant (%.2f, %d)" % [_player.global_position.z, _foe_lost(foe)])

	foe = await _pierce_spawn_duel(WARRIOR, 5.0)
	_player.global_position.z = -14.0
	foe.global_position.z = -18.8
	await _wait(0.1)
	_cast(_player, 2)
	await _pierce_end()
	_check(_player.global_position.z >= -20.1 and _player.global_position.z < -19.7, "près du bord : il s'arrête derrière, plus tôt (%.2f)" % _player.global_position.z)
	_check(_pierce_overlaps().is_empty(), "près du bord : il ne finit pas dans l'ennemi")
	_forget_variants()


func _test_pierce_target_disappears() -> void:
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 3.0)
	var last: Node3D = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -5.0))
	_cast(_player, 2)
	await _wait(0.05)
	foe.free()
	await _pierce_end()
	_check(_foe_lost(last) == WEAPON, "cible disparue pendant le bond : il touche la suite de la ligne (%d)" % _foe_lost(last))
	_pierce_check_stop(6.4, "cible disparue pendant le bond")
	_check(_player.get(&"_state") == IDLE and _player.get(&"collision_mask") == 5, "cible disparue pendant le bond : retour au repos")

	# Déjà touchée, puis disparue.
	foe = await _pierce_spawn_duel(WARRIOR, 1.5)
	last = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -5.0))
	_cast(_player, 2)
	await _wait(0.1)
	_check(_foe_lost(foe) == WEAPON, "la cible est déjà touchée")
	foe.free()
	await _pierce_end()
	_check(_foe_lost(last) == WEAPON and _player.get(&"collision_mask") == 5, "cible touchée puis disparue : il finit son bond (%d)" % _foe_lost(last))

	# Tuée par le bond.
	foe = await _pierce_spawn_duel(WARRIOR, 3.0)
	last = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -5.0))
	_health(foe).set(&"current_health", 5)
	_cast(_player, 2)
	await _pierce_end()
	_check(_is_dead(foe) and _foe_lost(last) == WEAPON and _player.get(&"_state") == IDLE, "cible tuée par le bond : il finit sa ligne (%d)" % _foe_lost(last))
	_pierce_check_stop(6.4, "cible tuée par le bond")
	_forget_variants()


func _test_pierce_player_dies() -> void:
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 5.0)
	_cast(_player, 2)
	await _wait(0.05)
	_state.set(&"is_dead", true)
	_player.call(&"_on_player_died")
	var length: float = _pierce_length()
	await _wait(0.3)
	_check(_foe_lost(foe) == 0 and _player.get(&"collision_mask") == 5 and _pierce_length() - length < 0.1, "mourir arrête la Percée (%d, %.2f m)" % [_foe_lost(foe), _pierce_length() - length])
	_state.set(&"is_dead", false)
	_forget_variants()


func _test_pierce_needs_clear_target() -> void:
	var foe: Node3D = await _pierce_spawn_duel(WARRIOR, 6.4)
	_cast(_player, 2)
	_check(_cooldown(_player, 2) == 0.0 and _player.get(&"_state") == IDLE, "à plus de 6 m, la Percée ne part pas")
	foe.global_position.z = -5.0
	await _add_wall(Vector3(0.0, 1.0, -2.5), Vector3(4.0, 4.0, 0.3))
	_cast(_player, 2)
	_check(_cooldown(_player, 2) == 0.0 and _player.get(&"_state") == IDLE, "derrière un mur, la Percée ne part pas")
	_forget_variants()


## La version de départ reste un bond sur la seule cible.
func _test_pierce_not_in_base_version() -> void:
	var foe: Node3D = await _pierce_spawn_duel(LORD, 5.5)
	var between: Node3D = await _pierce_add_foe(WARRIOR, Vector3(0.0, 0.0, -2.5))
	_forget_variants()
	_cast(_player, 2)
	_check(absf(_cooldown(_player, 2) - 8.0) < 0.05, "version de départ : recharge de 8 s")
	await _pierce_end()
	_check(_foe_lost(foe) == WEAPON and _foe_lost(between) == 0, "version de départ : seule la cible est touchée (%d, %d)" % [_foe_lost(foe), _foe_lost(between)])
	_pierce_check_stop(4.1, "version de départ : il s'arrête devant")
	_check(_push(foe) != Vector3.ZERO, "version de départ : la cible recule")


## Un ennemi sélectionné mais trop loin : elle ne frappe pas celui sous le curseur à sa place.
func _test_execution_ignores_cursor() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 1.4, true)
	var other: Node3D = await _add_foe(WARRIOR, Vector3(0.0, 0.0, -5.0))
	_aim_at(foe)
	_player.get(&"selection").call(&"select", _health(other))
	_check(_skills(_player).call(&"find_target", 3.0) == _health(foe), "le curseur est bien sur l'ennemi proche")
	_cast(_player, 1)
	_check(_player.get(&"_state") != CASTING and _cooldown(_player, 1) == 0.0, "l'Exécution ne vise que l'ennemi sélectionné")
	_player.call(&"clear_selection")
	_cast(_player, 1)
	_check(_player.get(&"_state") == CASTING, "sans sélection, elle vise celui sous le curseur")


# ── Sentence ─────────────────────────────────────────────

## Tombé avant ou pendant l'élan : seul l'impact compte.
func _test_sentence_recharges() -> void:
	for fall_time: float in [0.0, 0.3]:
		var foe: Node3D = await _spawn_sentence_duel(WARRIOR, 40)
		_cast(_player, 1)
		_check(absf(_cooldown(_player, 1) - 10.0) < 0.05, "Sentence : recharge de 10 s (%.2f)" % _cooldown(_player, 1))
		await _wait(fall_time)
		foe.call(&"knock_down", DOWN_TIME)
		await _wait(0.55 - fall_time)
		_check(_cooldown(_player, 1) > 9.0, "Sentence : pas rechargée avant l'impact")
		await _wait_until(func() -> bool: return _is_dead(foe), 0.2)
		_check(_is_dead(foe) and _cooldown(_player, 1) == 0.0, "tombé à %.1f s, tué à terre : rechargée aussitôt (%.2f)" % [fall_time, _cooldown(_player, 1)])
		var texts: Array[Node] = _world.get_children().filter(func(node: Node) -> bool: return node is Label3D and node.text == RECHARGED)
		_check(texts.size() == 1, "le joueur voit qu'elle est rechargée (%s)" % [_label_texts()])
		_check(texts.size() == 1 and (texts[0] as Node3D).global_position.z > _player.global_position.z + 0.5, "le texte s'écarte du chiffre des dégâts")
		_forget_variants()


func _test_sentence_keeps_cooldown() -> void:
	# Temps à terre, PV, multiplicateur attendu, cas.
	for case: Array in [[0.0, 40, 2, "tué debout"], [0.05, 40, 2, "relevé avant l'impact, puis tué"], [DOWN_TIME, 1000, 4, "à terre, il survit"]]:
		var foe: Node3D = await _spawn_sentence_duel(WARRIOR, case[1])
		foe.set(&"attack_damage", 0)
		foe.set_physics_process(true)
		_cast(_player, 1)
		if case[0] > 0.0:
			foe.call(&"knock_down", case[0])
		var health: Node = _health(foe)
		await _wait_until(func() -> bool: return int(health.get(&"current_health")) < int(case[1]), 0.8)
		_check(int(health.get(&"current_health")) == maxi(0, int(case[1]) - WEAPON * int(case[2])), "%s : × %d (%d)" % [case[3], case[2], health.get(&"current_health")])
		_check(absf(_cooldown(_player, 1) - 9.4) < 0.1, "%s : recharge de 10 s gardée (%.2f)" % [case[3], _cooldown(_player, 1)])
		_check(not _label_texts().has(RECHARGED), "%s : rien n'est annoncé" % case[3])
		_forget_variants()


func _test_base_execution_never_recharges() -> void:
	var foe: Node3D = await _spawn_sentence_duel(WARRIOR, 40)
	_forget_variants()
	foe.call(&"knock_down", DOWN_TIME)
	_cast(_player, 1)
	await _wait_until(func() -> bool: return _is_dead(foe), 0.8)
	_check(_is_dead(foe) and absf(_cooldown(_player, 1) - 7.4) < 0.1, "Exécution de départ : tuer à terre garde sa recharge de 8 s (%.2f)" % _cooldown(_player, 1))
	_check(not _label_texts().has(RECHARGED), "Exécution de départ : rien n'est annoncé")


func _test_sentence_target_dies_meanwhile() -> void:
	var foe: Node3D = await _spawn_sentence_duel(WARRIOR, 40)
	foe.call(&"knock_down", DOWN_TIME)
	_cast(_player, 1)
	await _wait(0.3)
	_health(foe).call(&"take_damage", 99999)
	await _wait(0.7)
	_check(_player.get(&"_state") == IDLE and absf(_cooldown(_player, 1) - 9.0) < 0.1, "cible morte d'autre chose pendant l'élan : pas rechargée (%.2f)" % _cooldown(_player, 1))
	_check(not _label_texts().has(RECHARGED), "cible morte d'autre chose : rien n'est annoncé")
	_forget_variants()


## La touche pressée dès l'impact est retenue jusqu'à la fin du geste.
func _test_sentence_twice_in_a_row() -> void:
	var foe: Node3D = await _spawn_sentence_duel(WARRIOR, 40)
	var other: Node3D = await _add_foe(WARRIOR, Vector3(2.0, 0.0, -1.4))
	_health(other).set(&"current_health", 40)
	for grounded: Node3D in [foe, other]:
		grounded.call(&"knock_down", DOWN_TIME)
	_aim_at(other)
	await _press(KEY_1)
	await _wait_until(func() -> bool: return _is_dead(foe), 0.8)
	_check(_is_dead(foe) and not _is_dead(other), "deux ennemis à terre : le premier est exécuté")
	var frames: int = Engine.get_physics_frames()
	await _press(KEY_1)
	await _wait_until(func() -> bool: return _is_dead(other), 1.5)
	_check(_is_dead(other) and _cooldown(_player, 1) == 0.0, "le deuxième aussi, et elle est de nouveau prête (%.2f)" % _cooldown(_player, 1))
	print("[test_warrior_sp] Sentence : %.2f s entre deux exécutions" % ((Engine.get_physics_frames() - frames) / 60.0))
	_forget_variants()


func _test_variant_change_keeps_cooldown() -> void:
	await _spawn_sentence_duel(LORD, 2160)
	_cast(_player, 1)
	await _wait(1.0)
	for variant_id: String in ["", "sentence"]:
		_choose_execution(variant_id)
		_check(absf(_cooldown(_player, 1) - 9.0) < 0.1, "changer de variante ne vide pas la recharge (« %s », %.2f)" % [variant_id, _cooldown(_player, 1)])
	_forget_variants()


# ── Lancer de bouclier ───────────────────────────────────

func _test_throw_bounces() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 5.0, true)
	var foes: Array[Node3D] = [foe]
	for x: float in [3.0, 6.0, 9.0, 12.0]:
		foes.append(await _add_foe(LORD, Vector3(x, 0.0, -5.0)))
	_player.get(&"selection").call(&"select", _health(foe))
	_cast(_player, 3)
	_check(absf(_cooldown(_player, 3) - 8.0) < 0.05, "Lancer de bouclier : recharge de 8 s")
	_check(_shields().size() == 1 and not _has_shield(), "le bouclier quitte la main")
	await _wait_until(func() -> bool: return _shields().is_empty(), 4.0)
	_check(foes.map(_foe_lost) == [WEAPON, WEAPON, WEAPON, WEAPON, 0], "4 ennemis touchés une fois, pas le cinquième (%s)" % [foes.map(_foe_lost)])
	_check(_shields().is_empty() and _has_shield(), "le bouclier revient en main")
	_check(not foes.any(_is_down), "il ne fait tomber personne")


func _test_throw_pair() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 4.0, true)
	var other: Node3D = await _add_foe(LORD, Vector3(3.0, 0.0, -4.0))
	_player.get(&"selection").call(&"select", _health(foe))
	_cast(_player, 3)
	await _wait_until(func() -> bool: return _shields().is_empty(), 4.0)
	_check([_foe_lost(foe), _foe_lost(other)] == [WEAPON, WEAPON], "deux ennemis : jamais deux fois le même (%d, %d)" % [_foe_lost(foe), _foe_lost(other)])
	_check(_has_shield(), "il revient avant d'avoir épuisé ses rebonds")


func _test_throw_range() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 6.4, true)
	_player.get(&"selection").call(&"select", _health(foe))
	_cast(_player, 3)
	_check(_shields().is_empty() and _cooldown(_player, 3) == 0.0, "à plus de 6 m, il ne part pas")
	foe.global_position.z = -5.8
	var far: Node3D = await _add_foe(LORD, Vector3(6.6, 0.0, -5.8))
	_cast(_player, 3)
	await _wait_until(func() -> bool: return _shields().is_empty(), 4.0)
	_check(_foe_lost(foe) == WEAPON and _foe_lost(far) == 0, "pas de rebond à plus de 6 m (%d, %d)" % [_foe_lost(foe), _foe_lost(far)])


func _test_throw_walls() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 5.0, true)
	var hidden: Node3D = await _add_foe(LORD, Vector3(4.0, 0.0, -5.0))
	var wall: StaticBody3D = await _add_wall(Vector3(0.0, 1.0, -2.5), Vector3(4.0, 4.0, 0.3))
	_player.get(&"selection").call(&"select", _health(foe))
	_cast(_player, 3)
	_check(_shields().is_empty() and _cooldown(_player, 3) == 0.0, "derrière un mur, il ne part pas")
	wall.free()
	wall = await _add_wall(Vector3(2.0, 1.0, -5.0), Vector3(0.3, 4.0, 4.0))
	_cast(_player, 3)
	await _wait_until(func() -> bool: return _shields().is_empty(), 4.0)
	_check(_foe_lost(foe) == WEAPON and _foe_lost(hidden) == 0, "pas de rebond à travers un mur (%d, %d)" % [_foe_lost(foe), _foe_lost(hidden)])
	wall.free()


func _test_throw_leaves_player_free() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 5.5, true)
	_player.get(&"selection").call(&"select", _health(foe))
	_cast(_player, 3)
	_player.call(&"move_to", Vector3(3.0, 0.0, 2.0))
	await _wait(0.1)
	_check(_flat(_player.global_position) > 0.2 and _shields().size() == 1, "il court pendant le vol")
	_cast(_player, 0)
	_check(_player.get(&"_state") == GUARDING, "la Riposte part pendant le vol")
	await _wait_until(func() -> bool: return _shields().is_empty(), 4.0)
	await _wait(1.2)
	_check(_has_shield() and _foe_lost(foe) == WEAPON, "le bouclier retrouve un joueur qui a bougé")
	_check(_player.get(&"current_target") == null, "lancer ne fait pas courir vers l'ennemi")


func _test_throw_target_disappears() -> void:
	for has_other: bool in [true, false]:
		var foe: Node3D = await _spawn_warrior_duel(LORD, 5.5, true)
		var other: Node3D = await _add_foe(LORD, Vector3(3.0, 0.0, -5.0)) if has_other else null
		_player.get(&"selection").call(&"select", _health(foe))
		_cast(_player, 3)
		await _wait(0.05)
		foe.free()
		await _wait_until(func() -> bool: return _shields().is_empty(), 4.0)
		_check(_has_shield() and (other == null or _foe_lost(other) == WEAPON), "cible disparue en vol (autre ennemi : %s)" % has_other)


func _test_throw_player_dies() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 5.5, true)
	_player.get(&"selection").call(&"select", _health(foe))
	_cast(_player, 3)
	await _wait(0.05)
	_state.set(&"is_dead", true)
	_player.call(&"_on_player_died")
	await _wait(0.6)
	_check(_foe_lost(foe) == 0 and _shields().is_empty(), "mourir arrête le bouclier (%d)" % _foe_lost(foe))
	_state.set(&"is_dead", false)


func _test_throw_sp_change() -> void:
	for sp: String in [MAGE_SP, ""]:
		var foe: Node3D = await _spawn_warrior_duel(LORD, 5.5, true)
		_player.get(&"selection").call(&"select", _health(foe))
		_cast(_player, 3)
		await _wait(0.05)
		if sp.is_empty():
			_sps.call(&"deactivate_sp")
		else:
			_activate(sp)
		_check(not _has_shield(), "changer de SP en vol ne crée pas un deuxième bouclier")
		await _wait_until(func() -> bool: return _shields().is_empty(), 4.0)
		_check(_foe_lost(foe) == WEAPON, "changer de SP ne change pas un bouclier lancé (%d)" % _foe_lost(foe))
		_check(_has_shield() == sp.is_empty(), "au retour, seul un porteur de bouclier le reprend (%s)" % sp)


func _test_throw_keys() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 5.5, true)
	_player.get(&"selection").call(&"select", _health(foe))
	_state.set(&"current_potions", 3)
	_state.set(&"current_hp", 10)
	await _press(KEY_3)
	await _wait(0.05)
	_check(_shields().size() == 1 and _state.get(&"current_potions") == 3, "3 lance le bouclier, sans boire")
	await _press(KEY_4)
	_check(_state.get(&"current_potions") == 2, "4 boit une potion")


# ── Enchaînement ─────────────────────────────────────────

## Une touche pressée pendant le contre-coup, ou juste avant la fin d'une recharge, n'est pas perdue.
func _test_early_keys() -> void:
	for left: float in [0.5, 0.25]:
		var foe: Node3D = await _spawn_warrior_duel(LORD, 1.4, true)
		_player.call(&"set_target", foe, _health(foe))
		_skills(_player).get(&"_cooldowns")["execution"] = left
		await _press(KEY_1)
		await _wait(0.4)
		_check((_player.get(&"_state") == CASTING) == (left < 0.3), "touche 1 pressée %.2f s trop tôt" % left)


## Le moment que cette SP cherche : bloquer un boss, bondir, l'exécuter avant qu'il se relève.
func _test_full_combo() -> void:
	for scene_path: String in [GUARDIAN, LORD]:
		var boss: Node3D = await _spawn_warrior_duel(scene_path, 3.0)
		await _wait_attack(boss)
		await _wait(0.2)
		await _press(KEY_SPACE)
		await _wait_until(func() -> bool: return _is_down(boss), 2.0)
		var riposte: int = _foe_lost(boss)
		# Un joueur met environ un quart de seconde à enchaîner chaque touche.
		await _wait(0.25)
		await _press(KEY_2)
		await _wait(0.25)
		await _press(KEY_1)
		await _wait_until(func() -> bool: return _player.get(&"_state") == CASTING, 0.5)
		var before: int = _foe_lost(boss)
		await _wait_until(func() -> bool: return _foe_lost(boss) >= before + 100, 1.0)
		_check(_is_down(boss) and _foe_lost(boss) - before == roundi(WEAPON * 4 * 1.2),
			"%s : Riposte (%d), bond, Exécution avant qu'il se relève (%d)" % [boss.name, riposte, _foe_lost(boss) - before])
		_check(_hurts.is_empty(), "%s : aucun dégât reçu (%s)" % [boss.name, _hurts])
		print("[test_warrior_sp] %s : il restait %.2f s à terre" % [boss.name, _time_down_left(boss)])


## Le moment que les deux variantes cherchent ensemble : renverser un groupe, puis le finir un par un.
func _test_wave_then_sentences() -> void:
	var struck: Node3D = await _wave_spawn_duel(1.5)
	_choose_execution("sentence")
	var neighbour: Node3D = await _wave_add_foe(WARRIOR, Vector3(2.0, 0.0, -2.0))
	for foe: Node3D in [struck, neighbour]:
		_health(foe).set(&"current_health", 130 if foe == struck else 80)
		# Posé loin de son point de départ, il rentrerait et ne tomberait pas.
		foe.set(&"_spawn_position", foe.global_position)
		foe.set(&"attack_damage", 0)
		foe.set_physics_process(true)
	await _press(KEY_SPACE)
	_hit_player(15, struck)
	await _wait_until(func() -> bool: return _is_down(struck), 1.0)
	_check(_is_down(neighbour), "onde et Sentence : le voisin tombe aussi")
	# Un joueur met environ un quart de seconde à enchaîner chaque geste.
	await _wait(0.25)
	await _press(KEY_1)
	await _wait_until(func() -> bool: return _is_dead(struck), 1.5)
	_check(_is_dead(struck) and _cooldown(_player, 1) == 0.0, "onde et Sentence : l'ennemi riposté est exécuté")
	_aim_at(neighbour)
	await _wait(0.3)
	await _press(KEY_1)
	await _wait(0.5)
	print("[test_warrior_sp] onde et Sentence : il restait %.2f s à terre au voisin" % (_time_down_left(neighbour) - 0.1))
	await _wait_until(func() -> bool: return _is_dead(neighbour), 0.5)
	_check(_is_dead(neighbour) and _cooldown(_player, 1) == 0.0, "onde et Sentence : le voisin est exécuté avant de se relever")
	_forget_variants()


# ── Outils ───────────────────────────────────────────────

func _spawn_warrior_duel(scene_path: String, distance: float, is_still: bool = false) -> Node3D:
	var foe: Node3D = await _spawn_duel(scene_path, distance, is_still)
	_activate(WARRIOR_SP)
	return foe


## Ennemi immobile à portée et déjà visé, avec Sentence à la place de l'Exécution.
func _spawn_sentence_duel(scene_path: String, health: int) -> Node3D:
	var foe: Node3D = await _spawn_warrior_duel(scene_path, 1.4, true)
	_health(foe).set(&"max_health", maxi(health, int(_health(foe).get(&"max_health"))))
	_health(foe).set(&"current_health", health)
	_choose_execution("sentence")
	_player.call(&"set_target", foe, _health(foe))
	return foe


func _choose_execution(variant_id: String) -> void:
	_choose_variant(1, variant_id)


## Choisit une version de la compétence de la touche [param slot]. Vide : celle de départ.
func _choose_variant(slot: int, variant_id: String) -> void:
	var sp: Resource = _sps.call(&"get_sp", WARRIOR_SP)
	_sps.call(&"choose_variant", sp, sp.get(&"skills")[slot - 1], variant_id)


func _forget_variants() -> void:
	var none: Dictionary[String, String] = {}
	_sps.call(&"restore_variant_choices", none)


## Vrai aussi une fois son corps disparu.
func _is_dead(foe: Variant) -> bool:
	return not is_instance_valid(foe) or _health(foe).get(&"current_health") == 0


## Ajoute un ennemi immobile à [param at].
func _add_foe(scene_path: String, at: Vector3) -> Node3D:
	var foe: Node3D = (load(scene_path) as PackedScene).instantiate()
	foe.position = Vector3(18.0, 0.0, 18.0)
	_world.add_child(foe)
	foe.set_physics_process(false)
	foe.global_position = at
	for i: int in 2:
		await physics_frame
	return foe


func _add_wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	wall.add_child(shape)
	wall.position = at
	_world.add_child(wall)
	for i: int in 2:
		await physics_frame
	return wall


func _shields() -> Array[Node]:
	return _world.find_children("*", "ThrownShield", true, false)


## Mot qui nomme la suite attendue sur cette touche, ou une chaîne vide.
func _second_press_label(slot: int) -> String:
	var second_press: RefCounted = _skills(_player).call(&"get_second_press", slot)
	return second_press.get(&"label") if second_press != null else ""


func _aim_at(foe: Node3D) -> void:
	_aim_point(foe.global_position)


func _aim_point(point: Vector3) -> void:
	var event := InputEventMouseMotion.new()
	var camera: Camera3D = _player.get(&"camera")
	event.position = root.get_final_transform() * camera.unproject_position(point)
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _glows() -> int:
	return _player.find_children("*", "BladeGlow", true, false).size()


func _time_down_left(foe: Node) -> float:
	return float(foe.get(&"_down_time_left")) + (0.0 if foe.get(&"_is_rising") else RISE_TIME)


func _is_down(foe: Node) -> bool:
	return foe.call(&"is_down")


func _down_time(scene_path: String) -> float:
	return DOWN_TIME * (0.6 if BOSSES.has(scene_path) else 1.0)


## Hauteur de l'os le plus haut : couché ou debout.
func _height(foe: Node3D) -> float:
	var highest: float = -INF
	for skeleton: Skeleton3D in foe.get_node("VisualRoot").find_children("*", "Skeleton3D", true, false):
		for bone: int in skeleton.get_bone_count():
			highest = maxf(highest, (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin.y)
	return highest - foe.global_position.y


## Duel contre un ennemi immobile, solide et déjà sélectionné, avec Percée à la place du Coup de bouclier.
func _pierce_spawn_duel(scene_path: String, distance: float) -> Node3D:
	var foe: Node3D = await _spawn_warrior_duel(scene_path, distance, true)
	_pierce_toughen(foe)
	_choose_variant(2, "percee")
	_player.get(&"selection").call(&"select", _health(foe))
	return foe


func _pierce_add_foe(scene_path: String, at: Vector3) -> Node3D:
	var foe: Node3D = await _add_foe(scene_path, at)
	_pierce_toughen(foe)
	return foe


func _pierce_toughen(foe: Node3D) -> void:
	_health(foe).set(&"max_health", 1000)
	_health(foe).set(&"current_health", 1000)


## Attend la fin du bond.
func _pierce_end() -> void:
	await _wait_until(func() -> bool: return _player.get(&"_state") != DASHING, 1.0)


## Chemin parcouru depuis le centre du monde, où le joueur commence.
func _pierce_length() -> float:
	return _flat(_player.global_position)


func _pierce_check_stop(expected: float, label: String) -> void:
	_check(absf(_pierce_length() - expected) < 0.12 and _pierce_overlaps().is_empty(),
		"%s : arrivée à %.2f m au lieu de %.2f, dans %s" % [label, _pierce_length(), expected, _pierce_overlaps()])


## Noms des ennemis dont le corps recouvre celui du joueur.
func _pierce_overlaps() -> Array:
	return get_nodes_in_group(&"enemy").filter(func(foe: Node3D) -> bool:
		return not _is_dead(foe) and _distance(foe) < 0.5 + _pierce_radius_of(foe) - 0.06).map(func(foe: Node3D) -> String: return foe.name)


func _pierce_trails() -> Array[Node]:
	return _world.get_children().filter(func(node: Node) -> bool:
		return node is MeshInstance3D and (node as MeshInstance3D).mesh is BoxMesh and not node.is_queued_for_deletion())


func _pierce_radius_of(foe: Node3D) -> float:
	return ((foe.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D).radius
