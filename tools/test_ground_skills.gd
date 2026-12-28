## Vérifie les compétences du Guerrier qui se servent d'un ennemi à terre : Acharnement, Palet et Enclume.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_ground_skills.gd
extends "res://tools/test_warrior_sp.gd"

const SKELETON: String = "res://entities/enemies/enemy_skeleton.tscn"


func _run_tests() -> void:
	_suite = "test_ground_skills"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")
	await _test_group_targets()
	await _test_after_riposte()
	await _test_frenzy_mashed()
	await _test_frenzy(SKELETON, true)
	await _test_frenzy(SKELETON, false)
	await _test_frenzy(LORD, true)
	await _test_frenzy_standing()
	await _test_frenzy_kill_and_guard()
	await _test_slide()
	await _test_slide_wall()
	await _test_slide_chain()
	await _test_slide_standing_and_boss()
	await _test_anvil(true)
	await _test_anvil(false)
	await _test_anvil_target_gone()
	await _test_anvil_sp_change()
	await _test_frenzy_player_dies()
	_save.call(&"reset_save")


func _duel(scene_path: String, distance: float, slot: int, variant: String) -> Node3D:
	var foe: Node3D = await _spawn_warrior_duel(scene_path, distance, true)
	_pierce_toughen(foe)
	_choose_variant(slot, variant)
	_player.get(&"selection").call(&"select", _health(foe))
	return foe


func _down(foe: Node3D) -> void:
	foe.set_physics_process(true)
	foe.call(&"knock_down", DOWN_TIME)
	await _wait(0.1)


func _test_frenzy(scene_path: String, leaves: bool) -> void:
	var foe: Node3D = await _duel(scene_path, 2.0, 1, "acharnement")
	await _down(foe)
	_player.call(&"_press_skill", 1)
	await _wait(0.8)
	var early: int = _foe_lost(foe)
	_check(early >= 9 and _distance(foe) < 0.3, "%s : dessus et frappe (%d, %.2f m)" % [foe.name, early, _distance(foe)])
	_check(_skills(_player).call(&"get_second_press_label", 1) == "Sauter !", "%s : la case propose de sauter" % foe.name)
	if leaves:
		var before: int = _foe_lost(foe)
		_player.call(&"_press_skill", 1)
		await _wait(0.1)
		_check(_foe_lost(foe) - before >= 20, "%s : coup final (%d)" % [foe.name, _foe_lost(foe) - before])
		await _wait(0.4)
		_check(_hurts.is_empty() and _player.get(&"_state") != CASTING, "%s : descend sans être blessé (%s)" % [foe.name, _hurts])
	else:
		await _wait(2.2)
		_check(_hurts.size() >= 1, "%s : rejeté et blessé (%s, %d)" % [foe.name, _hurts, _foe_lost(foe)])
	_check(is_zero_approx((_player.get(&"visual_root") as Node3D).position.y), "%s : modèle revenu au sol" % foe.name)
	_check((int(_player.get(&"collision_mask")) & 4) == 4, "%s : les ennemis lui barrent de nouveau la route" % foe.name)


func _test_frenzy_standing() -> void:
	var foe: Node3D = await _duel(SKELETON, 2.0, 1, "acharnement")
	_player.call(&"_press_skill", 1)
	await _wait(0.5)
	_check(_foe_lost(foe) == 0 and _skills(_player).call(&"get_cooldown_left", 1) == 0.0, "debout : ne part pas, ne se recharge pas")
	_check(_label_texts().size() <= 1, "debout : un seul message (%s)" % [_label_texts()])


func _test_frenzy_kill_and_guard() -> void:
	var foe: Node3D = await _duel(SKELETON, 2.0, 1, "acharnement")
	_health(foe).set(&"current_health", 15)
	await _down(foe)
	_player.call(&"_press_skill", 1)
	await _wait(1.6)
	_check(_is_dead(foe) and _hurts.is_empty() and _player.get(&"_state") != CASTING, "tuer l'ennemi fait descendre")
	foe = await _duel(SKELETON, 2.0, 1, "acharnement")
	await _down(foe)
	_player.call(&"_press_skill", 1)
	await _wait(0.6)
	_player.call(&"_press_skill", 0)
	await _wait(0.1)
	_check(_player.get(&"_state") == 5 and is_zero_approx((_player.get(&"visual_root") as Node3D).position.y), "Espace le fait passer en garde")


func _test_frenzy_player_dies() -> void:
	var foe: Node3D = await _duel(SKELETON, 2.0, 1, "acharnement")
	await _down(foe)
	_player_health().set(&"current_health", 1)
	_player.call(&"_press_skill", 1)
	await _wait(3.2)
	_check(_state.get(&"is_dead"), "rejeté avec 1 PV : mort")
	_check((_skills(_player).get(&"_second_presses") as Dictionary).is_empty(), "mort : rien en attente")


func _test_slide() -> void:
	var foe: Node3D = await _duel(SKELETON, 2.0, 2, "palet")
	var other: Node3D = await _pierce_add_foe(SKELETON, Vector3(0.3, 0.0, -5.5))
	await _down(foe)
	var from: Vector3 = foe.global_position
	_aim_at(other)
	_player.call(&"_press_skill", 2)
	await _wait(1.6)
	var slid: float = Vector2(foe.global_position.x - from.x, foe.global_position.z - from.z).length()
	_check(slid > 3.0, "palet : glisse (%.1f m)" % slid)
	_check(_foe_lost(other) >= 30 and not _is_down(other), "palet : percute sans faire tomber (%d)" % _foe_lost(other))
	_check(_foe_lost(foe) >= 23, "palet : blessé à l'arrêt (%d)" % _foe_lost(foe))


func _test_slide_wall() -> void:
	var foe: Node3D = await _duel(SKELETON, 2.0, 2, "palet")
	await _add_wall(Vector3(0.0, 1.0, -5.0), Vector3(8.0, 3.0, 0.5))
	await _down(foe)
	_aim_at(foe)
	_player.call(&"_press_skill", 2)
	await _wait(1.5)
	_check(foe.global_position.z > -4.8 and _foe_lost(foe) >= 34, "palet : s'écrase contre le mur (%.2f, %d)" % [foe.global_position.z, _foe_lost(foe)])


func _test_slide_chain() -> void:
	var foe: Node3D = await _duel(SKELETON, 2.0, 2, "palet")
	var other: Node3D = await _pierce_add_foe(SKELETON, Vector3(0.0, 0.0, -4.5))
	await _down(other)
	await _down(foe)
	_aim_at(foe)
	_player.call(&"_press_skill", 2)
	await _wait(1.6)
	_check(other.global_position.z < -6.0 and _foe_lost(other) >= 23, "palet : un ennemi à terre part à son tour")


func _test_slide_standing_and_boss() -> void:
	var foe: Node3D = await _duel(SKELETON, 3.0, 2, "palet")
	_player.call(&"_press_skill", 2)
	await _wait(0.5)
	_check(_foe_lost(foe) >= 23 and _health(foe).call(&"is_marked"), "palet debout : Coup de bouclier habituel")
	foe = await _duel(LORD, 3.0, 2, "palet")
	await _down(foe)
	var from: Vector3 = foe.global_position
	_player.call(&"_press_skill", 2)
	await _wait(0.6)
	_check(_foe_lost(foe) >= 23 and foe.global_position.distance_to(from) < 1.0, "palet : un boss ne glisse pas")


func _test_anvil(is_grounded: bool) -> void:
	var foe: Node3D = await _duel(SKELETON, 5.0, 3, "enclume")
	_player.call(&"_press_skill", 3)
	await _wait(1.5)
	_check(_foe_lost(foe) == 0 and not _player.get(&"held_shield").call(&"is_shown"), "enclume : le bouclier est en l'air")
	if is_grounded:
		await _down(foe)
	else:
		foe.set_physics_process(false)
	await _wait(1.6)
	var expected: int = 115 if is_grounded else 23
	_check(absi(_foe_lost(foe) - expected) <= 25 * int(is_grounded), "enclume : à terre=%s, %d dégâts" % [is_grounded, _foe_lost(foe)])
	await _wait(1.0)
	_check(_player.get(&"held_shield").call(&"is_shown"), "enclume : bouclier revenu en main")


func _test_anvil_target_gone() -> void:
	var foe: Node3D = await _duel(SKELETON, 5.0, 3, "enclume")
	_player.call(&"_press_skill", 3)
	await _wait(1.0)
	foe.queue_free()
	await _wait(3.2)
	_check(_player.get(&"held_shield").call(&"is_shown"), "enclume : cible disparue, bouclier revenu")


## En groupe, celui qui tombe n'est pas toujours celui qui est sélectionné.
func _test_group_targets() -> void:
	for slot: int in [1, 2, 3]:
		var selected: Node3D = await _duel(SKELETON, 2.0, slot, ["", "acharnement", "palet", "enclume"][slot])
		var fallen: Node3D = await _pierce_add_foe(SKELETON, Vector3(1.8, 0.0, 0.0))
		if slot == 3:
			_player.call(&"_press_skill", 3)
			await _wait(1.5)
			await _down(fallen)
			await _wait(1.7)
		else:
			await _down(fallen)
			_player.call(&"_press_skill", slot)
			await _wait(1.4)
		_check(_foe_lost(fallen) >= 23, "groupe, touche %d : vise l'ennemi à terre (%d, l'autre %d)" % [slot, _foe_lost(fallen), _foe_lost(selected)])


## Le joueur martèle la touche : il ne doit pas redescendre aussitôt.
func _test_frenzy_mashed() -> void:
	var foe: Node3D = await _duel(SKELETON, 2.0, 1, "acharnement")
	await _down(foe)
	for i: int in 4:
		_player.call(&"_press_skill", 1)
		await _wait(0.1)
	await _wait(0.2)
	_check(_foe_lost(foe) >= 9 and _player.get(&"_state") == CASTING, "martelé : reste dessus et frappe (%d)" % _foe_lost(foe))


## Du blocage à la suite, avec un autre ennemi sélectionné : le vrai enchaînement du joueur.
func _test_after_riposte() -> void:
	for slot: int in [1, 2, 3]:
		var selected: Node3D = await _duel(SKELETON, 2.0, slot, ["", "acharnement", "palet", "enclume"][slot])
		var attacker: Node3D = await _pierce_add_foe(SKELETON, Vector3(1.8, 0.0, 0.0))
		# Sinon, trop loin de son point de départ, il y retourne et ne peut pas tomber.
		attacker.set(&"_spawn_position", attacker.global_position)
		attacker.set_physics_process(true)
		if slot == 3:
			_player.call(&"_press_skill", 3)
			await _wait(1.2)
		_player.call(&"_press_skill", 0)
		await _wait(0.1)
		_hit_player(20, attacker)
		await _wait(0.5)
		_check(_is_down(attacker), "touche %d : la Riposte fait tomber l'attaquant" % slot)
		var before: int = _foe_lost(attacker)
		if slot != 3:
			_player.call(&"_press_skill", slot)
		await _wait(1.5)
		_check(_foe_lost(attacker) - before >= WEAPON, "touche %d : l'attaquant à terre est touché (%d, l'autre %d)"
			% [slot, _foe_lost(attacker) - before, _foe_lost(selected)])


## Changer de SP pendant qu'il est en l'air ne perd pas le bouclier.
func _test_anvil_sp_change() -> void:
	var foe: Node3D = await _duel(SKELETON, 5.0, 3, "enclume")
	_player.call(&"_press_skill", 3)
	await _wait(1.0)
	_sps.call(&"deactivate_sp")
	await _wait(3.0)
	_check(_player.get(&"held_shield").call(&"is_shown") and _foe_lost(foe) == WEAPON, "enclume : retombe et revient sans la SP (%d)" % _foe_lost(foe))
