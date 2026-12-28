## Vérifie la Riposte : blocage de chaque attaque, contre-coup, garde ratée, ordres retenus,
## et la sortie à pied des attaques annoncées.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_riposte.gd
extends "res://tools/test_enemies.gd"

const GUARDING: int = 5
const PLAYER_ATTACKING: int = 3
const MAGE_SP: String = "sp_mage"
const WARRIOR_SP: String = "sp_guerrier"
## Temps que met un joueur à réagir à une zone au sol.
const REACTION: float = 0.3
## Dégâts rendus avec l'épée de départ : dégâts bloqués + 15 × 1,5.
const RETURNED: Dictionary = {MUSHNUB: 38, BRUTE: 53, WARRIOR: 43, MAGE: 47, GUARDIAN: 61, LORD: 61}
const WAVE_RADIUS: float = 3.0
## Temps à terre des voisins ; un boss en garde 60 %.
const WAVE_DOWN_TIME: float = 2.0
const WAVE_RISE_TIME: float = 0.4
## Contre-coup au corps à corps, puis renvoyé de loin.
const WAVE_DISTANCES: Array[float] = [1.5, 6.0]


func _run_tests() -> void:
	_suite = "test_riposte"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")
	_offer_every_version()

	for scene_path: String in RETURNED:
		await _test_blocks_attack(scene_path)
	await _test_blocks_line_from_afar()
	await _test_blocks_volley_once()
	await _test_two_hits_at_once()
	await _test_missed_guard()
	await _test_protection_ends()
	await _test_no_attacker()
	await _test_shot_from_removed_attacker()
	await _test_attacker_dies_before_strike()
	await _test_strike_kills()
	await _test_spirit_and_sp_damage()
	await _test_knockback_and_big_number()
	await _test_keeps_fighting()
	await _test_held_click_on_ground()
	await _test_held_click_on_moving_enemy()
	await _test_held_click_on_dead_enemy()
	await _test_guard_cancels_hit()
	await _test_early_key()
	await _test_pause_keeps_guard()
	await _test_interrupted_guard()
	await _test_sp_change_while_guarding()
	await _test_animations_and_shield()
	await _test_walk_out()
	await _test_old_save_gets_base_skills()

	for scene_path: String in [WARRIOR, GUARDIAN, LORD]:
		await _test_wave_down_time(scene_path)
	await _test_wave_range()
	await _test_wave_only_knocks_down()
	await _test_wave_walls()
	await _test_wave_where_thrown_back_hit_lands()
	await _test_wave_when_strike_kills()
	await _test_wave_needs_strike()
	await _test_wave_cooldown()
	await _test_wave_not_in_base_version()
	_save.call(&"reset_save")


# ── Blocage ──────────────────────────────────────────────

func _test_blocks_attack(scene_path: String) -> void:
	var foe: Node3D = await _spawn_duel(scene_path, FOES[scene_path]["near"])
	await _wait_attack(foe)
	# L'incantation et le vol du projectile durent plus que la garde : on la lève au dernier moment.
	await _wait(0.6 if scene_path == MAGE else 0.0)
	_cast(_player, 0)
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 2.0)
	_check(_hurts.is_empty(), "%s : attaque bloquée (%s)" % [foe.name, _hurts])
	_check(_foe_lost(foe) == RETURNED[scene_path], "%s : %d dégâts rendus (%d)" % [foe.name, RETURNED[scene_path], _foe_lost(foe)])
	_check(_projectiles().is_empty(), "%s : le tir bloqué disparaît" % foe.name)


func _test_blocks_line_from_afar() -> void:
	var boss: Node3D = await _spawn_duel(GUARDIAN, 3.0)
	_start_line(boss)
	_player.global_position.z += 3.0
	_cast(_player, 0)
	await _wait_until(func() -> bool: return not _player_projectiles().is_empty(), 1.5)
	_check(_player_projectiles().size() == 1 and _foe_lost(boss) == 0, "à 6 m, la riposte part comme un projectile")
	await _wait_until(func() -> bool: return _foe_lost(boss) > 0, 1.0)
	_check(_hurts.is_empty() and _foe_lost(boss) == 61, "la ligne du Gardien est renvoyée (%s, %d)" % [_hurts, _foe_lost(boss)])


func _test_blocks_volley_once() -> void:
	var lord: Node3D = await _spawn_duel(LORD, 13.0, true)
	_cast(_player, 0)
	for i: int in 5:
		lord.call(&"_shoot", lord.get(&"projectile_scene"), Vector3(0.1 * i - 0.2, 1.0, -1.5), Vector3.BACK, 24, 13.0)
	await _wait(1.5)
	_check(_hurts.is_empty() and _projectiles().is_empty(), "cinq projectiles à la fois : aucun dégât (%s)" % [_hurts])
	_check(_foe_lost(lord) == 47, "cinq projectiles à la fois : une seule riposte (%d)" % _foe_lost(lord))


func _test_two_hits_at_once() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 1.5, true)
	_cast(_player, 0)
	_hit_player(38, foe)
	_hit_player(30, foe)
	_check(_hurts.is_empty(), "deux coups en même temps : le deuxième est ignoré (%s)" % [_hurts])
	await _wait(0.5)
	_check(_foe_lost(foe) == 61, "deux coups en même temps : le premier est rendu (%d)" % _foe_lost(foe))


func _test_missed_guard() -> void:
	var foe: Node3D = await _spawn_duel(MUSHNUB, 1.5, true)
	_cast(_player, 0)
	_check(_player.get(&"_state") == GUARDING, "la garde se lève tout de suite")
	await _wait(0.9)
	_check(_player.get(&"_state") == GUARDING, "la garde tient encore à 0,9 s")
	await _wait(0.2)
	_check(_player.get(&"_state") == IDLE and _foe_lost(foe) == 0, "la garde retombe après 1 s")
	_check(absf(_cooldown(_player, 0) - 4.9) < 0.1, "une garde ratée perd sa recharge (%.2f)" % _cooldown(_player, 0))
	_hit_player(15, foe)
	_check(_hurts == [15], "plus de protection après la garde (%s)" % [_hurts])


func _test_protection_ends() -> void:
	var foe: Node3D = await _spawn_duel(MUSHNUB, 1.5, true)
	_cast(_player, 0)
	_hit_player(15, foe)
	await _wait(0.25)
	_hit_player(15, foe)
	_check(_hurts.is_empty(), "protégé pendant le contre-coup (%s)" % [_hurts])
	await _wait(0.1)
	_hit_player(15, foe)
	_check(_hurts == [15], "vulnérable 0,3 s après le blocage (%s)" % [_hurts])


# ── Contre-coup ──────────────────────────────────────────

func _test_no_attacker() -> void:
	for is_dead: bool in [true, false]:
		var foe: Node3D = await _spawn_duel(MUSHNUB, 1.5, true)
		_cast(_player, 0)
		if is_dead:
			_health(foe).set(&"current_health", 0)
		_hit_player(24, foe if is_dead else null)
		_check(_hurts.is_empty() and _anim(_player) == "Melee_Block_Hit", "attaquant mort ou inconnu : bloqué (%s)" % _anim(_player))
		await _wait(0.4)
		_check(_player.get(&"_state") == IDLE and _player_projectiles().is_empty(), "attaquant mort ou inconnu : pas de contre-coup")


func _test_shot_from_removed_attacker() -> void:
	var lord: Node3D = await _spawn_duel(LORD, 9.0, true)
	lord.call(&"_shoot", lord.get(&"projectile_scene"), Vector3(0.0, 1.0, -1.5), Vector3.BACK, 24, 13.0)
	lord.free()
	_cast(_player, 0)
	await _wait(0.9)
	_check(_hurts.is_empty() and _projectiles().is_empty(), "tir d'un ennemi déjà retiré : bloqué (%s)" % [_hurts])
	_check(_player.get(&"_state") == IDLE and _player_projectiles().is_empty(), "tir d'un ennemi déjà retiré : pas de contre-coup")


func _test_attacker_dies_before_strike() -> void:
	var foe: Node3D = await _spawn_duel(MUSHNUB, 1.5, true)
	_cast(_player, 0)
	_hit_player(24, foe)
	foe.free()
	await _wait(0.4)
	_check(_player.get(&"_state") == IDLE and not _player_health().get(&"is_invulnerable"), "l'attaquant disparaît avant le contre-coup")


func _test_strike_kills() -> void:
	var foe: Node3D = await _spawn_duel(MUSHNUB, 1.5, true)
	_health(foe).set(&"current_health", 20)
	_cast(_player, 0)
	_hit_player(15, foe)
	await _wait(0.5)
	_check(foe.get(&"_state") == DEAD, "la riposte peut tuer")
	_check(_player.get(&"_state") == IDLE and _player.get(&"current_target") == null, "retour au repos après une riposte mortelle")


func _test_spirit_and_sp_damage() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 3.0, true)
	_state.call(&"add_xp", 1000000)
	_spend(&"spirit", 25)
	_activate(WARRIOR_SP)
	_cast(_player, 0)
	_hit_player(38, foe)
	await _wait(0.4)
	# Arme : 15 × 1,5 = 23 avec la SP, puis × 1,5 d'Esprit et × 1,5 de la Riposte. Le coup bloqué ne change pas.
	_check(_foe_lost(foe) == 90, "l'Esprit et la SP renforcent la part de l'arme (%d)" % _foe_lost(foe))


func _test_knockback_and_big_number() -> void:
	var foe: Node3D = await _spawn_duel(MUSHNUB, 1.5, true)
	_cast(_player, 0)
	_hit_player(15, foe)
	var texts: Array = _label_texts()
	_check(texts == ["Bloqué !"], "« Bloqué ! » à la place des dégâts (%s)" % [texts])
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 1.0)
	_check(_push(foe).length() >= 11.0, "fort recul (%.1f)" % _push(foe).length())
	var numbers: Array[Node] = _world.get_children().filter(func(node: Node) -> bool: return node is Label3D and node.text == "38!")
	await _wait(0.3)
	_check(numbers.size() == 1 and (numbers[0] as Label3D).scale.x > 1.8, "grand chiffre de dégâts (%s)" % [_label_texts()])


# ── Ordres du joueur ─────────────────────────────────────

func _test_keeps_fighting() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 1.4, true)
	_cast(_player, 0)
	_hit_player(38, foe)
	await _wait(0.4)
	_check(_player.get(&"current_target") == foe and _player.get(&"_state") == PLAYER_ATTACKING, "il continue d'attaquer cet ennemi")
	await _wait_until(func() -> bool: return _foe_lost(foe) > 61, 2.0)
	_check(_foe_lost(foe) == 61 + 14, "l'épée reprend après la riposte (%d)" % _foe_lost(foe))


func _test_held_click_on_ground() -> void:
	for has_block: bool in [false, true]:
		var foe: Node3D = await _spawn_duel(GUARDIAN, 3.0, true)
		var start: Vector3 = _player.global_position
		_cast(_player, 0)
		await _wait(0.1)
		_click(Vector3(5.0, 0.0, 0.0))
		await _wait(0.3)
		_check(_player.get(&"_state") == GUARDING and _flat(_player.global_position - start) < 0.01, "un clic ne casse pas la garde")
		if has_block:
			_hit_player(38, foe)
		await _wait(2.0)
		_check(_flat(_player.global_position - Vector3(5.0, 0.0, 0.0)) < 0.3 and _player.get(&"current_target") == null,
			"le clic est exécuté après la garde (bloqué : %s, %s)" % [has_block, _player.global_position])


func _test_held_click_on_moving_enemy() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 4.0, true)
	_cast(_player, 0)
	await _wait(0.1)
	# Le premier clic sélectionne, le deuxième attaque.
	for i: int in 2:
		_click(foe.global_position)
		await _wait(0.1)
	foe.global_position += Vector3(4.0, 0.0, 0.0)
	await _wait(1.0)
	_check(_player.get(&"current_target") == foe, "l'ennemi cliqué pendant la garde est attaqué, même s'il a bougé")


func _test_held_click_on_dead_enemy() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 4.0, true)
	_cast(_player, 0)
	await _wait(0.1)
	for i: int in 2:
		_click(foe.global_position)
		await _wait(0.1)
	foe.free()
	await _wait(1.0)
	_check(_player.get(&"_state") == IDLE, "l'ennemi cliqué pendant la garde a disparu : retour au repos")


func _test_guard_cancels_hit() -> void:
	_player = await _spawn_player()
	_calm(_player)
	var enemy: Node3D = _spawn_enemy(_player, 1000)
	await _start_second_hit(_player, enemy)
	_cast(_player, 0)
	await _wait(0.6)
	_check(_losses.size() == 1, "lever la garde annule le coup en cours (%s)" % [_losses])
	_check(_next_step(_player) == 1, "la garde garde l'enchaînement")


func _test_early_key() -> void:
	await _spawn_duel(MUSHNUB, 12.0, true)
	await _press(KEY_1)
	_check(_cooldown(_player, 1) > 0.0, "la Charge part")
	await _wait(0.05)
	await _press(KEY_SPACE)
	_check(_player.get(&"_state") != GUARDING, "pas de garde pendant la Charge")
	await _wait(0.2)
	_check(_player.get(&"_state") == GUARDING, "Espace pressé pendant la Charge : la garde suit")

	await _spawn_duel(MUSHNUB, 12.0, true)
	for left: float in [0.3, 0.1]:
		_skills(_player).get(&"_cooldowns")["riposte"] = left
		await _press(KEY_SPACE)
		await _wait(0.35)
		_check((_player.get(&"_state") == GUARDING) == (left < 0.15), "Espace pressé %.1f s trop tôt" % left)


# ── Garde interrompue ────────────────────────────────────

func _test_pause_keeps_guard() -> void:
	var foe: Node3D = await _spawn_duel(MUSHNUB, 1.5, true)
	_cast(_player, 0)
	paused = true
	await create_timer(2.0).timeout
	paused = false
	await _wait(0.8)
	_hit_player(15, foe)
	_check(_hurts.is_empty(), "la pause arrête la durée de la garde")


func _test_interrupted_guard() -> void:
	for has_block: bool in [false, true]:
		var foe: Node3D = await _spawn_duel(GUARDIAN, 1.5, true)
		_cast(_player, 0)
		if has_block:
			_hit_player(38, foe)
		_player.call(&"reset_transient_state")
		_check(not _player_health().get(&"is_blocking") and not _player_health().get(&"is_invulnerable"), "garde coupée : plus aucune protection")
		await _wait(0.4)
		_check(_foe_lost(foe) == 0 and _player.get(&"_state") == IDLE, "garde coupée : pas de contre-coup")
		_check(_player.find_children("*", "GuardGlow", false, false).is_empty(), "garde coupée : plus de lueur")


func _test_sp_change_while_guarding() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 1.5, true)
	_cast(_player, 0)
	_activate(MAGE_SP)
	_hit_player(38, foe)
	await _wait(0.4)
	_check(_hurts.is_empty() and _foe_lost(foe) > 0, "changer de SP ne casse pas la garde")
	_hit_player(10, foe)
	_check(_hurts == [10], "changer de SP ne laisse pas le joueur protégé (%s)" % [_hurts])


# ── Apparence ────────────────────────────────────────────

func _test_animations_and_shield() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 1.5, true)
	_check(_has_shield(), "bouclier sans SP")
	_cast(_player, 0)
	await _wait(0.1)
	_check(_anim(_player) == "Melee_Blocking", "geste de garde (%s)" % _anim(_player))
	_check(_player.find_children("*", "GuardGlow", false, false).size() == 1, "lueur pendant la garde")
	foe.global_position = _player.global_position + Vector3(1.5, 0.0, 0.0)
	_hit_player(38, foe)
	_check(_anim(_player) == "Melee_Block_Attack", "geste du contre-coup (%s)" % _anim(_player))
	_check((_player.call(&"get_facing_direction") as Vector3).dot(Vector3.RIGHT) > 0.99, "il se tourne vers l'attaquant")
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 1.0)
	_check_position(_player.get(&"anim_player"), 0.45, "impact du contre-coup calé sur l'animation")

	await _spawn_duel(MUSHNUB, 12.0, true)
	_cast(_player, 0)
	await _wait(1.3)
	_check(_anim(_player) == "Idle_A" and _player.find_children("*", "GuardGlow", false, false).is_empty(),
		"retour au repos après une garde ratée (%s)" % _anim(_player))
	for sp: Array in [[MAGE_SP, false], [ASSASSIN, false], [WARRIOR_SP, true]]:
		_activate(sp[0])
		_check(_has_shield() == sp[1], "%s : bouclier %s" % sp)
	_activate(MAGE_SP)
	_sps.call(&"deactivate_sp")
	_check(_has_shield(), "le bouclier revient sans SP")


# ── Sortir à pied ────────────────────────────────────────

## Collé à l'ennemi, le pire cas. La ligne se quitte par le côté, les cercles en s'éloignant.
func _test_walk_out() -> void:
	for attack: Array in [[BRUTE, 1.2, false], [GUARDIAN, 1.4, false], [GUARDIAN, 1.4, true], [LORD, 1.4, false]]:
		var foe: Node3D = await _spawn_duel(attack[0], attack[1])
		await _wait_until(func() -> bool: return foe.get(&"_is_winding_up"), 2.0)
		if attack[2]:
			_start_line(foe)
		await _wait(REACTION)
		_check(foe.get(&"_is_winding_up"), "%s : l'attaque est annoncée assez tôt" % foe.name)
		_player.call(&"move_to", Vector3(8.0, 0.0, 0.0) if attack[2] else Vector3(0.0, 0.0, 8.0))
		await _wait_until(func() -> bool: return not foe.get(&"_is_winding_up"), 1.0)
		await _wait(0.05)
		_check(_hurts.is_empty(), "%s (ligne : %s) : on en sort à pied (%s)" % [foe.name, attack[2], _hurts])


# ── Sauvegarde ───────────────────────────────────────────

func _test_old_save_gets_base_skills() -> void:
	_player = await _spawn_player()
	_sps.call(&"unlock_sp", WARRIOR_SP)
	_sps.call(&"unlock_sp", MAGE_SP)
	_write_save(func(data: Dictionary) -> void:
		data["scene_path"] = "res://floor_1.tscn"
		data["sp"].erase("active_sp_id")
	)
	_save.call(&"load_game")
	_check(_unlocked_ids() == [WARRIOR_SP, MAGE_SP], "une ancienne partie garde ses SP (%s)" % [_unlocked_ids()])
	var ids: Array = (_skills(_player).call(&"get_skills") as Array).map(func(skill: Resource) -> String: return skill.get(&"skill_id"))
	_check(ids == ["riposte", "charge", "tourbillon", "coup_bouclier"], "une ancienne partie reçoit les compétences de base (%s)" % [ids])


# ── Onde de choc ─────────────────────────────────────────

func _test_wave_down_time(scene_path: String) -> void:
	var struck: Node3D = await _wave_spawn_duel(1.5)
	var neighbour: Node3D = await _wave_add_foe(scene_path, Vector3(0.0, 0.0, -4.0))
	await _wave_riposte(struck)
	_check(_wave_is_down(struck) and _wave_is_down(neighbour), "onde : %s tombe avec l'ennemi riposté" % neighbour.name)
	struck.set_physics_process(true)
	neighbour.set_physics_process(true)
	var time_down: float = WAVE_DOWN_TIME * (0.6 if BOSSES.has(scene_path) else 1.0)
	await _wait(time_down - 0.05)
	_check(_wave_is_down(neighbour) and not neighbour.get(&"_is_rising"), "onde : %s reste à terre %.1f s" % [neighbour.name, time_down])
	await _wait(0.1)
	_check(neighbour.get(&"_is_rising"), "onde : %s se relève après %.1f s" % [neighbour.name, time_down])
	await _wait(WAVE_RISE_TIME)
	_check(not _wave_is_down(neighbour), "onde : puis %s est debout" % neighbour.name)
	await _wait(2.4 - time_down - 0.05 - WAVE_RISE_TIME)
	_check(_wave_is_down(struck) and not struck.get(&"_is_rising"), "onde : l'ennemi riposté reste à terre 2,5 s")
	_wave_forget_choice()


## La distance se mesure entre les centres, depuis l'ennemi riposté et non depuis le joueur.
func _test_wave_range() -> void:
	var struck: Node3D = await _wave_spawn_duel(1.5)
	var inside: Node3D = await _wave_add_foe(WARRIOR, Vector3(0.0, 0.0, -4.4))
	var outside: Node3D = await _wave_add_foe(WARRIOR, Vector3(3.1, 0.0, -1.5))
	var near_player: Node3D = await _wave_add_foe(WARRIOR, Vector3(0.0, 0.0, 1.7))
	await _wave_riposte(struck)
	_check(_wave_is_down(inside), "onde : à 2,9 m, il tombe")
	_check(not _wave_is_down(outside), "onde : à 3,1 m, il ne tombe pas")
	_check(not _wave_is_down(near_player), "onde : près du joueur mais loin de l'ennemi riposté, il ne tombe pas")
	var discs: Array[Node] = _wave_discs()
	_check(discs.size() == 1, "onde : une seule zone au sol (%d)" % discs.size())
	if discs.size() == 1:
		var disc := discs[0] as MeshInstance3D
		_check(is_equal_approx((disc.mesh as CylinderMesh).top_radius, WAVE_RADIUS) and _flat(disc.global_position - struck.global_position) < 0.01,
			"onde : la zone a son rayon et part de l'ennemi riposté (%s)" % disc.global_position)
	await _wait(1.0)
	_check(_wave_discs().is_empty(), "onde : la zone au sol disparaît")
	_wave_forget_choice()


func _test_wave_only_knocks_down() -> void:
	var struck: Node3D = await _wave_spawn_duel(1.5)
	var neighbour: Node3D = await _wave_add_foe(MUSHNUB, Vector3(1.5, 0.0, -1.5))
	await _wave_riposte(struck)
	_check(_foe_lost(struck) == 50 and _push(struck).length() > 0.0, "onde : le contre-coup garde sa force (%d)" % _foe_lost(struck))
	_check(_wave_is_down(neighbour) and _push(neighbour) == Vector3.ZERO, "onde : le voisin tombe sans recul (%s)" % _push(neighbour))
	neighbour.set_physics_process(true)
	await _wait(0.5)
	_check(_foe_lost(neighbour) == 0, "onde : le voisin n'est pas blessé (%d)" % _foe_lost(neighbour))
	_check(_flat(neighbour.global_position - Vector3(1.5, 0.0, -1.5)) < 0.05, "onde : le voisin tombe sur place (%s)" % neighbour.global_position)
	_wave_forget_choice()


func _test_wave_walls() -> void:
	var struck: Node3D = await _wave_spawn_duel(1.5)
	var hidden: Node3D = await _wave_add_foe(WARRIOR, Vector3(2.4, 0.0, -1.5))
	var exposed: Node3D = await _wave_add_foe(WARRIOR, Vector3(-2.4, 0.0, -1.5))
	await _wave_add_wall(Vector3(1.2, 1.0, -1.5), Vector3(0.3, 4.0, 4.0))
	await _wave_riposte(struck)
	_check(not _wave_is_down(hidden), "onde : derrière un mur, il ne tombe pas")
	_check(_wave_is_down(exposed), "onde : de l'autre côté, il tombe")
	_wave_forget_choice()


## Le projectile touche le premier ennemi sur sa route : c'est de là que part l'onde.
func _test_wave_where_thrown_back_hit_lands() -> void:
	var attacker: Node3D = await _wave_spawn_duel(10.0)
	var touched: Node3D = await _wave_add_foe(LORD, Vector3(0.0, 0.0, -5.5))
	var neighbour: Node3D = await _wave_add_foe(WARRIOR, Vector3(2.5, 0.0, -5.5))
	_cast(_player, 0)
	_hit_player(15, attacker)
	await _wait_until(func() -> bool: return not _player_projectiles().is_empty(), 1.0)
	_check(_wave_discs().is_empty() and not _wave_is_down(neighbour), "onde : rien avant que le coup renvoyé touche")
	await _wait_until(func() -> bool: return _foe_lost(touched) > 0, 1.0)
	_check(_wave_is_down(touched) and _wave_is_down(neighbour), "onde : le coup renvoyé fait tomber autour de l'ennemi touché")
	_check(not _wave_is_down(attacker) and _foe_lost(neighbour) == 0, "onde : ni l'attaquant trop loin, ni de dégâts au voisin")
	_check(_wave_discs().size() == 1, "onde : la zone apparaît à l'impact (%d)" % _wave_discs().size())
	_wave_forget_choice()


func _test_wave_when_strike_kills() -> void:
	for distance: float in WAVE_DISTANCES:
		var struck: Node3D = await _wave_spawn_duel(distance)
		struck.set(&"loot_drop_chance", 0.0)
		_health(struck).set(&"current_health", 1)
		var neighbour: Node3D = await _wave_add_foe(WARRIOR, Vector3(2.5, 0.0, -distance))
		_cast(_player, 0)
		_hit_player(15, struck)
		await _wait_until(func() -> bool: return struck.get(&"_state") == DEAD, 1.5)
		_check(struck.get(&"_state") == DEAD and _wave_is_down(neighbour), "onde : à %.1f m, elle part même si le contre-coup tue" % distance)
		_wave_forget_choice()


func _test_wave_needs_strike() -> void:
	for has_block: bool in [false, true]:
		var attacker: Node3D = await _wave_spawn_duel(1.5)
		var neighbour: Node3D = await _wave_add_foe(WARRIOR, Vector3(2.0, 0.0, -1.5))
		_cast(_player, 0)
		if has_block:
			_hit_player(15, attacker)
			_health(attacker).set(&"current_health", 0)
		await _wait(0.5)
		_check(not _wave_is_down(neighbour) and _wave_discs().is_empty(), "onde : rien sans contre-coup (attaquant mort entre-temps : %s)" % has_block)
		_wave_forget_choice()


func _test_wave_cooldown() -> void:
	await _wave_spawn_duel(12.0)
	_cast(_player, 0)
	_check(absf(_cooldown(_player, 0) - 8.0) < 0.05, "onde : recharge de 8 s (%.2f)" % _cooldown(_player, 0))
	_wave_forget_choice()


func _test_wave_not_in_base_version() -> void:
	for distance: float in WAVE_DISTANCES:
		var struck: Node3D = await _wave_spawn_duel(distance)
		_wave_forget_choice()
		var neighbour: Node3D = await _wave_add_foe(WARRIOR, Vector3(2.0, 0.0, -distance))
		await _wave_riposte(struck)
		_check(_wave_is_down(struck) and not _wave_is_down(neighbour), "version de départ : à %.1f m, seul l'ennemi riposté tombe" % distance)
		_check(_wave_discs().is_empty(), "version de départ : aucune onde au sol")


# ── Outils ───────────────────────────────────────────────

## Propose toutes les versions du projet, celle de départ en premier, même celles que la SP n'offre plus :
## chacune est vérifiée tant que son code existe.
func _offer_every_version() -> void:
	var versions: Array[SkillData] = []
	for file_name: String in ["riposte_renforcee", "onde_de_choc", "execution", "sentence", "acharnement",
			"coup_bouclier", "percee", "palet", "otage", "lancer_bouclier", "rappel", "harpon", "enclume"]:
		versions.append(load("res://data/skills/skill_%s.tres" % file_name))
	var sp: Resource = _sps.call(&"get_sp", "sp_guerrier")
	sp.set(&"variants", versions)
	# La SP n'a que Palet et Otage sur la touche 2 : le Coup de bouclier simple y revient pour les tests.
	var skills: Array[SkillData] = (sp.get(&"skills") as Array[SkillData]).duplicate()
	skills[1] = load("res://data/skills/skill_coup_bouclier.tres")
	sp.set(&"skills", skills)


## Duel contre un squelette immobile et solide, avec la variante « Onde de choc » choisie.
func _wave_spawn_duel(distance: float) -> Node3D:
	var foe: Node3D = await _spawn_duel(WARRIOR, distance, true)
	_health(foe).set(&"max_health", 1000)
	_health(foe).set(&"current_health", 1000)
	_activate(WARRIOR_SP)
	var sp: Resource = _sps.call(&"get_sp", WARRIOR_SP)
	_sps.call(&"choose_variant", sp, sp.get(&"defense_skill"), "onde_de_choc")
	return foe


func _wave_forget_choice() -> void:
	var no_choice: Dictionary[String, String] = {}
	_sps.call(&"restore_variant_choices", no_choice)


## Bloque un coup de [param attacker], puis attend que le contre-coup le touche.
func _wave_riposte(attacker: Node3D) -> void:
	_cast(_player, 0)
	_hit_player(15, attacker)
	await _wait_until(func() -> bool: return _foe_lost(attacker) > 0, 1.5)


func _wave_add_foe(scene_path: String, at: Vector3) -> Node3D:
	var foe: Node3D = (load(scene_path) as PackedScene).instantiate()
	foe.position = FAR_AWAY
	_world.add_child(foe, true)
	foe.set_physics_process(false)
	foe.global_position = at
	for i: int in 2:
		await physics_frame
	return foe


func _wave_add_wall(at: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	var wall := StaticBody3D.new()
	wall.add_child(shape)
	wall.position = at
	_world.add_child(wall)
	for i: int in 2:
		await physics_frame


func _wave_is_down(foe: Node3D) -> bool:
	return foe.call(&"is_down")


func _wave_discs() -> Array[Node]:
	return _world.get_children().filter(func(node: Node) -> bool:
		return node is MeshInstance3D and (node as MeshInstance3D).mesh is CylinderMesh and not node.is_queued_for_deletion())


## Place un ennemi devant le joueur, sans pause d'impact : elle dépend de l'horloge, pas du jeu.
## [param is_still] : l'ennemi n'attaque pas de lui-même.
func _spawn_duel(scene_path: String, distance: float, is_still: bool = false) -> Node3D:
	# Immobile, il arrive de loin : à portée, il aurait déjà commencé à frapper.
	var foe: Node3D = await _spawn_foe(scene_path, 19.0 if is_still else distance)
	_calm(_player)
	if is_still:
		foe.set_physics_process(false)
		foe.global_position.z = -distance
		for i: int in 2:
			await physics_frame
	return foe


## Fait partir tout de suite la frappe en ligne du Gardien.
func _start_line(boss: Node3D) -> void:
	boss.call(&"_cancel_attack")
	boss.set(&"_next_attack_is_line", true)
	boss.call(&"_start_attack")


func _calm(player: Node) -> void:
	player.get_node("CombatJuice").set(&"enabled", false)


func _player_health() -> Node:
	return _health(_player)


func _hit_player(damage: int, attacker: Node3D) -> void:
	_player_health().call(&"take_damage", damage, attacker)


func _foe_lost(foe: Node) -> int:
	return int(_health(foe).get(&"max_health")) - int(_health(foe).get(&"current_health"))


func _click(point: Vector3) -> void:
	_player.set(&"_pending_click_pos", (_player.get(&"camera") as Camera3D).unproject_position(point))
	_player.set(&"_has_pending_click", true)


func _player_projectiles() -> Array[Node]:
	return _world.find_children("*", "SkillProjectile", true, false)


func _label_texts() -> Array:
	return _world.get_children().filter(func(node: Node) -> bool: return node is Label3D).map(func(label: Label3D) -> String: return label.text)


func _has_shield() -> bool:
	return _player.get_node("HeldShield").call(&"is_shown")
