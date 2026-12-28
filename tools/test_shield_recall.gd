## Vérifie Rappel, la variante du Lancer de bouclier : attente, deuxième pression, retour et barre de compétences.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_shield_recall.gd
extends "res://tools/test_warrior_sp.gd"

const WAITING: int = 1
const RECALL_WORD: String = "Rappeler"
## Rayon du retour, plus celui du corps d'un squelette guerrier.
const RECALL_REACH: float = 1.45


func _run_tests() -> void:
	_suite = "test_shield_recall"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")
	_offer_every_version()

	await _test_waits_where_it_hit()
	await _test_second_press()
	await _test_follows_moving_player()
	await _test_reach()
	await _test_skips_nobody()
	await _test_kills_on_the_way()
	await _test_comes_back_alone()
	await _test_pause()
	await _test_press_during_flight()
	await _test_target_disappears()

	await _test_recall_while_busy()
	await _test_other_skills()
	await _test_recall_after_pierce()
	await _test_launch_press_does_not_recall()
	await _test_buffered_launch()
	await _test_no_second_shield()
	await _test_cooldown_shorter_than_flight()
	await _test_empty_slot()

	await _test_sp_change()
	await _test_sp_change_during_flight()
	await _test_variant_change()
	await _test_player_dies()
	await _test_scene_change()

	await _test_halo()
	await _test_skill_slot()
	await _test_skill_slot_cooldown_over()
	await _test_base_version()
	_save.call(&"reset_save")


# ── Attente ──────────────────────────────────────────────

func _test_waits_where_it_hit() -> void:
	var foe: Node3D = await _spawn_recall_duel()
	var near: Node3D = await _add_foe(LORD, Vector3(3.0, 0.0, -5.0))
	_cast(_player, 3)
	_check(absf(_cooldown(_player, 3) - 10.0) < 0.05, "Rappel : recharge de 10 s (%.2f)" % _cooldown(_player, 3))
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 1.0)
	_check(_foe_lost(foe) == WEAPON and _foe_lost(near) == 0, "il touche la cible sans rebondir (%d, %d)" % [_foe_lost(foe), _foe_lost(near)])
	_check(_push(foe).z < -0.1, "l'aller pousse la cible en arrière (%s)" % _push(foe))
	foe.global_position = Vector3(-4.0, 0.0, -5.0)
	near.global_position = Vector3(0.5, 0.0, -5.0)
	await _wait(0.5)
	var angle: float = _shield().rotation.y
	await _wait(0.1)
	_check(_shield().global_position.distance_to(Vector3(0.0, 1.0, -5.0)) < 0.01, "il attend là où il l'a touchée, sans la suivre (%s)" % _shield().global_position)
	_check(absf(angle_difference(angle, _shield().rotation.y)) > 0.5, "il tourne en attendant")
	_check(_foe_lost(foe) == WEAPON and _foe_lost(near) == 0, "il ne blesse personne en attendant (%d, %d)" % [_foe_lost(foe), _foe_lost(near)])
	_check(_shields().size() == 1 and not _has_shield(), "la main reste vide pendant l'attente")
	_forget_variants()


func _test_comes_back_alone() -> void:
	var foe: Node3D = await _spawn_recall_duel()
	var between: Node3D = await _add_foe(LORD, Vector3(0.0, 0.0, -2.5))
	_cast(_player, 3)
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 1.0)
	await _wait(4.9)
	_check(_shields().size() == 1 and _is_waiting(), "sans deuxième pression, il attend encore à 4,9 s")
	await _wait(0.2)
	_check(not _is_waiting(), "il repart seul après 5 s")
	await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)
	_check([_foe_lost(foe), _foe_lost(between)] == [WEAPON * 2, WEAPON], "revenu seul, il blesse autant (%d, %d)" % [_foe_lost(foe), _foe_lost(between)])
	_check(_has_shield(), "revenu seul, il est repris en main")
	_forget_variants()


func _test_pause() -> void:
	var foe: Node3D = await _spawn_recall_duel()
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	await _wait(2.0)
	paused = true
	await create_timer(6.0).timeout
	await _press(KEY_3)
	paused = false
	await _wait(0.1)
	_check(_is_waiting() and _foe_lost(foe) == WEAPON, "la touche ne le rappelle pas pendant la pause")
	await _wait(2.7)
	_check(_is_waiting(), "la pause arrête l'attente")
	await _wait(0.4)
	_check(not _is_waiting(), "l'attente reprend ensuite où elle en était")
	_forget_variants()


# ── Retour ───────────────────────────────────────────────

func _test_second_press() -> void:
	var foe: Node3D = await _spawn_recall_duel()
	var between: Node3D = await _add_foe(WARRIOR, Vector3(0.0, 0.0, -3.0))
	var grazed: Node3D = await _add_foe(WARRIOR, Vector3(1.2, 0.0, -2.0))
	var aside: Node3D = await _add_foe(WARRIOR, Vector3(-2.5, 0.0, -2.5))
	var behind: Node3D = await _add_foe(WARRIOR, Vector3(0.0, 0.0, -7.5))
	var foes: Array[Node3D] = [foe, between, grazed, aside, behind]
	await _press(KEY_3)
	await _wait_until(_is_waiting, 1.0)
	_check(foes.map(_foe_lost) == [WEAPON, 0, 0, 0, 0], "l'aller ne touche que la cible (%s)" % [foes.map(_foe_lost)])
	await _wait(1.0)
	for each: Node3D in foes:
		each.set(&"_knockback_velocity", Vector3.ZERO)
	var left: float = _cooldown(_player, 3)
	await _press(KEY_3)
	_check(not _is_waiting(), "la deuxième pression le rappelle")
	await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)
	_check(foes.map(_foe_lost) == [WEAPON * 2, WEAPON, WEAPON, 0, 0], "au retour : une fois chacun, cible comprise, pas ceux à côté (%s)" % [foes.map(_foe_lost)])
	_check(_push(between).z > 0.1 and absf(_push(between).x) < 0.01, "il pousse dans le sens de son vol (%s)" % _push(between))
	_check(absf(_push(grazed).x) < 0.01 and absf(_push(grazed).z - 2.0) < 0.01, "même légère poussée pour ceux qu'il frôle (%s)" % _push(grazed))
	_check(not foes.any(_is_down), "il ne fait tomber personne")
	_check(_has_shield(), "il est repris en main")
	_check(_cooldown(_player, 3) < left and _cooldown(_player, 3) > left - 1.0, "rappeler ne touche pas à la recharge (%.2f, puis %.2f)" % [left, _cooldown(_player, 3)])
	await _wait(0.5)
	_check(_shields().is_empty(), "rappeler ne relance pas la compétence")
	_forget_variants()


## Le trajet du retour dépend de la place du joueur au moment du rappel, puis le suit.
func _test_follows_moving_player() -> void:
	var foe: Node3D = await _spawn_recall_duel()
	var first_line: Node3D = await _add_foe(WARRIOR, Vector3(0.0, 0.0, -2.0))
	var new_line: Node3D = await _add_foe(WARRIOR, Vector3(4.0, 0.0, -5.0))
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	_player.global_position = Vector3(8.0, _player.global_position.y, -5.0)
	await _wait(0.1)
	new_line.set(&"_knockback_velocity", Vector3.ZERO)
	await _press(KEY_3)
	await _wait(0.1)
	_player.call(&"move_to", Vector3(8.0, 0.0, 4.0))
	await _wait_until(func() -> bool: return _shields().is_empty(), 2.0)
	_check([foe, first_line, new_line].map(_foe_lost) == [WEAPON * 2, 0, WEAPON], "il revient par où le joueur s'est placé (%s)" % [[foe, first_line, new_line].map(_foe_lost)])
	_check(_push(new_line).x > 0.1, "il pousse vers la nouvelle place du joueur (%s)" % _push(new_line))
	_check(_has_shield() and _player.global_position.z > -5.0, "il retrouve un joueur qui court (%s)" % _player.global_position)
	_forget_variants()


## Le bord des corps compte, à droite comme à gauche.
func _test_reach() -> void:
	await _spawn_recall_duel()
	var inside: Array[Node3D] = [await _add_foe(WARRIOR, Vector3(RECALL_REACH - 0.05, 0.0, -2.0)), await _add_foe(WARRIOR, Vector3(-RECALL_REACH + 0.05, 0.0, -3.0))]
	var outside: Array[Node3D] = [await _add_foe(WARRIOR, Vector3(RECALL_REACH + 0.05, 0.0, -3.2)), await _add_foe(WARRIOR, Vector3(-RECALL_REACH - 0.05, 0.0, -1.8))]
	await _throw_and_recall()
	_check(inside.map(_foe_lost) == [WEAPON, WEAPON], "à moins de 1 m du bord de leur corps, ils sont touchés (%s)" % [inside.map(_foe_lost)])
	_check(outside.map(_foe_lost) == [0, 0], "juste au-delà, ils sont épargnés (%s)" % [outside.map(_foe_lost)])
	_forget_variants()


## Frôlés du bout du bouclier, où qu'ils soient sur la ligne, même quand le jeu ralentit.
func _test_skips_nobody() -> void:
	for ticks: int in [60, 30, 10]:
		await _spawn_recall_duel(5.8)
		var foes: Array[Node3D] = []
		for i: int in 9:
			foes.append(await _add_foe(WARRIOR, Vector3((RECALL_REACH - 0.04) * (1.0 if i % 2 == 0 else -1.0), 0.0, -5.4 + i * 0.57)))
		_cast(_player, 3)
		await _wait_until(_is_waiting, 1.0)
		Engine.physics_ticks_per_second = ticks
		await _press(KEY_3)
		await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)
		Engine.physics_ticks_per_second = 60
		_check(foes.all(func(foe: Node3D) -> bool: return _foe_lost(foe) == WEAPON), "à %d images par seconde, il n'en saute aucun (%s)" % [ticks, foes.map(_foe_lost)])
		_forget_variants()


func _test_kills_on_the_way() -> void:
	var foe: Node3D = await _spawn_recall_duel()
	var weak: Node3D = await _add_foe(WARRIOR, Vector3(0.0, 0.0, -3.5))
	var last: Node3D = await _add_foe(LORD, Vector3(0.0, 0.0, -1.8))
	weak.set(&"loot_drop_chance", 0.0)
	_health(weak).set(&"current_health", 1)
	await _throw_and_recall()
	_check(_is_dead(weak) and _foe_lost(foe) == WEAPON * 2 and _foe_lost(last) == WEAPON, "tuer en chemin ne l'arrête pas (%d, %d)" % [_foe_lost(foe), _foe_lost(last)])
	_forget_variants()


func _test_press_during_flight() -> void:
	var foe: Node3D = await _spawn_recall_duel(5.8)
	await _press(KEY_3)
	await _wait(0.05)
	await _press(KEY_3)
	_check(_foe_lost(foe) == 0 and _shield().global_position.z < -0.5, "la touche est pressée avant qu'il touche")
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 1.0)
	_check(_shield().global_position.z < -5.0, "il va quand même jusqu'à la cible (%s)" % _shield().global_position)
	await _wait(0.1)
	_check(not _is_waiting(), "il repart sans attendre")
	await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)
	_check(_foe_lost(foe) == WEAPON * 2 and _has_shield(), "touché à l'aller, puis au retour (%d)" % _foe_lost(foe))
	_forget_variants()


func _test_target_disappears() -> void:
	for is_killed: bool in [false, true]:
		var foe: Node3D = await _spawn_recall_duel()
		var other: Node3D = await _add_foe(LORD, Vector3(3.0, 0.0, -5.0))
		_cast(_player, 3)
		await _wait(0.05)
		foe.global_position = Vector3(0.0, 0.0, -5.5)
		await _wait(0.05)
		if is_killed:
			foe.set(&"loot_drop_chance", 0.0)
			_health(foe).call(&"take_damage", 99999)
		else:
			foe.free()
		await _wait(0.5)
		_check(_is_waiting() and _shield().global_position.distance_to(Vector3(0.0, 1.0, -5.5)) < 0.01,
			"cible partie en vol (tuée : %s) : il attend à sa dernière place (%s)" % [is_killed, _shield().global_position])
		_check(_foe_lost(other) == 0, "cible partie en vol : il n'en cherche pas d'autre (%d)" % _foe_lost(other))
		await _press(KEY_3)
		await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)
		_check(_has_shield(), "cible partie en vol : il se rappelle quand même")
		_forget_variants()


# ── Touches ──────────────────────────────────────────────

## Garde, élan d'une Exécution, bond et Tourbillon continuent comme si de rien n'était.
func _test_recall_while_busy() -> void:
	for state: int in [GUARDING, CASTING, 4]:
		var foe: Node3D = await _spawn_recall_duel(2.9)
		_cast(_player, 3)
		await _wait_until(_is_waiting, 1.0)
		await _wait(0.6)
		if state == 4:
			foe.global_position.z = -5.9
		_cast(_player, {GUARDING: 0, CASTING: 1, 4: 2}[state])
		await physics_frame
		var anim: String = _anim(_player)
		_check(_player.get(&"_state") == state, "état %d : le geste a commencé" % state)
		await _press(KEY_3)
		_check(not _is_waiting() and _player.get(&"_state") == state and _anim(_player) == anim, "état %d : rappelé sans couper le geste (%s)" % [state, _anim(_player)])
		await _wait(0.5)
		_check(_shields().is_empty(), "état %d : il est revenu" % state)
		await _wait(1.0)
		_check(_shields().is_empty(), "état %d : la touche ne reste pas en mémoire" % state)
		_forget_variants()

	await _spawn_recall_duel()
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	var spin: RefCounted = _skills(_player).call(&"create_action", load("res://data/skills/skill_tourbillon.tres"))
	spin.call(&"execute")
	_skills(_player).set(&"_active", spin)
	await _wait(0.1)
	await _press(KEY_3)
	_check(not _is_waiting() and _player.call(&"is_spinning"), "rappelé pendant un Tourbillon, sans l'arrêter")
	await _wait(0.5)
	_check(_shields().is_empty() and _player.call(&"is_spinning"), "le Tourbillon continue après son retour")
	_forget_variants()


func _test_other_skills() -> void:
	for slot: int in [0, 1, 2]:
		await _spawn_recall_duel(2.9)
		_cast(_player, 3)
		await _wait_until(_is_waiting, 1.0)
		await _wait(0.6)
		await _press([KEY_SPACE, KEY_1, KEY_2][slot])
		_check(_cooldown(_player, slot) > 0.0 and _is_waiting(), "touche %d : utilisable pendant qu'il est dehors, sans le rappeler" % slot)
		_forget_variants()


## Rappel et Percée ensemble : le bouclier traverse des ennemis déjà fragilisés.
func _test_recall_after_pierce() -> void:
	var foe: Node3D = await _spawn_recall_duel(5.0)
	var between: Node3D = await _add_foe(LORD, Vector3(0.0, 0.0, -2.5))
	_choose_variant(2, "percee")
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	await _wait(0.6)
	_cast(_player, 2)
	await _wait_until(func() -> bool: return _player.get(&"_state") != DASHING, 1.0)
	_check([_foe_lost(foe), _foe_lost(between)] == [WEAPON * 2, WEAPON] and _is_waiting(), "la Percée ne rappelle pas le bouclier (%d, %d)" % [_foe_lost(foe), _foe_lost(between)])
	await _press(KEY_3)
	await _wait(0.2)
	_check(_foe_lost(foe) == WEAPON * 2 + roundi(WEAPON * 1.2), "rappelé, il blesse 20 %% de plus un ennemi fragilisé (%d)" % _foe_lost(foe))
	_check(_shields().is_empty() and _has_shield(), "il revient en main derrière le groupe")
	_forget_variants()


func _test_launch_press_does_not_recall() -> void:
	await _spawn_recall_duel()
	var event := InputEventKey.new()
	event.keycode = KEY_3
	event.physical_keycode = KEY_3
	event.pressed = true
	root.push_input(event)
	event.echo = true
	for i: int in 40:
		root.push_input(event)
		await physics_frame
	_check(_is_waiting(), "la touche gardée enfoncée le lance sans le rappeler")
	_forget_variants()


func _test_buffered_launch() -> void:
	await _spawn_recall_duel()
	_cast(_player, 0)
	await _wait(0.9)
	await _press(KEY_3)
	_check(_shields().is_empty(), "pressée pendant la garde, la touche est retenue")
	await _wait_until(func() -> bool: return not _shields().is_empty(), 0.5)
	_check(_shields().size() == 1, "il part à la fin de la garde")
	await _wait(0.8)
	_check(_is_waiting(), "la touche retenue le lance sans le rappeler")
	_forget_variants()


## Recharge finie avant l'heure : la touche rappelle, puis attend que le bouclier soit revenu.
func _test_no_second_shield() -> void:
	var foe: Node3D = await _spawn_recall_duel(5.8)
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	_end_cooldown()
	await _press(KEY_3)
	_check(_shields().size() == 1 and not _is_waiting() and _cooldown(_player, 3) == 0.0, "recharge finie : la touche rappelle, sans relancer")
	await _wait(0.05)
	await _press(KEY_3)
	_check(_shields().size() == 1 and _cooldown(_player, 3) == 0.0, "pas de deuxième bouclier pendant le retour")
	await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)
	_check(_foe_lost(foe) == WEAPON * 2 and _has_shield(), "le retour garde son effet (%d)" % _foe_lost(foe))
	await _wait(0.5)
	_check(_shields().is_empty(), "il ne repart pas tout seul")
	await _press(KEY_3)
	_check(_shields().size() == 1 and absf(_cooldown(_player, 3) - 10.0) < 0.1, "revenu et rechargé, il se relance")

	await _wait_until(_is_waiting, 1.0)
	_end_cooldown()
	_choose_variant(3, "")
	await _press(KEY_3)
	_check(_shields().size() == 1, "revenu à la version de départ, pas de deuxième bouclier avant le retour du premier")
	_forget_variants()


## Au maximum d'Agilité, la recharge dure 6,4 s : elle ne finit avant le retour que si le joueur est parti loin.
func _test_cooldown_shorter_than_flight() -> void:
	await _spawn_recall_duel()
	_state.call(&"restore_progression", 20, 0, {"agility": 57})
	_cast(_player, 3)
	_check(absf(_cooldown(_player, 3) - 6.37) < 0.02, "57 en Agilité : recharge de 6,4 s (%.2f)" % _cooldown(_player, 3))
	await _wait_until(_is_waiting, 1.0)
	_player.global_position.z = 34.0
	await _wait_until(func() -> bool: return not _is_waiting(), 6.0)
	_check(_cooldown(_player, 3) > 0.9, "l'attente finit toujours avant la recharge (%.2f)" % _cooldown(_player, 3))
	var near: Node3D = await _add_foe(LORD, Vector3(0.0, 0.0, 38.0))
	_player.get(&"selection").call(&"select", _health(near))
	await _wait_until(func() -> bool: return _cooldown(_player, 3) == 0.0, 2.0)
	_check(_shields().size() == 1, "joueur parti à 34 m : la recharge finit avant le retour")
	await _press(KEY_3)
	_check(_shields().size() == 1 and _cooldown(_player, 3) == 0.0, "la touche ne lance pas de deuxième bouclier")
	await _wait_until(func() -> bool: return _shields().is_empty(), 2.0)
	await _press(KEY_3)
	_check(_shields().size() == 1, "une fois revenu, il se relance")
	_forget_variants()
	_forget_progression()


## Sans SP, la touche 3 n'a pas de compétence.
func _test_empty_slot() -> void:
	await _spawn_recall_duel()
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	_change_sp("")
	await _press(KEY_3)
	_check(_recall_label().is_empty() and _shields().size() == 1, "sans SP, la touche 3 ne fait rien")
	_forget_variants()


# ── Changements ──────────────────────────────────────────

func _test_sp_change() -> void:
	for sp: String in [MAGE_SP, ""]:
		var foe: Node3D = await _spawn_recall_duel()
		var between: Node3D = await _add_foe(LORD, Vector3(0.0, 0.0, -2.5))
		_cast(_player, 3)
		await _wait_until(_is_waiting, 1.0)
		_change_sp(sp)
		_check(not _is_waiting() and not _has_shield(), "changer de SP (« %s ») le fait revenir aussitôt" % sp)
		await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)
		_check([_foe_lost(foe), _foe_lost(between)] == [WEAPON * 2, WEAPON], "avec les dégâts du lancer (%d, %d)" % [_foe_lost(foe), _foe_lost(between)])
		_check(_has_shield() == sp.is_empty(), "seul un porteur de bouclier le reprend (« %s »)" % sp)
		_forget_variants()


## Il fait demi-tour sans attendre d'avoir touché.
func _test_sp_change_during_flight() -> void:
	var foe: Node3D = await _spawn_recall_duel(5.8)
	var near: Node3D = await _add_foe(LORD, Vector3(0.0, 0.0, -1.5))
	_cast(_player, 3)
	await _wait(0.1)
	_change_sp("")
	await _wait_until(func() -> bool: return _shields().is_empty(), 0.3)
	_check(_shields().is_empty() and _has_shield(), "changer de SP pendant l'aller le fait revenir aussitôt")
	_check(_foe_lost(foe) == 0 and _foe_lost(near) == WEAPON, "il blesse ceux qui sont sur son retour (%d, %d)" % [_foe_lost(foe), _foe_lost(near)])
	_forget_variants()


func _test_variant_change() -> void:
	var foe: Node3D = await _spawn_recall_duel()
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	_choose_execution("sentence")
	_choose_variant(2, "percee")
	await _wait(0.2)
	_check(_is_waiting(), "changer la variante d'une autre compétence ne le rappelle pas")
	_choose_variant(3, "")
	_check(not _is_waiting(), "choisir une autre variante du Lancer le fait revenir aussitôt")
	await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)
	_check(_foe_lost(foe) == WEAPON * 2 and _has_shield(), "avec le même effet (%d)" % _foe_lost(foe))
	_forget_variants()


func _test_player_dies() -> void:
	for is_waiting: bool in [true, false]:
		var foe: Node3D = await _spawn_recall_duel()
		_cast(_player, 3)
		await _wait_until(_is_waiting, 1.0)
		if not is_waiting:
			await _press(KEY_3)
		var before: int = _foe_lost(foe)
		# Sans trigger_death(), qui chargerait le village.
		_state.set(&"is_dead", true)
		_player.call(&"_on_player_died")
		await _press(KEY_3)
		await _wait(0.1)
		_check(_shields().is_empty() and _foe_lost(foe) == before, "mourir l'arrête, en attente (%s) ou au retour (%d)" % [is_waiting, _foe_lost(foe)])
		_check(_recall_label().is_empty(), "mort : plus rien à rappeler")
		_state.set(&"is_dead", false)
		_forget_variants()


func _test_scene_change() -> void:
	await _spawn_recall_duel()
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	var player: Node3D = await _spawn_player()
	_check(_shields().is_empty() and player != _player, "un changement de scène l'arrête")
	_activate(WARRIOR_SP)
	_sps.call(&"deactivate_sp")
	_forget_variants()
	var listeners: Array = (_sps.get_signal_connection_list(&"variants_changed") + _sps.get_signal_connection_list(&"sp_toggled")).filter(
		func(connection: Dictionary) -> bool: return (connection["callable"] as Callable).get_object() is Node3D)
	_check(listeners.is_empty(), "il n'écoute plus les SP une fois parti (%s)" % [listeners])


# ── Lisibilité ───────────────────────────────────────────

func _test_halo() -> void:
	await _spawn_recall_duel()
	_cast(_player, 3)
	await physics_frame
	_check(_halo_scale() == 1.0, "le halo ne change pas pendant l'aller")
	await _wait_until(_is_waiting, 1.0)
	var calm: float = await _halo_beats(3.0)
	await _wait(0.5)
	var hurried: float = await _halo_beats(1.0)
	_check(calm > 0.5 and hurried > calm * 1.5, "le halo bat en attendant, plus vite à la fin (%.1f, puis %.1f par seconde)" % [calm, hurried])
	await _press(KEY_3)
	await physics_frame
	_check(_shields().is_empty() or _halo_scale() == 1.0, "le halo reprend sa taille au retour")
	_forget_variants()


func _test_skill_slot() -> void:
	await _spawn_recall_duel()
	var hud: Node = await _add_hud()
	var slot: PanelContainer = _slot(hud, 3)
	var sizes: Array[Vector2] = [slot.size]
	_check(_slot_text(slot) == ["Rappel", "3", ""], "avant : la case habituelle (%s)" % [_slot_text(slot)])
	var normal_color: Color = _name_color(slot)
	_cast(_player, 3)
	await process_frame
	sizes.append(slot.size)
	_check(_slot_text(slot) == [RECALL_WORD, "3", ""], "lancé : la case propose de le rappeler (%s)" % [_slot_text(slot)])
	_check(slot.modulate == Color.WHITE, "la case n'est pas éteinte (%s)" % slot.modulate)
	var gold: Color = _name_color(slot)
	_check(gold != normal_color and gold.r > 0.9 and gold.g > 0.7 and gold.b < 0.6, "le mot est doré (%s)" % gold)
	var word: Label = slot.get_node("VBox/NameLabel")
	_check(word.get_minimum_size().x <= slot.size.x - 12.0, "le mot tient dans la case (%.0f pour %.0f)" % [word.get_minimum_size().x, slot.size.x])
	_check(_slot_text(_slot(hud, 2)) == ["Coup de bouclier", "2", ""], "les autres cases ne changent pas (%s)" % [_slot_text(_slot(hud, 2))])
	await _wait_until(_is_waiting, 1.0)
	await _wait(1.0)
	await process_frame
	_check(_slot_text(slot) == [RECALL_WORD, "3", ""], "la case le propose encore pendant l'attente (%s)" % [_slot_text(slot)])
	await _press(KEY_3)
	await process_frame
	sizes.append(slot.size)
	_check(_slot_text(slot)[0] == "Rappel" and not (_slot_text(slot)[2] as String).is_empty() and _slot_text(slot)[1] == "", "rappelé : la recharge s'affiche (%s)" % [_slot_text(slot)])
	_check(slot.modulate.a < 0.7 and _name_color(slot) == normal_color, "rappelé : la case reprend son aspect normal")
	_check(sizes.count(sizes[0]) == sizes.size(), "la case garde sa taille (%s)" % [sizes])

	# La touche retenue pendant l'aller : plus rien à presser.
	_end_cooldown()
	await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)
	await _press(KEY_3)
	await _press(KEY_3)
	await process_frame
	_check(_slot_text(slot)[0] == "Rappel", "rappelé pendant l'aller : la case montre déjà la recharge (%s)" % [_slot_text(slot)])
	hud.queue_free()
	_forget_variants()


## La recharge finie pendant l'attente ne se voit qu'après le rappel.
func _test_skill_slot_cooldown_over() -> void:
	await _spawn_recall_duel()
	var hud: Node = await _add_hud()
	var slot: PanelContainer = _slot(hud, 3)
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	_end_cooldown()
	await process_frame
	_check(_slot_text(slot) == [RECALL_WORD, "3", ""], "rechargée pendant l'attente, la case propose encore de le rappeler (%s)" % [_slot_text(slot)])
	await _press(KEY_3)
	await _wait(0.5)
	_check(_slot_text(slot) == ["Rappel", "3", ""] and slot.modulate == Color.WHITE and slot.scale == Vector2.ONE, "puis elle est prête (%s, %s)" % [_slot_text(slot), slot.modulate])
	hud.queue_free()
	_forget_variants()


func _test_base_version() -> void:
	var foe: Node3D = await _spawn_warrior_duel(LORD, 5.0, true)
	var other: Node3D = await _add_foe(LORD, Vector3(3.0, 0.0, -5.0))
	var between: Node3D = await _add_foe(LORD, Vector3(-9.0, 0.0, 0.0))
	var hud: Node = await _add_hud()
	_player.get(&"selection").call(&"select", _health(foe))
	await _press(KEY_3)
	await _wait(0.1)
	await _press(KEY_3)
	await process_frame
	_check(_slot_text(_slot(hud, 3))[0] == "Lancer de bouclier" and _recall_label().is_empty(), "version de départ : rien à rappeler (%s)" % [_slot_text(_slot(hud, 3))])
	await _wait_until(func() -> bool: return _foe_lost(other) > 0, 1.0)
	between.global_position = Vector3(1.5, 0.0, -2.5)
	await _wait_until(func() -> bool: return _shields().is_empty(), 2.0)
	_check([_foe_lost(foe), _foe_lost(other)] == [WEAPON, WEAPON], "version de départ : elle rebondit et ne blesse pas deux fois (%d, %d)" % [_foe_lost(foe), _foe_lost(other)])
	hud.queue_free()


# ── Outils ───────────────────────────────────────────────

## Ennemi immobile déjà visé, avec Rappel à la place du Lancer de bouclier.
func _spawn_recall_duel(distance: float = 5.0) -> Node3D:
	var foe: Node3D = await _spawn_warrior_duel(LORD, distance, true)
	_choose_variant(3, "rappel")
	_player.get(&"selection").call(&"select", _health(foe))
	return foe


func _throw_and_recall() -> void:
	_cast(_player, 3)
	await _wait_until(_is_waiting, 1.0)
	await _press(KEY_3)
	await _wait_until(func() -> bool: return _shields().is_empty(), 1.0)


func _change_sp(sp: String) -> void:
	if sp.is_empty():
		_sps.call(&"deactivate_sp")
	else:
		_activate(sp)


func _shield() -> Node3D:
	return _shields()[0]


func _is_waiting() -> bool:
	return _shields().size() == 1 and _shield().get(&"_state") == WAITING and _shield().get(&"_wait_left") > 0.0


func _end_cooldown() -> void:
	(_skills(_player).get(&"_cooldowns") as Dictionary).clear()


func _recall_label() -> String:
	return _skills(_player).call(&"get_second_press_label", 3)


func _halo_scale() -> float:
	return (_shield().get(&"_halo") as Node3D).scale.x


## Battements du halo par seconde.
func _halo_beats(seconds: float) -> float:
	var beats: int = 0
	var previous: float = _halo_scale()
	var was_growing: bool = false
	for i: int in roundi(seconds * 60.0):
		await physics_frame
		var is_growing: bool = _halo_scale() > previous
		if was_growing and not is_growing:
			beats += 1
		was_growing = is_growing
		previous = _halo_scale()
	return beats / seconds


func _add_hud() -> Node:
	var hud: Node = (load(HUD_SCENE) as PackedScene).instantiate()
	_world.add_child(hud)
	for i: int in 3:
		await process_frame
	return hud


func _slot(hud: Node, index: int) -> PanelContainer:
	return hud.get_node("RootControl/SkillBar").get_child(index)


## Ce qui se lit dans la case : nom, touche et temps restant, vides s'ils sont cachés.
func _slot_text(slot: Node) -> Array:
	return ["VBox/NameLabel", "VBox/KeyLabel", "CooldownLabel"].map(func(path: String) -> String:
		var label: Label = slot.get_node(path)
		return label.text if label.visible and label.self_modulate.a > 0.0 else "")


func _name_color(slot: Node) -> Color:
	var label: Label = slot.get_node("VBox/NameLabel")
	return label.get_theme_color(&"font_color") * label.self_modulate
