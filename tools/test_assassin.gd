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
	await _test_mark_raises_damage()
	await _test_mark_applies_to_melee()
	await _test_mark_refresh()
	await _test_mark_stops_while_paused()
	await _test_mark_ends_with_death()
	await _test_mark_needs_target()
	await _test_cursor_targeting()
	await _test_shadow_step_behind()
	await _test_shadow_step_keeps_fighting()
	await _test_shadow_step_wall()
	await _test_shadow_step_unreachable()
	await _test_shadow_step_kills()
	await _test_shadow_step_no_target()
	await _test_dagger_shown()
	await _test_dagger_survives_flash()
	await _test_dagger_on_spawn()
	await _test_hurt_animation()
	await _test_hurt_keeps_attack()
	await _test_hurt_keeps_run()
	await _test_death_animation()
	await _test_boss_name()
	await _test_unlock_message()
	await _test_old_save_message()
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


# ── Marque ───────────────────────────────────────────────

func _test_mark_raises_damage() -> void:
	var health: Node = _health(_spawn_enemy(await _spawn_player(), 100000))
	health.call(&"apply_mark", 0.3, 5.0)
	health.call(&"take_damage", 100)
	await create_timer(4.8).timeout
	health.call(&"take_damage", 100)
	await create_timer(0.3).timeout
	health.call(&"take_damage", 100)
	_check(_losses == [130, 130, 100], "+30 %% pendant 5 s seulement (%s)" % [_losses])


func _test_mark_applies_to_melee() -> void:
	var player: Node3D = await _spawn_player()
	_equip(BOSS_SWORD)
	var enemy: Node3D = _spawn_enemy(player, 100000)
	_health(enemy).call(&"apply_mark", 0.3, 5.0)
	_engage(player, enemy)
	await _wait_until(func() -> bool: return not _losses.is_empty(), 1.5)
	_check(_losses == [68], "la Marque augmente les coups d'épée (%s)" % [_losses])


func _test_mark_refresh() -> void:
	var player: Node3D = await _spawn_player()
	var enemy: Node3D = _spawn_enemy(player, 100000)
	_apply_mark_skill(player, enemy)
	await create_timer(3.0).timeout
	_apply_mark_skill(player, enemy)
	_check(_rings(enemy) == 1, "un seul anneau par ennemi")
	await create_timer(3.0).timeout
	_health(enemy).call(&"take_damage", 100)
	_check(_losses == [130], "relancer la Marque repart pour 5 s, sans cumul (%s)" % [_losses])
	await create_timer(2.3).timeout
	_check(_rings(enemy) == 0, "l'anneau disparaît avec la Marque")


func _test_mark_stops_while_paused() -> void:
	var health: Node = _health(_spawn_enemy(await _spawn_player(), 100000))
	health.call(&"apply_mark", 0.3, 5.0)
	paused = true
	await create_timer(6.0).timeout
	paused = false
	_check(health.call(&"is_marked"), "la pause arrête la durée de la Marque")


func _test_mark_ends_with_death() -> void:
	var health: Node = _health(_spawn_enemy(await _spawn_player(), 50))
	health.call(&"apply_mark", 0.3, 5.0)
	health.call(&"take_damage", 100)
	_check(not health.call(&"is_marked"), "la mort retire la Marque")


func _test_mark_needs_target() -> void:
	var player: Node3D = await _spawn_player()
	_activate(ASSASSIN)
	_cast(player, 2)
	_check(_cooldown(player, 2) == 0.0, "sans cible, la Marque reste prête")
	var enemy: Node3D = _spawn_enemy(player, 100000)
	enemy.position.z = -9.0
	_engage(player, enemy)
	_cast(player, 2)
	_check(_cooldown(player, 2) == 0.0 and not _health(enemy).call(&"is_marked"), "cible à 9 m : hors de portée")
	enemy.position.z = -7.0
	_cast(player, 2)
	_check(_cooldown(player, 2) == 8.0 and _health(enemy).call(&"is_marked"), "cible à 7 m : marquée")
	_check(player.get(&"_target") == enemy, "la Marque ne coupe pas l'attaque en cours")


func _test_cursor_targeting() -> void:
	var player: Node3D = await _spawn_player()
	var locked: Node3D = _spawn_enemy(player, 100000)
	var aimed: Node3D = _spawn_enemy(player, 100000)
	aimed.position = Vector3(4.0, 1.0, -3.0)
	await physics_frame
	await physics_frame
	var camera: Camera3D = player.get_node("Camera3D")
	var on_enemy: Vector2 = camera.unproject_position(aimed.global_position)
	var near_enemy: Vector2 = camera.unproject_position(aimed.global_position + Vector3(1.2, 0.0, 0.0))
	var on_ground: Vector2 = camera.unproject_position(Vector3(-5.0, 1.0, 4.0))
	_check(_skills(player).call(&"find_target", 8.0, on_enemy) == _health(aimed), "l'ennemi sous le curseur est visé")
	_check(_skills(player).call(&"find_target", 8.0, near_enemy) == _health(aimed), "l'ennemi proche du curseur est visé")
	_check(_skills(player).call(&"find_target", 8.0, on_ground) == null, "sans sélection, personne loin du curseur")
	_check(_skills(player).call(&"find_target", 3.0, on_enemy) == null, "viser trop loin ne touche pas un autre ennemi")
	_engage(player, locked)
	_check(_skills(player).call(&"find_target", 8.0, on_enemy) == _health(locked), "l'ennemi sélectionné passe avant le curseur")


# ── Pas de l'ombre ───────────────────────────────────────

func _test_shadow_step_behind() -> void:
	var player: Node3D = await _spawn_player()
	_activate(ASSASSIN)
	_equip(BOSS_SWORD)
	var enemy: Node3D = _spawn_enemy(player, 100000)
	enemy.position.z = -5.0
	_engage(player, enemy)
	_cast(player, 1)
	var pos: Vector3 = player.global_position
	_check(absf(pos.z + 6.4) < 0.1 and absf(pos.x) < 0.1, "arrivée derrière l'ennemi (%s)" % pos)
	var facing: Vector3 = player.call(&"get_facing_direction")
	_check(facing.dot(Vector3.BACK) > 0.99, "le joueur regarde l'ennemi")
	# 58 × 1,4 = 81, puis × 1,6.
	_check(_losses == [130], "dégâts du Pas de l'ombre (%s)" % [_losses])
	_check(_cooldown(player, 1) == 4.0, "recharge de 4 s")
	_check(player.get(&"_target") == enemy, "l'ennemi reste ciblé")


func _test_shadow_step_keeps_fighting() -> void:
	var player: Node3D = await _spawn_player()
	_activate(ASSASSIN)
	var enemy: Node3D = _spawn_enemy(player, 100000)
	enemy.position.z = -5.0
	_engage(player, enemy)
	_cast(player, 1)
	var anim_player: AnimationPlayer = player.get(&"anim_player")
	await create_timer(0.2).timeout
	_check(anim_player.current_animation == "Melee_1H_Attack_Stab", "le geste d'estoc reste visible")
	await _wait_until(func() -> bool: return _losses.size() >= 2, 2.0)
	_check(_losses.size() == 2, "l'enchaînement reprend tout seul")


func _test_shadow_step_wall() -> void:
	var player: Node3D = await _spawn_player()
	_activate(ASSASSIN)
	player.global_position = Vector3(0.0, 1.0, -14.5)
	var enemy: Node3D = _spawn_enemy(player, 100000)
	enemy.position.z = -19.5
	_engage(player, enemy)
	_cast(player, 1)
	var pos: Vector3 = player.global_position
	_check(_losses.size() == 1 and pos.z >= -20.0 and pos.distance_to(enemy.global_position) < 1.6,
		"arrivée sur un côté libre au bord du sol (%s)" % pos)


func _test_shadow_step_unreachable() -> void:
	var player: Node3D = await _spawn_player()
	_activate(ASSASSIN)
	var island := NavigationMesh.new()
	island.vertices = PackedVector3Array([
		Vector3(22.0, 0.0, -4.0), Vector3(22.0, 0.0, 4.0), Vector3(30.0, 0.0, 4.0), Vector3(30.0, 0.0, -4.0),
	])
	island.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	_add_navigation(island)
	player.global_position = Vector3(18.5, 1.0, 0.0)
	var enemy: Node3D = _spawn_enemy(player, 100000)
	enemy.position = Vector3(25.0, 1.0, 0.0)
	for i: int in 4:
		await physics_frame
	var nav_map: RID = player.get_world_3d().navigation_map
	_check(NavigationServer3D.map_get_closest_point(nav_map, enemy.position).x > 24.0, "l'îlot de l'ennemi est navigable")
	_engage(player, enemy)
	_cast(player, 1)
	_check(player.global_position.x < 19.0 and _losses.is_empty() and _cooldown(player, 1) == 0.0,
		"un ennemi inatteignable à pied n'est pas visé")


func _test_shadow_step_kills() -> void:
	var player: Node3D = await _spawn_player()
	_activate(ASSASSIN)
	var enemy: Node3D = _spawn_enemy(player, 1)
	enemy.position.z = -5.0
	_engage(player, enemy)
	_cast(player, 1)
	_check(player.get(&"current_target") == null and player.get(&"_state") == 0, "retour au repos si l'ennemi meurt")
	await create_timer(1.0).timeout
	_check(player.get(&"_state") == 0, "toujours au repos ensuite")


func _test_shadow_step_no_target() -> void:
	var player: Node3D = await _spawn_player()
	_activate(ASSASSIN)
	var before: Vector3 = player.global_position
	_cast(player, 1)
	_check(player.global_position == before and _cooldown(player, 1) == 0.0, "sans cible, le Pas de l'ombre reste prêt")


# ── Dague ────────────────────────────────────────────────

func _test_dagger_shown() -> void:
	var player: Node3D = await _spawn_player()
	_check(_held(player) == "sword", "épée sans spécialisation (%s)" % _held(player))
	_activate(ASSASSIN)
	_check(_held(player) == "dagger", "dague avec l'Assassin (%s)" % _held(player))
	_activate("sp_guerrier")
	_check(_held(player) == "sword", "épée avec le Guerrier")
	_activate(ASSASSIN)
	_sps.call(&"deactivate_sp")
	_check(_held(player) == "sword", "épée après désactivation")
	_activate(ASSASSIN)
	_sps.call(&"deactivate_sp")
	player.call(&"_on_player_died")
	_check(_held(player) == "sword", "épée après la mort")


func _test_dagger_survives_flash() -> void:
	var player: Node3D = await _spawn_player()
	_equip(BOSS_SWORD)
	_activate(ASSASSIN)
	player.call(&"_trigger_hit_flash")
	await create_timer(0.3).timeout
	_check(_held(player) == "dagger", "la dague reste après un coup reçu")
	_sps.call(&"deactivate_sp")
	_check(_held(player) == "sword" and _blade_color(player).is_equal_approx(GOLD),
		"l'épée retrouve sa couleur")


func _test_dagger_on_spawn() -> void:
	var player: Node3D = await _spawn_player()
	_activate(ASSASSIN)
	var second: Node3D = (load(PLAYER_SCENE) as PackedScene).instantiate()
	second.position = Vector3(5.0, 1.0, 0.0)
	_world.add_child(second)
	await physics_frame
	_check(_held(player) == "dagger" and _held(second) == "dagger", "dague dès l'arrivée dans une scène")


# ── Blessure, mort et nom du boss ────────────────────────

func _test_hurt_animation() -> void:
	var player: Node3D = await _spawn_player()
	_health(player).call(&"take_damage", 5)
	await physics_frame
	await physics_frame
	_check(_anim(player) == "Hit_A", "geste de blessure à l'arrêt (%s)" % _anim(player))
	await _wait_until(func() -> bool: return _anim(player) == "Idle_A", 3.0)
	_check(_anim(player) == "Idle_A", "retour au repos ensuite")


func _test_hurt_keeps_attack() -> void:
	var player: Node3D = await _spawn_player()
	_engage(player, _spawn_enemy(player, 1000))
	await _wait_until(func() -> bool: return player.get(&"_is_attack_in_progress"), 1.0)
	_health(player).call(&"take_damage", 5)
	await physics_frame
	_check(_anim(player) == "Melee_1H_Attack_Slice_Horizontal", "un coup reçu ne coupe pas l'attaque")
	await _wait_until(func() -> bool: return not _losses.is_empty(), 1.0)
	_check(_losses.size() == 1, "l'attaque porte malgré la blessure")


func _test_hurt_keeps_run() -> void:
	var player: Node3D = await _spawn_player()
	player.call(&"move_to", Vector3(8.0, 0.0, 0.0))
	await create_timer(0.3).timeout
	_health(player).call(&"take_damage", 5)
	await physics_frame
	_check(_anim(player) == "Running_A", "un coup reçu ne coupe pas la course (%s)" % _anim(player))


func _test_death_animation() -> void:
	var player: Node3D = await _spawn_player()
	# Sans trigger_death(), qui chargerait le village.
	_state.set(&"is_dead", true)
	player.call(&"_on_player_died")
	var anim_player: AnimationPlayer = player.get(&"anim_player")
	await physics_frame
	_check(_anim(player) == "Death_A", "le joueur tombe (%s)" % _anim(player))
	await create_timer(1.0).timeout
	_check(anim_player.assigned_animation == "Death_A", "il reste au sol")
	_state.set(&"is_dead", false)
	await create_timer(0.2).timeout
	_check(anim_player.assigned_animation == "Death_A", "il ne se relève pas pendant le fondu")


func _test_boss_name() -> void:
	await _spawn_player()
	var boss: Node = await _spawn_idle(BOSS_SCENE)
	_check(boss.get(&"boss_name") == "Seigneur Squelette", "nom du boss sans crochet")


# ── Message de déblocage ─────────────────────────────────

func _test_unlock_message() -> void:
	var hud: Node = await _spawn_hud()
	_check(not _message(hud).visible, "pas de message sans nouvelle carte")
	_sps.call(&"unlock_sp", ASSASSIN)
	var text: String = (_message(hud).get_child(0) as Label).text
	_check(_message(hud).visible and text == "SP3 Assassin débloquée !\n[R] Choisir | [T] Activer", "message de déblocage (%s)" % text)
	await create_timer(7.0).timeout
	_check(not _message(hud).visible, "le message disparaît seul")


func _test_old_save_message() -> void:
	await _spawn_player()
	_sps.call(&"unlock_sp", "sp_guerrier")
	_write_save(func(data: Dictionary) -> void:
		data["quests"]["completed"] = [{"quest_id": "quest_f2_mage"}]
	)
	# Le menu charge la partie avant que l'écran de jeu existe.
	_save.call(&"load_game")
	_save.call(&"load_game")
	var hud: Node = (load(HUD_SCENE) as PackedScene).instantiate()
	_world.add_child(hud)
	await process_frame
	_check(_message(hud).visible and (_message(hud).get_child(0) as Label).text.begins_with("SP3 Assassin débloquée"),
		"une ancienne partie annonce l'Assassin, pas les anciennes cartes")
	hud.queue_free()
	_save.call(&"save_game")
	_save.call(&"load_game")
	hud = (load(HUD_SCENE) as PackedScene).instantiate()
	_world.add_child(hud)
	await process_frame
	_check(not _message(hud).visible, "l'annonce ne revient pas au chargement suivant")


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


func _health(enemy: Node) -> Node:
	return enemy.get_node("HealthComponent")


func _skills(player: Node) -> Node:
	return player.get_node("Skills")


## Pose la Marque sans viser ni attendre la recharge.
func _apply_mark_skill(player: Node, enemy: Node) -> void:
	var action: RefCounted = _skills(player).call(&"create_action", load("res://data/skills/skill_marque.tres"))
	action.set(&"target", _health(enemy))
	action.call(&"execute")


func _cast(player: Node, slot: int) -> void:
	_skills(player).call(&"try_use", slot)


func _cooldown(player: Node, slot: int) -> float:
	return _skills(player).call(&"get_cooldown_left", slot)


func _rings(enemy: Node) -> int:
	return enemy.find_children("MarkIndicator*", "", false, false).size()


## « dagger » ou « sword », d'après la longueur du modèle tenu.
func _held(player: Node) -> String:
	return "dagger" if _sword_mesh(player).mesh.get_aabb().size.y < 1.4 else "sword"


func _anim(player: Node) -> String:
	return (player.get(&"anim_player") as AnimationPlayer).current_animation


func _message(hud: Node) -> Control:
	return hud.get_node("RootControl/SPUnlockPanel")
