## Vérifie les compétences du Guerrier qui se servent d'un ennemi à terre : Acharnement, Palet, Otage, Harpon
## et Enclume.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_ground_skills.gd
extends "res://tools/test_warrior_sp.gd"

const SKELETON: String = "res://entities/enemies/enemy_skeleton.tscn"
const HOSTAGE_TIME: float = 4.0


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
	await _test_hostage_grab()
	await _test_hostage_takes_blows()
	await _test_hostage_max_force()
	await _test_hostage_real_fight()
	await _test_hostage_shove()
	await _test_hostage_frees_himself()
	await _test_hostage_dies()
	await _test_hostage_interrupted()
	await _test_hostage_stays_on_ground()
	await _test_hostage_standing_and_boss()
	await _test_harpoon_hooks()
	await _test_harpoon_pulls()
	await _test_harpoon_through_others()
	await _test_harpoon_clears_the_way()
	await _test_harpoon_into_wall()
	await _test_harpoon_brings_mage_back()
	await _test_harpoon_then_sentence()
	await _test_harpoon_after_slide()
	await _test_harpoon_lets_go()
	await _test_harpoon_target_dies()
	await _test_harpoon_other_skills()
	await _test_harpoon_standing_and_boss()
	await _test_harpoon_sp_change()
	await _test_second_press_slot()
	await _test_two_second_presses()
	await _test_anvil(true)
	await _test_anvil(false)
	await _test_anvil_target_gone()
	await _test_anvil_sp_change()
	await _test_harpoon_player_dies()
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
	_check(_second_press_label(1) == "Sauter !", "%s : la case propose de sauter" % foe.name)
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
	for choice: Array in [[1, "acharnement"], [2, "palet"], [2, "otage"], [3, "enclume"]]:
		var slot: int = choice[0]
		var selected: Node3D = await _duel(SKELETON, 2.0, slot, choice[1])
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
		if choice[1] == "otage":
			await _wait(0.6)
			_check(_is_held(attacker), "otage : l'attaquant à terre est pris, pas celui qui est sélectionné")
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


# ── Otage ────────────────────────────────────────────────

## Ennemi pris en otage à deux mètres devant le joueur, qui regarde vers -Z.
func _take_hostage(scene_path: String = SKELETON) -> Node3D:
	var foe: Node3D = await _duel(scene_path, 2.0, 2, "otage")
	await _down(foe)
	_aim_ahead(Vector3.FORWARD)
	_player.call(&"_press_skill", 2)
	await _wait(0.2)
	return foe


# ── Harpon ───────────────────────────────────────────────

## Accroche un ennemi à terre à [param distance] mètres devant le joueur.
func _hook(distance: float, scene_path: String = SKELETON) -> Node3D:
	var foe: Node3D = await _duel(scene_path, distance, 3, "harpon")
	await _down(foe)
	_player.call(&"_press_skill", 3)
	await _wait_until(_is_hooked, 1.0)
	return foe


func _is_hooked() -> bool:
	return _second_press_label(3) == "Tirer !"


func _pull_foe() -> void:
	_player.call(&"_press_skill", 3)
	await _wait_until(func() -> bool: return _shields().is_empty(), 2.0)


func _check_harpoon_over(context: String) -> void:
	_check(_shields().is_empty() and _has_shield() and not _is_hooked(), "%s : bouclier revenu en main, rien en attente" % context)


## Il choisit l'ennemi à terre, le garde au sol, et laisse le joueur libre.
func _test_harpoon_hooks() -> void:
	var standing: Node3D = await _duel(SKELETON, 3.0, 3, "harpon")
	var foe: Node3D = await _pierce_add_foe(SKELETON, Vector3(5.0, 0.0, -6.0))
	await _down(foe)
	_player.call(&"_press_skill", 3)
	_check(absf(_cooldown(_player, 3) - 10.0) < 0.05, "harpon : recharge de 10 s (%.2f)" % _cooldown(_player, 3))
	await _wait_until(_is_hooked, 1.0)
	_check(_is_hooked() and _foe_lost(foe) == WEAPON and _foe_lost(standing) == 0, "harpon : accroche l'ennemi à terre, pas celui qui est visé (%d, %d)" % [_foe_lost(foe), _foe_lost(standing)])
	_check(_time_down_left(foe) > 2.9, "harpon : cloué au sol 3 s (%.2f)" % _time_down_left(foe))
	_check(not _has_shield() and not _player.call(&"is_busy"), "harpon : main vide, joueur libre")
	var from: Vector3 = _player.global_position
	_click_ground(Vector3(-4.0, 0.0, 2.0))
	await _wait(0.6)
	_check(_player.global_position.distance_to(from) > 1.5 and _is_hooked(), "harpon : le joueur marche pendant ce temps (%.1f m)" % _player.global_position.distance_to(from))
	foe.global_position += Vector3(1.0, 0.0, 0.0)
	await _wait(0.1)
	var gap: Vector3 = (_shields()[0] as Node3D).global_position - foe.global_position
	_check(Vector2(gap.x, gap.z).length() < 0.1, "harpon : le bouclier reste sur l'ennemi")
	_player.call(&"stop")


func _test_harpoon_pulls() -> void:
	for distance: float in [2.0, 6.0, 9.5]:
		var foe: Node3D = await _hook(distance)
		_check(_is_hooked(), "harpon à %.1f m : accroché" % distance)
		await _pull_foe()
		_check(_distance(foe) > 1.1 and _distance(foe) < 1.55, "harpon à %.1f m : tiré aux pieds du joueur (%.2f m)" % [distance, _distance(foe)])
		_check(_foe_lost(foe) == WEAPON * 2, "harpon à %.1f m : blessé à l'arrivée (%d)" % [distance, _foe_lost(foe)])
		_check(_is_down(foe) and _time_down_left(foe) > 1.0, "harpon à %.1f m : encore à terre (%.2f s)" % [distance, _time_down_left(foe)])
		_check_harpoon_over("harpon à %.1f m" % distance)


func _test_harpoon_through_others() -> void:
	var foe: Node3D = await _duel(SKELETON, 9.0, 3, "harpon")
	var near: Node3D = await _pierce_add_foe(SKELETON, Vector3(0.4, 0.0, -4.0))
	var far: Node3D = await _pierce_add_foe(SKELETON, Vector3(-0.4, 0.0, -6.5))
	var aside: Node3D = await _pierce_add_foe(SKELETON, Vector3(5.0, 0.0, -5.0))
	for other: Node3D in [near, far, aside]:
		other.set_physics_process(false)
	await _down(foe)
	_player.call(&"_press_skill", 3)
	await _wait_until(_is_hooked, 1.0)
	_check(_foe_lost(near) == 0 and _foe_lost(far) == 0, "harpon : l'aller ne blesse que sa cible")
	await _pull_foe()
	_check([_foe_lost(near), _foe_lost(far), _foe_lost(aside)] == [WEAPON, WEAPON, 0], "harpon : l'ennemi tiré percute ceux du chemin (%s)" % [[_foe_lost(near), _foe_lost(far), _foe_lost(aside)]])
	_check(not _is_down(near) and not _is_down(far), "harpon : les percutés restent debout")
	_check(_foe_lost(foe) == WEAPON + roundi(WEAPON * 2.0) and _distance(foe) < 1.7, "harpon : chaque choc le blesse plus, sans l'arrêter (%d, %.2f m)" % [_foe_lost(foe), _distance(foe)])


## Les ennemis au contact du joueur s'écartent : ils ne sont pas projetés sur lui.
func _test_harpoon_clears_the_way() -> void:
	var foe: Node3D = await _duel(SKELETON, 8.0, 3, "harpon")
	var crowd: Array[Node3D] = []
	for at: Vector3 in [Vector3(-0.7, 0.0, -0.9), Vector3(0.7, 0.0, -0.9), Vector3(0.1, 0.0, -2.2)]:
		var other: Node3D = await _pierce_add_foe(SKELETON, at)
		other.set(&"_spawn_position", other.global_position)
		other.set(&"_attack_cooldown_left", 60.0)
		crowd.append(other)
	await _down(foe)
	_player.call(&"_press_skill", 3)
	await _wait_until(_is_hooked, 1.0)
	for other: Node3D in crowd:
		other.set_physics_process(true)
	await _wait(0.3)
	var from: Vector3 = _player.global_position
	await _pull_foe()
	await _wait(0.4)
	_check(_player.global_position.distance_to(from) < 0.3, "harpon : la mêlée ne bouscule pas le joueur (%.2f m)" % _player.global_position.distance_to(from))
	_check(crowd.all(func(other: Node3D) -> bool: return _foe_lost(other) >= WEAPON), "harpon : ceux du chemin sont bien percutés")


func _test_harpoon_into_wall() -> void:
	var foe: Node3D = await _hook(7.0)
	await _add_wall(Vector3(0.0, 1.0, -4.0), Vector3(8.0, 3.0, 0.5))
	await _pull_foe()
	_check(foe.global_position.z < -4.2 and _foe_lost(foe) == WEAPON + roundi(WEAPON * 1.5), "harpon : arrêté par un mur, qui le blesse (%.2f, %d)" % [foe.global_position.z, _foe_lost(foe)])
	_check_harpoon_over("harpon contre un mur")


## Le tir renvoyé fait tomber le mage loin du joueur : Harpon va le chercher.
func _test_harpoon_brings_mage_back() -> void:
	var foe: Node3D = await _duel(MAGE, 8.5, 3, "harpon")
	foe.set_physics_process(true)
	await _wait_until(func() -> bool: return not get_nodes_in_group(&"enemy_projectile").is_empty() or _is_shot_coming(), 6.0)
	_player.call(&"_press_skill", 0)
	await _wait_until(func() -> bool: return _is_down(foe), 3.0)
	_check(_is_down(foe) and _distance(foe) > 6.0, "mage : à terre, loin du joueur (%.1f m)" % _distance(foe))
	await _wait(0.4)
	_player.call(&"_press_skill", 3)
	await _wait_until(_is_hooked, 1.0)
	await _pull_foe()
	_check(_is_down(foe) and _distance(foe) < 1.7, "mage : ramené aux pieds du joueur (%.2f m)" % _distance(foe))


func _is_shot_coming() -> bool:
	return not root.find_children("*", "EnemyProjectile", true, false).is_empty()


func _test_harpoon_then_sentence() -> void:
	var foe: Node3D = await _hook(8.0)
	await _pull_foe()
	var before: int = _foe_lost(foe)
	await _wait(0.4)
	_player.call(&"_press_skill", 1)
	await _wait(1.0)
	_check(_foe_lost(foe) - before >= WEAPON * 4, "harpon puis Sentence : × 4, l'ennemi est encore à terre (%d)" % (_foe_lost(foe) - before))


## Tiré pendant qu'il glisse après un Palet : il fait demi-tour.
func _test_harpoon_after_slide() -> void:
	var foe: Node3D = await _hook(2.0)
	_choose_variant(2, "palet")
	_aim_at(foe)
	_player.call(&"_press_skill", 2)
	await _wait_until(func() -> bool: return _distance(foe) > 4.0, 1.5)
	_check(_distance(foe) > 4.0 and _is_hooked(), "harpon et palet : il glisse, toujours accroché (%.1f m)" % _distance(foe))
	await _pull_foe()
	_check(_distance(foe) < 1.8 and _is_down(foe), "harpon et palet : il revient (%.2f m)" % _distance(foe))


func _test_harpoon_lets_go() -> void:
	var foe: Node3D = await _hook(6.0)
	await _wait(2.6)
	_check(_is_hooked() and _is_down(foe), "harpon : tient jusqu'au bout")
	await _wait_until(func() -> bool: return _shields().is_empty(), 1.5)
	_check(_foe_lost(foe) == WEAPON and _distance(foe) > 5.0, "harpon : trop attendre ne ramène que le bouclier (%d, %.1f m)" % [_foe_lost(foe), _distance(foe)])
	_check_harpoon_over("harpon trop attendu")
	await _wait(0.5)
	_check(not _is_down(foe), "harpon : l'ennemi se relève")


func _test_harpoon_target_dies() -> void:
	var foe: Node3D = await _hook(6.0)
	_health(foe).call(&"take_damage", 5000, _player)
	await _wait(0.6)
	_check_harpoon_over("harpon, ennemi tué")
	foe = await _hook(6.0)
	foe.free()
	await _wait(0.6)
	_check_harpoon_over("harpon, ennemi disparu")
	foe = await _hook(8.0)
	_health(foe).set(&"current_health", 5)
	await _pull_foe()
	_check(_is_dead(foe), "harpon : l'arrivée peut le tuer")
	_check_harpoon_over("harpon, ennemi tué à l'arrivée")
	foe = await _duel(SKELETON, 9.0, 3, "harpon")
	var other: Node3D = await _pierce_add_foe(SKELETON, Vector3(3.0, 0.0, -7.0))
	await _down(foe)
	_player.call(&"_press_skill", 3)
	await _wait(0.1)
	foe.free()
	await _wait(1.0)
	_check(_foe_lost(other) == 0, "harpon : ne change pas de cible en vol")
	_check_harpoon_over("harpon, cible perdue en vol")


## L'ennemi accroché peut être pris en otage ou frappé : le bouclier lâche, ou reste.
func _test_harpoon_other_skills() -> void:
	var foe: Node3D = await _hook(3.0)
	_choose_variant(2, "otage")
	_aim_ahead(Vector3.FORWARD)
	_player.call(&"_press_skill", 2)
	await _wait(0.8)
	_check(_is_held(foe), "harpon puis Otage : l'ennemi est tenu")
	_check(_shields().is_empty() and not _is_hooked(), "harpon puis Otage : le bouclier lâche")
	_player.call(&"stop")
	foe = await _hook(2.5)
	_choose_variant(1, "acharnement")
	_player.call(&"_press_skill", 1)
	await _wait(1.0)
	_check(_second_press_label(1) == "Sauter !" and _is_hooked(), "harpon et Acharnement : les deux attendent")
	_player.call(&"_press_skill", 3)
	await _wait(0.3)
	_check(_player.get(&"_state") == CASTING and _is_down(foe), "harpon : tirer ne fait pas descendre de l'ennemi")
	_player.call(&"stop")


func _test_harpoon_standing_and_boss() -> void:
	var foe: Node3D = await _duel(SKELETON, 6.0, 3, "harpon")
	_player.call(&"_press_skill", 3)
	await _wait(1.0)
	_check(_foe_lost(foe) == WEAPON and _distance(foe) > 5.0, "harpon debout : touche sans accrocher (%d, %.1f m)" % [_foe_lost(foe), _distance(foe)])
	_check_harpoon_over("harpon debout")
	foe = await _duel(LORD, 6.0, 3, "harpon")
	await _down(foe)
	_player.call(&"_press_skill", 3)
	await _wait(0.5)
	_check(_label_texts().has("Trop lourd !") and _foe_lost(foe) == WEAPON, "harpon : un boss est trop lourd (%s)" % [_label_texts()])
	await _wait(0.5)
	_check(_distance(foe) > 5.0, "harpon : un boss ne bouge pas")
	_check_harpoon_over("harpon sur un boss")
	foe = await _duel(SKELETON, 11.5, 3, "harpon")
	await _down(foe)
	_player.call(&"_press_skill", 3)
	await _wait(0.2)
	_check(_shields().is_empty() and _cooldown(_player, 3) == 0.0, "harpon hors de portée : ne part pas")
	foe = await _duel(SKELETON, 6.0, 3, "harpon")
	await _add_wall(Vector3(0.0, 1.0, -3.0), Vector3(8.0, 3.0, 0.5))
	await _down(foe)
	_player.call(&"_press_skill", 3)
	await _wait(0.2)
	_check(_shields().is_empty() and _cooldown(_player, 3) == 0.0, "harpon derrière un mur : ne part pas")


func _test_harpoon_sp_change() -> void:
	var foe: Node3D = await _hook(6.0)
	_choose_variant(3, "enclume")
	await _wait(0.6)
	_check(_foe_lost(foe) == WEAPON, "harpon, autre choix : lâche sans tirer")
	_check_harpoon_over("harpon, autre choix")
	foe = await _duel(SKELETON, 9.0, 3, "harpon")
	await _down(foe)
	_player.call(&"_press_skill", 3)
	await _wait(0.1)
	_choose_variant(3, "enclume")
	await _wait(1.0)
	_check(_foe_lost(foe) == WEAPON, "harpon, autre choix pendant le vol : touche sans accrocher")
	_check_harpoon_over("harpon, autre choix pendant le vol")


func _test_harpoon_player_dies() -> void:
	var foe: Node3D = await _hook(6.0)
	_check(_is_hooked(), "harpon : accroché avant la mort du joueur")
	# Sans trigger_death(), qui chargerait le village.
	_state.set(&"is_dead", true)
	_player.call(&"_on_player_died")
	await _wait(0.3)
	_check(_shields().is_empty() and _foe_lost(foe) == WEAPON, "harpon : la mort du joueur retire le bouclier (%d)" % _shields().size())
	_check((_skills(_player).get(&"_second_presses") as Dictionary).is_empty(), "harpon, mort : rien en attente")
	_state.set(&"is_dead", false)


# ── Case d'une compétence à réactiver ────────────────────

func _spawn_slot_hud() -> Node:
	var hud: Node = (load("res://ui/hud.tscn") as PackedScene).instantiate()
	_world.add_child(hud)
	for i: int in 3:
		await process_frame
	return hud


func _slot(hud: Node, index: int) -> Control:
	return hud.get_node("RootControl/SkillBar").get_child(index)


func _slot_name(hud: Node, index: int) -> String:
	return (_slot(hud, index).get_node("VBox/NameLabel") as Label).text


## Part du tour du cadre que couvre la ligne du décompte.
func _countdown(hud: Node, index: int) -> float:
	var slot: Control = _slot(hud, index)
	return _length(slot.call(&"_get_countdown_line")) / _length(slot.call(&"_get_outline")) if slot.get(&"_is_second_press") else 0.0


func _length(line: PackedVector2Array) -> float:
	var result: float = 0.0
	for i: int in line.size() - 1:
		result += line[i].distance_to(line[i + 1])
	return result


## Les trois compétences à réactiver allument leur case, et la ligne qui en fait le tour se vide.
func _test_second_press_slot() -> void:
	for choice: Array in [[1, "acharnement", "Sauter !", 0.7, 1.4], [2, "otage", "Repousser !", 0.6, 3.6], [3, "harpon", "Tirer !", 0.6, 2.7]]:
		var slot: int = choice[0]
		var foe: Node3D = await _duel(SKELETON, 2.0, slot, choice[1])
		var hud: Node = await _spawn_slot_hud()
		var others: Array = [0, 1, 2, 3].filter(func(other: int) -> bool: return other != slot)
		var old_size: Vector2 = _slot(hud, slot).size
		var old_name: String = _slot_name(hud, slot)
		_check(_countdown(hud, slot) == 0.0, "%s : pas de décompte avant" % choice[1])
		foe.set_physics_process(true)
		foe.call(&"knock_down", 2.0)
		await _wait(0.1)
		_player.call(&"_press_skill", slot)
		await _wait(choice[3])
		await process_frame
		var first: float = _countdown(hud, slot)
		_check(_slot_name(hud, slot) == choice[2] and first > 0.4 and first < 0.98, "%s : case allumée, décompte entamé (%s, %.2f)" % [choice[1], _slot_name(hud, slot), first])
		_check(_slot(hud, slot).get(&"_countdown_color") == Color(1.0, 0.82, 0.35), "%s : ligne dorée" % choice[1])
		_check(others.all(func(other: int) -> bool: return _countdown(hud, other) == 0.0), "%s : les autres cases ne changent pas" % choice[1])
		_check(_slot(hud, slot).size == old_size, "%s : la case garde sa taille (%s)" % [choice[1], _slot(hud, slot).size])
		await _wait(choice[4] - choice[3])
		await process_frame
		var last: float = _countdown(hud, slot)
		_check(last > 0.0 and last < 0.4 and last < first, "%s : la ligne se vide (%.2f)" % [choice[1], last])
		_check(_slot(hud, slot).get(&"_countdown_color") == Color(1.0, 0.36, 0.3), "%s : rouge quand le temps va manquer" % choice[1])
		_player.call(&"_press_skill", slot)
		await _wait(0.1)
		await process_frame
		_check(_countdown(hud, slot) == 0.0 and _slot_name(hud, slot) == old_name, "%s : la case s'éteint après la deuxième pression (%s)" % [choice[1], _slot_name(hud, slot)])
		hud.queue_free()
		await _wait(0.8)


## Le bouclier attend encore pendant que le joueur monte sur un ennemi : deux cases allumées.
func _test_two_second_presses() -> void:
	var foe: Node3D = await _duel(SKELETON, 2.0, 1, "acharnement")
	_choose_variant(3, "harpon")
	var hud: Node = await _spawn_slot_hud()
	await _down(foe)
	_player.call(&"_press_skill", 3)
	await _wait(0.4)
	_player.call(&"_press_skill", 1)
	await _wait(0.8)
	await process_frame
	_check(_slot_name(hud, 1) == "Sauter !" and _slot_name(hud, 3) == "Tirer !" and _countdown(hud, 1) > 0.0 and _countdown(hud, 3) > 0.0,
		"deux cases allumées à la fois (%s, %s)" % [_slot_name(hud, 1), _slot_name(hud, 3)])
	_player.call(&"stop")
	hud.queue_free()
	await _wait(0.8)


## Curseur à trois mètres du joueur, dans cette direction.
func _aim_ahead(direction: Vector3) -> void:
	_aim_point(_player.global_position + direction * 3.0)


func _is_held(foe: Node) -> bool:
	return foe.call(&"is_held")


func _is_holding() -> bool:
	return (_player_health().get(&"interceptor") as Callable).is_valid()


## Clic au sol, là où est ce point à l'écran.
func _click_ground(point: Vector3) -> void:
	_player.call(&"_process_click", (_player.get(&"camera") as Camera3D).unproject_position(point))


func _shove_label() -> String:
	return _second_press_label(2)


## Le joueur a tout retrouvé, et reprend lui-même les coups.
func _check_let_go(context: String) -> void:
	for i: int in 2:
		await process_frame
	_check(not _is_holding()
		and (_skills(_player).get(&"_second_presses") as Dictionary).is_empty()
		and _player.find_children("*", "HostageArc", true, false).is_empty()
		and (int(_player.get(&"collision_mask")) & 4) == 4, "%s : plus rien ne reste de la prise" % context)


func _check_freed(foe: Node3D, context: String) -> void:
	var visual: Node3D = foe.get_node("VisualRoot")
	_check(not _is_held(foe) and foe.get(&"collision_layer") == 4 and visual.rotation.x == 0.0 and visual.position.x == 0.0,
		"%s : l'ennemi retrouve son corps" % context)


func _test_hostage_grab() -> void:
	var foe: Node3D = await _take_hostage()
	_check(_is_held(foe) and _is_holding() and _foe_lost(foe) == 0, "otage : relevé sans être blessé (%d)" % _foe_lost(foe))
	_check(absf(_distance(foe) - 0.95) < 0.05 and foe.global_position.z < _player.global_position.z, "otage : tenu devant le joueur (%.2f m)" % _distance(foe))
	_check(_height(foe) > 1.0, "otage : debout (%.2f m)" % _height(foe))
	_check(absf(_cooldown(_player, 2) - 10.0) < 0.3, "otage : recharge de 10 s")
	for slot: int in [1, 3]:
		_check(not _skills(_player).call(&"can_use", slot), "otage : la compétence %d attend" % slot)
	_check(_skills(_player).call(&"can_use", 0), "otage : la Riposte reste possible")

	# Il reste sur place, même poussé à marcher, et l'ennemi suit la souris.
	var from: Vector3 = _player.global_position
	_click_ground(from + Vector3(4.0, 0.0, 0.0))
	_aim_ahead(Vector3.BACK)
	await _wait(0.6)
	_check(_player.global_position.distance_to(from) < 0.02, "otage : le joueur reste sur place (%s)" % (_player.global_position - from))
	_check(foe.global_position.z > _player.global_position.z + 0.85, "otage : la souris le fait tourner (%s)" % (foe.global_position - _player.global_position))
	_check(_foe_lost(foe) == 0, "otage : pas de coup d'épée pendant la prise")
	_player.call(&"stop")
	await _check_let_go("otage lâché")
	_check_freed(foe, "otage lâché")


func _test_hostage_takes_blows() -> void:
	var foe: Node3D = await _take_hostage()
	var front: Node3D = await _pierce_add_foe(SKELETON, _player.global_position + Vector3(0.0, 0.0, -3.0))
	var side: Node3D = await _pierce_add_foe(SKELETON, _player.global_position + Vector3(-2.0, 0.0, -1.0))
	var behind: Node3D = await _pierce_add_foe(SKELETON, _player.global_position + Vector3(0.5, 0.0, 2.0))
	await _wait(0.3)
	_check(_shove_label() == "Repousser !", "otage : pas encore de force gagnée (%s)" % _shove_label())
	_hit_player(20, front)
	_check(_hurts.is_empty() and _shove_label() == "Repousser ×1,5", "otage : prend le coup de devant (%s, %s)" % [_hurts, _shove_label()])
	_hit_player(50, side)
	_check(_hurts.is_empty() and _shove_label() == "Repousser ×2", "otage : prend aussi un coup de biais (%s, %s)" % [_hurts, _shove_label()])
	_hit_player(20, null)
	_check(_hurts.is_empty() and _shove_label() == "Repousser ×2,5", "otage : prend le tir d'un ennemi disparu (%s, %s)" % [_hurts, _shove_label()])
	_hit_player(20, behind)
	_check(_hurts == [20] and _shove_label() == "Repousser ×2,5", "otage : ne protège pas le dos (%s, %s)" % [_hurts, _shove_label()])
	foe.call(&"_shoot", load("res://combat/enemy_projectile.tscn"), front.global_position + Vector3(0.0, 1.0, 0.0), Vector3.BACK, 20.0, 13.5)
	await _wait(0.6)
	_check(_hurts == [20] and _shove_label() == "Repousser ×3" and _projectiles().is_empty(), "otage : prend un projectile (%s, %s)" % [_hurts, _shove_label()])
	_check(_is_held(foe) and _foe_lost(foe) == 0, "otage : pas blessé avant la poussée (%d)" % _foe_lost(foe))
	_player.call(&"_press_skill", 2)
	await _wait(0.1)
	_check(_is_down(foe) and _foe_lost(foe) == 3 * WEAPON, "otage : quatre coups pris, poussée à × 3 (%d)" % _foe_lost(foe))
	_hit_player(20, front)
	_check(_hurts == [20, 20], "otage repoussé : le joueur prend de nouveau les coups (%s)" % [_hurts])


func _test_hostage_max_force() -> void:
	var foe: Node3D = await _take_hostage()
	var front: Node3D = await _pierce_add_foe(SKELETON, _player.global_position + Vector3(0.0, 0.0, -3.0))
	for i: int in 12:
		_hit_player(20, front)
	await _wait(0.3)
	_check(_hurts.is_empty() and _shove_label() == "Repousser MAX", "otage : × 5 au plus (%s, %s)" % [_hurts, _shove_label()])
	_player.call(&"_press_skill", 2)
	await _wait(0.2)
	_check(_foe_lost(foe) == 5 * WEAPON, "otage : poussée à × 5 (%d)" % _foe_lost(foe))


## De vraies attaques d'un autre squelette, sans aider le test.
func _test_hostage_real_fight() -> void:
	var foe: Node3D = await _take_hostage()
	var other: Node3D = await _pierce_add_foe(SKELETON, _player.global_position + Vector3(0.0, 0.0, -4.0))
	other.set(&"_spawn_position", other.global_position)
	other.set_physics_process(true)
	other.call(&"_lock_target", _player)
	await _wait(3.2)
	_check(_hurts.is_empty() and _shove_label().begins_with("Repousser ×"), "otage : un vrai attaquant frappe son allié (%s, %s)" % [_hurts, _shove_label()])

	foe = await _take_hostage()
	var boss: Node3D = await _pierce_add_foe(GUARDIAN, _player.global_position + Vector3(0.0, 0.0, -4.0))
	boss.call(&"_lock_target", _player)
	_start_line(boss)
	await _wait(1.2)
	_check(_hurts.is_empty() and _is_held(foe) and _shove_label() == "Repousser ×1,5", "otage : prend la frappe en ligne d'un boss (%s, %s)" % [_hurts, _shove_label()])


func _test_hostage_shove() -> void:
	var foe: Node3D = await _duel(SKELETON, 2.0, 2, "otage")
	await _down(foe)
	_aim_ahead(Vector3.FORWARD)
	for i: int in 3:
		_player.call(&"_press_skill", 2)
		await _wait(0.1)
	_check(_is_held(foe), "otage : marteler la touche ne le repousse pas aussitôt")
	await _wait(0.4)
	_check(_shove_label() == "Repousser !", "otage : la case propose de le repousser")
	_player.call(&"_press_skill", 2)
	await _wait(0.1)
	_check(_is_down(foe) and _foe_lost(foe) == WEAPON, "otage repoussé aussitôt : il retombe et il est blessé (%d)" % _foe_lost(foe))
	await _check_let_go("otage repoussé")
	_check_freed(foe, "otage repoussé")
	await _wait(0.4)
	_check(_distance(foe) > 1.3 and _distance(foe) < 3.0, "otage repoussé : reste à portée de Sentence (%.1f m)" % _distance(foe))
	_check(_is_down(foe) and _hurts.is_empty(), "otage repoussé : encore à terre")
	await _wait_until(func() -> bool: return not _is_down(foe), 3.0)
	_check(not _is_down(foe), "otage repoussé : il finit par se relever")


func _test_hostage_frees_himself() -> void:
	var foe: Node3D = await _take_hostage()
	for i: int in 3:
		_hit_player(20, null)
	await _wait(HOSTAGE_TIME - 0.4)
	_check(_is_held(foe), "otage : encore tenu juste avant la fin")
	await _wait(0.4)
	_check(not _is_held(foe) and not _is_down(foe) and _foe_lost(foe) == 0, "otage : après 4 s, il se libère debout et la force gagnée est perdue (%d)" % _foe_lost(foe))
	_check(_label_texts().has("Libéré !"), "otage : le jeu le dit (%s)" % [_label_texts()])
	await _check_let_go("otage libéré")
	_check_freed(foe, "otage libéré")


func _test_hostage_dies() -> void:
	var foe: Node3D = await _take_hostage()
	var front: Node3D = await _pierce_add_foe(SKELETON, _player.global_position + Vector3(0.0, 0.0, -3.0))
	_health(foe).call(&"take_damage", 100000, _player)
	_check(_is_dead(foe), "otage : peut mourir dans les mains du joueur")
	await _wait(0.1)
	await _check_let_go("otage mort")
	_hit_player(20, front)
	_check(_hurts == [20], "otage mort : il ne protège plus (%s)" % [_hurts])
	await _wait(1.5)
	_check(not is_instance_valid(foe), "otage mort : son corps disparaît")


func _test_hostage_interrupted() -> void:
	var foe: Node3D = await _take_hostage()
	await _wait(0.5)
	_player.call(&"_press_skill", 0)
	await _wait(0.05)
	_check(_player.get(&"_state") == GUARDING and not _is_held(foe), "otage : la Riposte le fait lâcher et lève la garde")
	await _check_let_go("otage et Riposte")
	_hit_player(20, foe)
	_check(_hurts.is_empty(), "otage : la garde bloque ensuite (%s)" % [_hurts])
	foe = await _take_hostage()
	_sps.call(&"deactivate_sp")
	await _wait(0.1)
	_check(not _is_held(foe) and not _is_down(foe), "otage : changer de SP le fait lâcher")
	await _check_let_go("otage sans SP")


## Au bord du vide, l'ennemi tenu reste sur le sol.
func _test_hostage_stays_on_ground() -> void:
	var foe: Node3D = await _take_hostage()
	_player.global_position = Vector3(20.3, _player.global_position.y, 0.0)
	_aim_ahead(Vector3.RIGHT)
	await _wait(0.5)
	_check(_is_held(foe) and foe.global_position.x <= 20.6, "otage : ne passe pas au-dessus du vide (%.2f)" % foe.global_position.x)
	_player.call(&"stop")


func _test_hostage_standing_and_boss() -> void:
	var foe: Node3D = await _duel(SKELETON, 3.0, 2, "otage")
	_player.call(&"_press_skill", 2)
	await _wait(0.5)
	_check(_foe_lost(foe) >= WEAPON and _health(foe).call(&"is_marked") and not _is_holding(), "otage debout : Coup de bouclier")
	foe = await _duel(LORD, 3.0, 2, "otage")
	await _down(foe)
	_player.call(&"_press_skill", 2)
	await _wait(0.5)
	_check(_foe_lost(foe) >= WEAPON and not _is_held(foe) and not _is_holding(), "otage : un boss est trop lourd")
	_check(_label_texts().has("Trop lourd !"), "otage : le jeu le dit (%s)" % [_label_texts()])
