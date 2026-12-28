## Vérifie la sélection : clics, touche A, attaque automatique à l'arrêt, compétences et barres du HUD.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_selection.gd
extends "res://tools/test_warrior_sp.gd"

const MOVING: int = 1
const CHASING: int = 2
const NAMES: Dictionary = {MUSHNUB: "Shroom", BRUTE: "Orc", WARRIOR: "Squelette guerrier", MAGE: "Squelette mage"}
const ASSASSIN_SP: String = "sp_assassin"


func _run_tests() -> void:
	_suite = "test_selection"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")

	await _test_first_click_only_selects()
	await _test_second_click_attacks()
	await _test_first_click_while_walking()
	await _test_first_click_on_other_enemy()
	await _test_first_click_during_skills()
	await _test_ground_click_keeps_selection()
	await _test_ground_click_beats_held_attack()
	await _test_attack_key()
	await _test_attack_key_while_guarding()
	await _test_selection_ends()

	await _test_no_automatic_chase()
	await _test_steps_in()
	await _test_stays_out_of_danger()
	await _test_no_step_through_wall()
	await _test_fights_back(MUSHNUB)
	await _test_fights_back(BRUTE)
	await _test_fights_back(WARRIOR)
	await _test_does_not_follow_pushed_enemy()

	await _test_skills_prefer_selection()
	await _test_skill_on_other_enemy()
	await _test_mark_keeps_selection()
	await _test_riposte_keeps_selection()
	await _test_riposte_selects_without_selection()
	await _test_deselect_during_execution()

	await _test_ring()
	await _test_target_panel()
	await _test_cross_click()
	await _test_boss_panel()
	await _test_both_panels()
	_save.call(&"reset_save")


# ── Sélection ────────────────────────────────────────────

## Même à portée d'épée : l'attaque automatique attend un premier ordre d'attaque.
func _test_first_click_only_selects() -> void:
	for distance: float in [6.0, 2.2, 1.4]:
		var foe: Node3D = await _spawn_duel(BRUTE, distance, true)
		_check(_selected() == null, "rien n'est sélectionné au départ")
		_click_foe(foe)
		await _wait(1.0)
		_check(_selected() == foe, "à %.1f m, le premier clic sélectionne" % distance)
		_check(_player.get(&"_state") == IDLE and _flat(_player.global_position) < 0.05 and _foe_lost(foe) == 0,
			"à %.1f m, le premier clic n'attaque pas" % distance)


func _test_second_click_attacks() -> void:
	for uses_key: bool in [false, true]:
		var foe: Node3D = await _spawn_duel(BRUTE, 6.0, true)
		_click_foe(foe)
		await _wait(0.1)
		if uses_key:
			_press(KEY_A)
		else:
			_click_foe(foe)
		await _wait(0.1)
		_check(_player.get(&"_state") == CHASING, "l'ordre d'attaque lance la poursuite (touche A : %s)" % uses_key)
		await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 3.0)
		_check(_foe_lost(foe) > 0, "et l'ennemi est frappé (touche A : %s)" % uses_key)


func _test_first_click_while_walking() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 6.0, true)
	_click(Vector3(6.0, 0.0, 0.0))
	await _wait(0.3)
	_click_foe(foe)
	await _wait(1.5)
	_check(_selected() == foe and _flat(_player.global_position - Vector3(6.0, 0.0, 0.0)) < 0.3,
		"sélectionner en marchant n'arrête pas le joueur (%s)" % _player.global_position)


func _test_first_click_on_other_enemy() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 1.4, true)
	var other: Node3D = await _add_foe(MUSHNUB, Vector3(1.4, 0.0, 0.0))
	_select(foe)
	await _wait_until(func() -> bool: return _player.get(&"_is_attack_in_progress"), 1.0)
	_click_foe(other)
	await _wait(0.1)
	var lost: int = _foe_lost(foe)
	_check(_selected() == other and _player.get(&"_state") == IDLE and _anim(_player) == "Idle_A",
		"un clic sur un autre ennemi le sélectionne et arrête l'attaque en cours (%s)" % _anim(_player))
	await _wait(1.0)
	_check(_foe_lost(foe) == lost and _foe_lost(other) == 0, "aucun des deux n'est attaqué")
	_click_foe(foe)
	await _wait(1.0)
	_check(_selected() == foe and _foe_lost(foe) == lost, "revenir au premier ne relance pas l'attaque")


func _test_first_click_during_skills() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 6.0, true)
	_cast(_player, 0)
	await _wait(0.2)
	_click_foe(foe)
	await _wait(1.3)
	_check(_selected() == foe and _player.get(&"_state") == IDLE, "pendant la garde, le premier clic sélectionne seulement")

	foe = await _spawn_duel(BRUTE, 6.0, true)
	_cast(_player, 2)
	await _wait(0.2)
	_click_foe(foe)
	await _wait(0.3)
	_check(_selected() == foe and _player.call(&"is_spinning") and _flat(_player.global_position) < 0.05,
		"pendant le Tourbillon aussi, sans l'arrêter")
	_click_foe(foe)
	await _wait(0.4)
	_check(_player.global_position.z < -0.5 and _player.call(&"is_spinning"), "le deuxième clic y dirige le Tourbillon")


func _test_ground_click_keeps_selection() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 1.4, true)
	_select(foe)
	await _wait(0.5)
	_click(Vector3(6.0, 0.0, 0.0))
	await _wait(0.1)
	_check(_selected() == foe and _player.get(&"current_target") == null and _player.get(&"_state") == MOVING,
		"un clic au sol déplace et garde la sélection")
	await _wait(2.0)
	_check(_flat(_player.global_position - Vector3(6.0, 0.0, 0.0)) < 0.3 and _player.get(&"_state") == IDLE,
		"arrivé loin de l'ennemi, il y reste (%s)" % _player.global_position)


## Le coup retenu pendant la recharge de l'épée ne ramène pas le joueur vers l'ennemi.
func _test_ground_click_beats_held_attack() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 1.4, true)
	_select(foe)
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 1.0)
	await _wait_until(func() -> bool: return _player.get_node("WeaponManager").call(&"get_cooldown_remaining") < 0.1, 1.5)
	_click(foe.global_position + Vector3.UP)
	await physics_frame
	await physics_frame
	_click(Vector3(6.0, 0.0, 0.0))
	await _wait(1.5)
	_check(_flat(_player.global_position - Vector3(6.0, 0.0, 0.0)) < 0.3, "le clic au sol l'emporte sur le coup retenu (%s)" % _player.global_position)


func _test_attack_key() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 7.0, true)
	_press(KEY_A)
	await _wait(0.2)
	_check(_player.get(&"_state") == IDLE, "sans sélection, la touche A ne fait rien")
	_select(foe)
	await _wait(0.1)
	_click(Vector3(0.0, 0.0, 3.0))
	await _wait(1.2)
	_check(_player.get(&"_state") == IDLE and _foe_lost(foe) == 0, "le joueur attend sans poursuivre")
	_press(KEY_A)
	await _wait(0.1)
	_check(_player.get(&"_state") == CHASING, "la touche A repart à l'attaque")
	await _wait_until(func() -> bool: return _foe_lost(foe) > 0, 3.0)
	_check(_foe_lost(foe) > 0, "et l'ennemi est frappé")


func _test_attack_key_while_guarding() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 6.0, true)
	_select(foe)
	_player.call(&"stop")
	_cast(_player, 0)
	await _wait(0.2)
	_press(KEY_A)
	await _wait(0.2)
	_check(_player.get(&"_state") == GUARDING, "la touche A ne casse pas la garde")
	await _wait(1.0)
	_check(_player.get(&"current_target") == foe, "elle est retenue pour la fin de la garde")


func _test_selection_ends() -> void:
	for how: String in ["mort", "suppression", "croix", "téléportation"]:
		var foe: Node3D = await _spawn_duel(BRUTE, 6.0, true)
		_select(foe)
		await _wait(0.1)
		_check(_selected() == foe, "%s : sélectionné avant" % how)
		match how:
			"mort":
				_health(foe).call(&"take_damage", 9999, _player)
			"suppression":
				foe.free()
			"croix":
				_player.call(&"clear_selection")
			"téléportation":
				_player.call(&"reset_transient_state")
		_check(_selected() == null, "%s : la sélection s'arrête" % how)
		await _wait(0.3)
		_check(_player.get(&"_state") == IDLE and _player.get(&"current_target") == null, "%s : le joueur s'arrête" % how)


# ── Attaque automatique ──────────────────────────────────

func _test_no_automatic_chase() -> void:
	for distance: float in [2.7, 5.0]:
		var foe: Node3D = await _spawn_duel(BRUTE, distance, true)
		_hold_selection(foe)
		await _wait(1.0)
		_check(_player.get(&"_state") == IDLE and _flat(_player.global_position) < 0.6 and _foe_lost(foe) == 0,
			"à %.1f m, le joueur reste sur place" % distance)


func _test_steps_in() -> void:
	for distance: float in [1.4, 2.3]:
		var foe: Node3D = await _spawn_duel(BRUTE, distance, true)
		_hold_selection(foe)
		await _wait(1.0)
		_check(_foe_lost(foe) > 0, "à %.1f m, le joueur attaque tout seul" % distance)
		_check(_player.global_position.z > -(distance - 1.3), "et ne fait que le pas utile (%.2f)" % _player.global_position.z)


func _test_stays_out_of_danger() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 2.4, true)
	foe.set(&"_is_winding_up", true)
	_hold_selection(foe)
	await _wait(0.6)
	_check(_foe_lost(foe) == 0 and _player.get(&"_state") == IDLE, "pas de pas vers un ennemi qui prépare son attaque")
	foe.set(&"_is_winding_up", false)
	await _wait(0.8)
	_check(_foe_lost(foe) > 0, "il attaque dès que l'attaque annoncée est passée")


## Tout près, mais hors du sol navigable, comme derrière un mur.
func _test_no_step_through_wall() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 6.0, true)
	_player.global_position = Vector3(19.5, 1.0, 0.0)
	foe.global_position = Vector3(21.9, 0.0, 0.0)
	_hold_selection(foe)
	var chases: int = 0
	for i: int in 30:
		await physics_frame
		chases += 1 if _player.get(&"_state") != IDLE else 0
	_check(chases == 0 and _selected() == foe, "pas de pas vers un ennemi derrière un mur (%d)" % chases)


## Un ennemi qui revient vers le joueur arrêté s'arrête hors de portée d'épée : le joueur doit répondre.
func _test_fights_back(scene_path: String) -> void:
	var foe: Node3D = await _spawn_duel(scene_path, 4.5)
	_health(foe).set(&"max_health", 100000)
	_health(foe).set(&"current_health", 100000)
	_player_health().set(&"is_invulnerable", true)
	_hold_selection(foe)
	await _wait(8.0)
	_check(_foe_lost(foe) >= 50, "%s : le joueur arrêté rend les coups (%d)" % [foe.name, _foe_lost(foe)])


func _test_does_not_follow_pushed_enemy() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 1.4, true)
	_hold_selection(foe)
	await _wait(0.6)
	_check(_foe_lost(foe) > 0, "attaque automatique lancée")
	await _wait_until(func() -> bool: return not _player.get(&"_is_attack_in_progress"), 1.0)
	foe.global_position.z = -5.0
	await _wait(1.0)
	_check(_flat(_player.global_position) < 0.6 and _player.get(&"_state") == IDLE and _selected() == foe,
		"un ennemi repoussé n'est pas suivi, mais reste sélectionné")

	foe.global_position.z = -1.4
	_select(foe)
	await _wait(0.6)
	foe.global_position.z = -5.0
	await _wait(1.5)
	_check(_player.global_position.z < -2.0, "après un clic, il est poursuivi (%.2f)" % _player.global_position.z)


# ── Compétences ──────────────────────────────────────────

func _test_skills_prefer_selection() -> void:
	var foe: Node3D = await _spawn_warrior_duel(BRUTE, 2.6, true)
	var other: Node3D = await _add_foe(BRUTE, Vector3(2.5, 0.0, 0.0))
	_hold_selection(foe)
	_aim(_player, other.global_position + Vector3.UP)
	await physics_frame
	_check(_find_target(3.0) == _health(foe), "l'ennemi sélectionné passe avant celui sous le curseur")
	foe.global_position.z = -7.0
	await _wait(0.1)
	_check(_find_target(3.0) == _health(other), "sélection trop loin : celui sous le curseur")
	_player.call(&"clear_selection")
	_check(_find_target(3.0) == _health(other), "sans sélection : celui sous le curseur")
	_aim(_player, Vector3(-6.0, 0.0, 6.0))
	await physics_frame
	_check(_find_target(3.0) == null, "sans sélection ni ennemi sous le curseur : rien")


func _test_skill_on_other_enemy() -> void:
	var foe: Node3D = await _spawn_warrior_duel(BRUTE, 9.0, true)
	var other: Node3D = await _add_foe(GUARDIAN, Vector3(2.5, 0.0, 0.0))
	_hold_selection(foe)
	_aim(_player, other.global_position + Vector3.UP)
	await physics_frame
	_cast(_player, 2)
	_check(_selected() == other, "un coup de bouclier de la SP sur un autre ennemi le sélectionne")
	await _wait(1.2)
	_check(_foe_lost(other) > 0 and _player.get(&"current_target") == other, "et le joueur continue de l'attaquer")


func _test_mark_keeps_selection() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 12.0, true)
	_activate(ASSASSIN_SP)
	var other: Node3D = await _add_foe(BRUTE, Vector3(4.0, 0.0, 0.0))
	_hold_selection(foe)
	_aim(_player, other.global_position + Vector3.UP)
	await physics_frame
	_cast(_player, 2)
	_check(_health(other).call(&"is_marked") and _selected() == foe, "la Marque ne change pas la sélection")


func _test_riposte_keeps_selection() -> void:
	var foe: Node3D = await _spawn_warrior_duel(GUARDIAN, 2.2, true)
	var other: Node3D = await _add_foe(GUARDIAN, Vector3(2.0, 0.0, 0.0))
	_hold_selection(foe)
	await physics_frame
	_cast(_player, 0)
	_hit_player(38, other)
	await _wait(0.5)
	_check(_foe_lost(other) > 0 and _selected() == foe, "la Riposte frappe l'attaquant et garde la sélection")
	await _wait(1.2)
	_check(_foe_lost(foe) > 0 and _player.get(&"current_target") == foe, "puis l'attaque reprend sur l'ennemi sélectionné")


func _test_riposte_selects_without_selection() -> void:
	var foe: Node3D = await _spawn_duel(GUARDIAN, 1.4, true)
	_cast(_player, 0)
	_hit_player(38, foe)
	await _wait(0.5)
	_check(_selected() == foe, "sans sélection, l'ennemi riposté est sélectionné")


func _test_deselect_during_execution() -> void:
	var foe: Node3D = await _spawn_warrior_duel(GUARDIAN, 2.0, true)
	_select(foe)
	_cast(_player, 1)
	await _wait(0.2)
	_player.call(&"clear_selection")
	await _wait(1.0)
	_check(_foe_lost(foe) > 0, "la croix n'annule pas l'Exécution en cours")
	_check(_selected() == null and _player.get(&"_state") == IDLE, "et l'ennemi n'est pas sélectionné à nouveau")


# ── Affichage ────────────────────────────────────────────

func _test_ring() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 6.0, true)
	_select(foe)
	await _wait(0.1)
	_check(_selection_rings() == 1, "un anneau sous l'ennemi sélectionné")
	var other: Node3D = await _add_foe(MUSHNUB, Vector3(5.0, 0.0, 0.0))
	_select(other)
	await _wait(0.1)
	_check(_selection_rings() == 1 and other.find_children("*", "SelectionRing", true, false).size() == 1, "l'anneau suit la sélection")
	_player.call(&"clear_selection")
	await _wait(0.1)
	_check(_selection_rings() == 0, "plus d'anneau sans sélection")


func _test_target_panel() -> void:
	for scene_path: String in NAMES:
		var foe: Node3D = await _spawn_duel(scene_path, 6.0, true)
		var hud: Node = await _spawn_hud_here()
		_check(not _panel(hud, "TargetPanel").visible, "pas de barre sans sélection")
		_select(foe)
		_health(foe).call(&"take_damage", 10, _player)
		var maximum: int = _health(foe).get(&"max_health")
		_check(_panel(hud, "TargetPanel").visible and _text(hud, "TargetPanel/VBox/NameLabel") == NAMES[scene_path],
			"la barre nomme l'ennemi (%s)" % _text(hud, "TargetPanel/VBox/NameLabel"))
		_check(_text(hud, "TargetPanel/VBox/HealthBar/HPLabel") == "%d / %d" % [maximum - 10, maximum],
			"la barre suit ses PV (%s)" % _text(hud, "TargetPanel/VBox/HealthBar/HPLabel"))
		_health(foe).call(&"take_damage", 9999, _player)
		_check(not _panel(hud, "TargetPanel").visible, "la barre disparaît à sa mort")


## Un vrai clic sur la croix : il désélectionne sans déplacer le joueur, et Espace ne l'actionne pas.
func _test_cross_click() -> void:
	var foe: Node3D = await _spawn_duel(BRUTE, 6.0, true)
	var hud: Node = await _spawn_hud_here()
	_hold_selection(foe)
	for i: int in 3:
		await process_frame
	var button: Button = _panel(hud, "TargetPanel").get_node("DeselectButton")
	_check(button.focus_mode == Control.FOCUS_NONE, "la croix ne prend pas la touche Espace")
	var start: Vector3 = _player.global_position
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = is_down
		event.position = root.get_final_transform() * button.get_global_rect().get_center()
		event.global_position = event.position
		root.push_input(event)
		await process_frame
	_check(_selected() == null, "un clic sur la croix désélectionne")
	await _wait(0.5)
	_check(_flat(_player.global_position - start) < 0.05, "et ne déplace pas le joueur")


func _test_boss_panel() -> void:
	var boss: Node3D = await _spawn_duel(GUARDIAN, 15.0, true)
	var hud: Node = await _spawn_hud_here()
	_hold_selection(boss)
	_check(_panel(hud, "BossPanel").visible and not _panel(hud, "TargetPanel").visible, "un boss sélectionné montre sa grande barre")
	_check((_panel(hud, "BossPanel").get_node("DeselectButton") as Button).visible, "avec la croix")
	(_panel(hud, "BossPanel").get_node("DeselectButton") as Button).pressed.emit()
	_check(_selected() == null and not _panel(hud, "BossPanel").visible, "hors combat, la croix retire la barre")

	boss.call(&"_lock_target", _player)
	_hold_selection(boss)
	(_panel(hud, "BossPanel").get_node("DeselectButton") as Button).pressed.emit()
	_check(_panel(hud, "BossPanel").visible and not (_panel(hud, "BossPanel").get_node("DeselectButton") as Button).visible,
		"en combat, la barre du boss reste, sans la croix")


func _test_both_panels() -> void:
	var boss: Node3D = await _spawn_duel(GUARDIAN, 8.0, true)
	var other: Node3D = await _add_foe(BRUTE, Vector3(5.0, 0.0, 0.0))
	var hud: Node = await _spawn_hud_here()
	boss.call(&"_lock_target", _player)
	_hold_selection(other)
	for i: int in 3:
		await process_frame
	var top: Rect2 = _panel(hud, "BossPanel").get_global_rect()
	var bottom: Rect2 = _panel(hud, "TargetPanel").get_global_rect()
	_check(_panel(hud, "TargetPanel").visible and bottom.position.y >= top.end.y, "les deux barres s'empilent (%s, %s)" % [top, bottom])


# ── Outils ───────────────────────────────────────────────

func _select(foe: Node3D) -> void:
	_player.call(&"set_target", foe, _health(foe))


## Sélectionne sans poursuivre, comme après un clic au sol.
func _hold_selection(foe: Node3D) -> void:
	_select(foe)
	_player.call(&"stop")


func _click_foe(foe: Node3D) -> void:
	_click(foe.global_position + Vector3(0.0, 0.8, 0.0))


func _selected() -> Node3D:
	var health: Node = _player.call(&"get_selected_health")
	return health.get_parent() if health != null else null


func _find_target(max_range: float) -> Node:
	return _skills(_player).call(&"find_target", max_range)


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)


func _selection_rings() -> int:
	return _world.find_children("*", "SelectionRing", true, false).size()


## HUD du monde de test, retiré avec lui.
func _spawn_hud_here() -> Node:
	var hud: Node = (load("res://ui/hud.tscn") as PackedScene).instantiate()
	_world.add_child(hud)
	for i: int in 2:
		await process_frame
	return hud


func _panel(hud: Node, panel_name: String) -> Control:
	return hud.get_node("RootControl/TopBars/" + panel_name)


func _text(hud: Node, path: String) -> String:
	return (hud.get_node("RootControl/TopBars/" + path) as Label).text


## Place le curseur au-dessus d'un point du monde.
func _aim(player: Node3D, point: Vector3) -> void:
	var event := InputEventMouseMotion.new()
	# Sans affichage, la fenêtre et l'image n'ont pas la même taille.
	event.position = root.get_final_transform() * (player.get(&"camera") as Camera3D).unproject_position(point)
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()
