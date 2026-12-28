## Vérifie les compétences du Guerrier et du Mage, et les règles communes à toutes.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_skills.gd
extends "res://tools/test_assassin.gd"

const WARRIOR: String = "sp_guerrier"
## Sans SP : Charge et Tourbillon.
const BASE_CLASS: String = ""
const MAGE: String = "sp_mage"
const FAR_ENEMY_HP: int = 100000
const SPIN_ANIM: String = "Melee_2H_Attack_Spinning"

## Emplacement et recharge de chaque compétence lancée, dans l'ordre.
var _used: Array[Array] = []


func _run_tests() -> void:
	_suite = "test_skills"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")

	await _test_whirlwind_rhythm()
	await _test_whirlwind_knockback()
	await _test_whirlwind_only_hits_inside()
	await _test_whirlwind_follows_clicks()
	await _test_whirlwind_leaves_body_straight()
	await _test_whirlwind_crosses_group()
	await _test_whirlwind_ends_inside_enemy()
	await _test_whirlwind_replaces_sword()
	await _test_whirlwind_kills_target()
	await _test_whirlwind_blocks_skills()
	await _test_riposte_stops_whirlwind()
	await _test_whirlwind_does_not_protect()
	await _test_whirlwind_interrupted()
	await _test_whirlwind_pause_and_sp_change()
	await _test_charge_distance()
	await _test_charge_hits_once()
	await _test_charge_blocks_actions()
	await _test_charge_forgets_click()
	await _test_death_stops_charge()
	await _test_arcane_hits_first_enemy()
	await _test_arcane_follows_cursor()
	await _test_transfer_distance()
	await _test_transfer_damage()
	await _test_transfer_stays_on_ground()
	await _test_base_skills_without_sp()
	await _test_base_shield_bash()
	await _test_sp_replaces_base_skills()
	await _test_skill_keys()
	await _test_agility_shortens_cooldowns()
	await _test_skill_bar()
	await _test_no_skill_while_dead()
	await _test_cooldown_blocks_and_ends()
	await _test_cooldown_survives_sp_change()
	await _test_skill_cancels_attack()
	_save.call(&"reset_save")


# ── Tourbillon ───────────────────────────────────────────

func _test_whirlwind_rhythm() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var front: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -2.0))
	var back: Node3D = await _place_enemy(player, Vector3(1.5, 1.0, 1.5))
	var far: Node3D = await _place_enemy(player, Vector3(4.0, 1.0, 0.0))
	_cast(player, 2)
	_check(_used == [[2, 6.0]] and _cooldown(player, 2) == 6.0, "recharge du Tourbillon : 6 s (%s)" % [_used])
	_check(_lost(front) == 0, "le premier coup laisse voir le geste")
	# 58 × 0,6 par coup
	for step: Array in [[0.3, 1], [0.4, 2], [0.4, 3], [0.4, 4], [0.4, 5]]:
		await _wait(step[0])
		_check(_lost(front) == 35 * step[1] and _lost(back) == 35 * step[1],
			"Tourbillon : %d coup(s) (%d, %d)" % [step[1], _lost(front), _lost(back)])
	_check(_is_spinning(player) and _anim(player) == SPIN_ANIM, "il tourne encore à 1,9 s (%s)" % _anim(player))
	await _wait(0.2)
	_check(not _is_spinning(player), "il s'arrête après 2 s")
	await _wait(1.0)
	_check(_lost(front) == 175 and _lost(back) == 175, "cinq coups en tout (%d, %d)" % [_lost(front), _lost(back)])
	_check(_lost(far) == 0, "le Tourbillon s'arrête à 2,5 m")
	_check(_anim(player) == "Idle_A" and _trails(player) == 0, "retour au repos après le Tourbillon (%s)" % _anim(player))


func _test_whirlwind_knockback() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var right: Node3D = await _place_enemy(player, Vector3(2.0, 1.0, 0.0))
	var left: Node3D = await _place_enemy(player, Vector3(-2.0, 1.0, 0.0))
	_cast(player, 2)
	await _wait(0.3)
	var light: float = _knockback(right).x
	_check(light > 0.5 and light < 4.0 and _knockback(left).x < -0.5, "recul léger vers l'extérieur (%s, %s)" % [_knockback(right), _knockback(left)])
	for enemy: Node3D in [right, left]:
		enemy.set(&"_knockback_velocity", Vector3.ZERO)
	await _wait(1.6)
	_check(_knockback(right).x > 8.0 and _knockback(left).x < -8.0, "fort recul au dernier coup (%s, %s)" % [_knockback(right), _knockback(left)])


func _test_whirlwind_only_hits_inside() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var leaving: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -2.0))
	var coming: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, 8.0))
	_cast(player, 2)
	await _wait(0.9)
	leaving.global_position.z = -8.0
	coming.global_position.z = 2.0
	await _wait(1.5)
	_check(_lost(leaving) == 35 * 2 and _lost(coming) == 35 * 3,
		"seuls les coups reçus dans la zone comptent (%d, %d)" % [_lost(leaving), _lost(coming)])


func _test_whirlwind_follows_clicks() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var enemy: Node3D = await _place_enemy(player, Vector3(8.0, 1.0, 1.5))
	_cast(player, 2)
	await _wait(0.1)
	_click(player, Vector3(8.0, 0.0, 0.0))
	await _wait(0.5)
	_check(player.global_position.x > 2.5 and _is_spinning(player) and _anim(player) == SPIN_ANIM,
		"il avance en tournant (%s, %s)" % [player.global_position, _anim(player)])
	await _wait(1.0)
	_check(absf(player.global_position.x - 8.0) < 0.3 and _lost(enemy) > 0, "il va où on clique et frappe en arrivant (%s)" % player.global_position)
	_click(player, Vector3(0.0, 0.0, 0.0))
	await _wait(0.6)
	_check(not _is_spinning(player) and _anim(player) == "Running_A", "la course reprend après le Tourbillon (%s)" % _anim(player))


## Le geste fait tourner l'os racine : la course doit le remettre droit, sinon il court de travers.
func _test_whirlwind_leaves_body_straight() -> void:
	for has_guard: bool in [false, true]:
		var player: Node3D = await _spawn_fighter(BASE_CLASS)
		_cast(player, 2)
		await _wait(1.2)
		if has_guard:
			_cast(player, 0)
			await _wait(0.7)
		_click(player, Vector3(12.0, 0.0, 0.0))
		await _wait(1.0)
		var yaw: float = _body_yaw(player)
		_check(_anim(player) == "Running_A" and absf(yaw) < 5.0,
			"il court droit après le Tourbillon (garde : %s, %s, %d°)" % [has_guard, _anim(player), yaw])


## Un clic derrière un groupe : les corps ennemis ne doivent pas l'arrêter.
func _test_whirlwind_crosses_group() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	for at: Vector3 in [Vector3(3.0, 1.0, 0.0), Vector3(3.3, 1.0, 0.9), Vector3(3.3, 1.0, -0.9), Vector3(4.2, 1.0, 0.0)]:
		await _place_enemy(player, at)
	_cast(player, 2)
	_click(player, Vector3(8.0, 0.0, 0.0))
	await _wait(1.5)
	_check(absf(player.global_position.x - 8.0) < 0.3, "il traverse un groupe en tournant (%s)" % player.global_position)
	await _wait(0.6)
	_check(player.get(&"collision_mask") == 5, "les ennemis l'arrêtent de nouveau après le Tourbillon")


## Arrêté dans le corps d'un ennemi, il en ressort sans bond et peut repartir.
func _test_whirlwind_ends_inside_enemy() -> void:
	for has_guard: bool in [false, true]:
		var player: Node3D = await _spawn_fighter(BASE_CLASS)
		var enemy: Node3D = await _place_enemy(player, Vector3(3.0, 1.0, 0.0))
		_cast(player, 2)
		_click(player, Vector3(3.0, 0.0, 0.05))
		if has_guard:
			await _wait(0.8)
			_cast(player, 0)
		await _wait(2.2)
		var offset: Vector3 = player.global_position - enemy.global_position
		_check(absf(player.global_position.y - 1.0) < 0.1 and Vector2(offset.x, offset.z).length() < 2.0,
			"arrêté dans un ennemi : pas de bond (garde : %s, %s)" % [has_guard, player.global_position])
		_click(player, Vector3(3.0, 0.0, 6.0))
		await _wait(1.5)
		_check(player.global_position.z > 5.0, "arrêté dans un ennemi : il peut repartir (garde : %s, %s)" % [has_guard, player.global_position])


func _test_whirlwind_replaces_sword() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -1.3))
	_engage(player, enemy)
	await _wait_until(func() -> bool: return player.get(&"_is_attack_in_progress"), 1.0)
	_cast(player, 2)
	await _wait(0.1)
	_check(_lost(enemy) == 0, "le Tourbillon annule le coup en cours")
	await _wait(1.85)
	_check(_lost(enemy) == 175, "pas de coup d'épée pendant le Tourbillon (%d)" % _lost(enemy))
	_check(player.get(&"current_target") == enemy, "il garde sa cible")
	await _wait(0.8)
	_check(_lost(enemy) > 175, "l'épée reprend ensuite (%d)" % _lost(enemy))


func _test_whirlwind_kills_target() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -1.3))
	_health(enemy).set(&"current_health", 60)
	_engage(player, enemy)
	_cast(player, 2)
	await _wait(1.0)
	_check((not is_instance_valid(enemy) or _health(enemy).get(&"current_health") == 0) and _is_spinning(player), "il continue de tourner après avoir tué sa cible")
	await _wait(1.3)
	_check(player.get(&"_state") == 0 and _anim(player) == "Idle_A", "puis il revient au repos (%s)" % _anim(player))


func _test_whirlwind_blocks_skills() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	_cast(player, 2)
	_cast(player, 1)
	_check(_used.size() == 1 and _is_spinning(player), "pas de Charge pendant le Tourbillon (%s)" % [_used])
	_activate(MAGE)
	_cast(player, 1)
	_cast(player, 2)
	_check(_used.size() == 1, "ni de compétence d'une autre SP (%s)" % [_used])
	await _wait(2.1)
	_cast(player, 1)
	_check(_used.size() == 2, "les compétences reviennent ensuite")


func _test_riposte_stops_whirlwind() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -2.0))
	_cast(player, 2)
	await _wait(0.3)
	await _press(KEY_SPACE)
	_check(_used.size() == 2 and not _is_spinning(player) and _anim(player) == "Melee_Blocking", "Espace arrête le Tourbillon et lève la garde (%s)" % _anim(player))
	await _wait(0.8)
	_check(_lost(enemy) == 35 and _trails(player) == 0, "plus aucun coup après la garde (%d)" % _lost(enemy))
	_check(_health(player).get(&"is_blocking"), "la garde tient jusqu'à sa fin")


func _test_whirlwind_does_not_protect() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var health: Node = _health(player)
	_cast(player, 2)
	await _wait(0.5)
	health.call(&"take_damage", 10, null)
	await _wait(0.1)
	_check(health.get(&"current_health") == int(health.get(&"max_health")) - 10, "le Tourbillon ne protège pas")
	_check(_is_spinning(player) and _anim(player) == SPIN_ANIM, "un coup reçu ne l'arrête pas (%s)" % _anim(player))


func _test_whirlwind_interrupted() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -2.0))
	_cast(player, 2)
	await _wait(0.3)
	# Sans trigger_death(), qui chargerait le village.
	_state.set(&"is_dead", true)
	player.call(&"_on_player_died")
	await _wait(0.8)
	_check(_lost(enemy) == 35 and not _is_spinning(player) and _anim(player) == "Death_A", "mourir arrête le Tourbillon (%d, %s)" % [_lost(enemy), _anim(player)])
	_check(_trails(player) == 0 and player.get(&"collision_mask") == 5, "il ne reste rien du Tourbillon")
	_state.set(&"is_dead", false)


func _test_whirlwind_pause_and_sp_change() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -2.0))
	_cast(player, 2)
	await _wait(0.3)
	paused = true
	await create_timer(1.5).timeout
	paused = false
	_check(_lost(enemy) == 35 and _is_spinning(player), "la pause arrête le Tourbillon (%d)" % _lost(enemy))
	_activate(WARRIOR)
	await _wait(2.0)
	_check(_lost(enemy) == 175 and not _is_spinning(player), "changer de SP ne change pas un Tourbillon lancé (%d)" % _lost(enemy))


# ── Charge ───────────────────────────────────────────────

func _test_charge_distance() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	_check(player.get(&"_state") == 4, "la Charge commence tout de suite")
	await _wait_idle(player)
	var pos: Vector3 = player.global_position
	_check(absf(pos.x - 5.0) < 0.4 and absf(pos.z) < 0.1, "la Charge avance de 5 m vers le curseur (%s)" % pos)
	_check(_used == [[1, 4.0]], "recharge de la Charge : 4 s (%s)" % [_used])


func _test_charge_hits_once() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var first: Node3D = await _place_enemy(player, Vector3(2.0, 1.0, 1.2))
	var second: Node3D = await _place_enemy(player, Vector3(4.0, 1.0, -1.2))
	var behind: Node3D = await _place_enemy(player, Vector3(-3.0, 1.0, 0.0))
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	await _wait_idle(player)
	# 58 × 1,5
	_check(_lost(first) == 87 and _lost(second) == 87, "la Charge touche une fois chaque ennemi (%d, %d)" % [_lost(first), _lost(second)])
	_check(_lost(behind) == 0, "la Charge ne touche pas derrière")
	_check(_knockback(first).x > 1.0, "la Charge pousse vers l'avant (%s)" % _knockback(first))


func _test_charge_blocks_actions() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	_cast(player, 2)
	_cast(player, 0)
	_check(_used.size() == 1, "ni Tourbillon ni Riposte pendant la Charge (%s)" % [_used])


func _test_charge_forgets_click() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	player.set(&"_has_pending_click", true)
	player.set(&"_pending_click_pos", _screen(player, Vector3(-8.0, 0.0, 0.0)))
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	await _wait_idle(player)
	await create_timer(0.3).timeout
	_check(player.global_position.x > 4.5, "le clic d'avant la Charge est oublié (%s)" % player.global_position)


func _test_death_stops_charge() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	var enemy: Node3D = await _place_enemy(player, Vector3(4.5, 1.0, 1.0))
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	await physics_frame
	# Sans trigger_death(), qui chargerait le village.
	_state.set(&"is_dead", true)
	player.call(&"_on_player_died")
	var stopped_at: float = player.global_position.x
	await create_timer(0.4).timeout
	_state.set(&"is_dead", false)
	await create_timer(0.2).timeout
	_check(player.global_position.x - stopped_at < 0.6 and _lost(enemy) == 0,
		"mourir arrête la Charge (%s, %d)" % [player.global_position, _lost(enemy)])


# ── Boule d'Arcane ───────────────────────────────────────

func _test_arcane_hits_first_enemy() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	var near: Node3D = await _place_enemy(player, Vector3(4.0, 1.0, 0.0))
	var far: Node3D = await _place_enemy(player, Vector3(7.0, 1.0, 0.0))
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	_check(_used == [[1, 2.5]], "recharge de la Boule d'Arcane : 2,5 s (%s)" % [_used])
	await create_timer(0.8).timeout
	# 58 × 1,7 = 99, puis × 1,8.
	_check(_lost(near) == 178 and _lost(far) == 0, "la Boule d'Arcane touche le premier ennemi (%d, %d)" % [_lost(near), _lost(far)])


func _test_arcane_follows_cursor() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	_aim(player, Vector3(-5.0, 1.0, 5.0))
	_cast(player, 1)
	var projectile: Node3D = _world.find_children("*", "SkillProjectile", true, false)[0]
	var wanted: Vector3 = Vector3(-1.0, 0.0, 1.0).normalized()
	_check((projectile.get(&"direction") as Vector3).dot(wanted) > 0.99 and projectile.get(&"speed") == 18.0,
		"la Boule d'Arcane part vers le curseur (%s)" % projectile.get(&"direction"))
	_check((player.call(&"get_facing_direction") as Vector3).dot(wanted) > 0.99, "le joueur regarde le curseur")


# ── Transfert ────────────────────────────────────────────

func _test_transfer_distance() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	_aim(player, Vector3(9.0, 1.0, 0.0))
	_cast(player, 2)
	_check(player.global_position.distance_to(Vector3(6.0, 1.0, 0.0)) < 0.15, "le Transfert va à 6 m au plus (%s)" % player.global_position)
	_check(_used == [[2, 4.5]], "recharge du Transfert : 4,5 s (%s)" % [_used])

	player = await _spawn_fighter(MAGE)
	_aim(player, Vector3(0.0, 1.0, -3.0))
	_cast(player, 2)
	_check(player.global_position.distance_to(Vector3(0.0, 1.0, -3.0)) < 0.15, "le Transfert s'arrête au curseur (%s)" % player.global_position)


func _test_transfer_damage() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	var start: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -1.5))
	var arrival: Node3D = await _place_enemy(player, Vector3(6.0, 1.0, 1.8))
	_aim(player, Vector3(9.0, 1.0, 0.0))
	_cast(player, 2)
	# 58 × 1,7
	_check(_lost(arrival) == 99 and _lost(start) == 0, "le Transfert blesse autour de l'arrivée (%d, %d)" % [_lost(arrival), _lost(start)])


func _test_transfer_stays_on_ground() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	player.global_position = Vector3(18.0, 1.0, 0.0)
	await physics_frame
	_aim(player, Vector3(26.0, 1.0, 0.0))
	_cast(player, 2)
	_check(absf(player.global_position.x - 20.0) < 0.1, "le Transfert reste sur le sol (%s)" % player.global_position)


# ── Règles communes ──────────────────────────────────────

func _test_base_skills_without_sp() -> void:
	var player: Node3D = await _spawn_player()
	_equip(BOSS_SWORD)
	_watch(player)
	player.get_node("CombatJuice").set(&"enabled", false)
	_check(_skill_ids(player) == ["riposte", "charge", "tourbillon", "coup_bouclier"], "quatre compétences sans SP (%s)" % [_skill_ids(player)])
	var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -2.0))
	_cast(player, 2)
	await _wait(2.1)
	_check(_used == [[2, 6.0]] and _lost(enemy) == 175, "Tourbillon sans SP : 5 fois 58 × 0,6 (%s, %d)" % [_used, _lost(enemy)])
	_aim(player, Vector3(0.0, 1.0, -8.0))
	_cast(player, 1)
	_check(_used.size() == 2 and _used[1] == [1, 4.0], "Charge sans SP (%s)" % [_used])
	await _wait_idle(player)
	_cast(player, 4)
	_cast(player, -1)
	_check(_used.size() == 2, "un emplacement vide ne fait rien")


## Le Coup de bouclier est à la classe de base : la SP Guerrier a Palet à la place, avec la même recharge.
func _test_base_shield_bash() -> void:
	var player: Node3D = await _spawn_player()
	_equip(BOSS_SWORD)
	_watch(player)
	player.get_node("CombatJuice").set(&"enabled", false)
	_check(_skill_names(player)[3] == "Coup de bouclier", "Coup de bouclier sur 3, sans SP (%s)" % [_skill_names(player)])
	var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -5.0))
	_aim(player, enemy.global_position)
	await physics_frame
	_cast(player, 3)
	await _wait(0.25)
	_check(_used == [[3, 8.0]] and _lost(enemy) == 58, "Coup de bouclier sans SP : 58 × 1 (%s, %d)" % [_used, _lost(enemy)])
	_check(enemy.get_node("HealthComponent").call(&"is_marked"), "l'ennemi est fragilisé, même sans SP")
	_activate(WARRIOR)
	_check(not _skill_names(player).has("Coup de bouclier") and _skill_names(player)[2] == "Palet",
		"la SP Guerrier a Palet, pas le Coup de bouclier (%s)" % [_skill_names(player)])
	_check(player.get_node("Skills").call(&"get_cooldown_left", 2) > 6.0, "Palet partage la recharge du Coup de bouclier")
	_sps.call(&"deactivate_sp")


func _skill_names(player: Node) -> Array:
	return (player.get_node("Skills").call(&"get_skills") as Array).map(func(skill: Resource) -> String: return skill.get(&"skill_name"))


func _test_sp_replaces_base_skills() -> void:
	var player: Node3D = await _spawn_player()
	for expected: Array in [[WARRIOR, "execution", "coup_bouclier", "lancer_bouclier"], [MAGE, "boule_arcane", "transfert"], [ASSASSIN, "pas_ombre", "marque"]]:
		_activate(expected[0])
		_check(_skill_ids(player) == ["riposte"] + expected.slice(1),
			"%s : ses compétences, et la Riposte sur Espace (%s)" % [expected[0], _skill_ids(player)])
	_sps.call(&"deactivate_sp")
	_check(_skill_ids(player) == ["riposte", "charge", "tourbillon", "coup_bouclier"], "les compétences de base reviennent sans SP")


func _test_skill_keys() -> void:
	var player: Node3D = await _spawn_player()
	_watch(player)
	for key: Array in [[KEY_1, 1], [KEY_2, 2], [KEY_SPACE, 0]]:
		await _press(key[0])
		await _wait_idle(player)
		_check(not _used.is_empty() and _used[-1][0] == key[1], "touche %s : emplacement %d (%s)" % [OS.get_keycode_string(key[0]), key[1], _used])


func _test_agility_shortens_cooldowns() -> void:
	var player: Node3D = await _spawn_player()
	_state.call(&"add_xp", 1000000)
	_spend(&"agility", 50)
	_watch(player)
	_cast(player, 2)
	_check(is_equal_approx(_used[0][1], 4.0) and is_equal_approx(_cooldown(player, 2), 4.0),
		"50 en Agilité : Tourbillon rechargé en 4 s (%s)" % [_used])
	_spend(&"agility", 7)
	_cast(player, 0)
	_check(absf(_cooldown(player, 0) - 3.82) < 0.01, "57 en Agilité : Riposte rechargée en 3,8 s (%.2f)" % _cooldown(player, 0))


func _test_skill_bar() -> void:
	var hud: Node = await _spawn_hud()
	var player: Node3D = get_first_node_in_group(&"player")
	_check(_bar_texts(hud) == ["Riposte Espace", "Charge 1", "Tourbillon 2", "Coup de bouclier 3"], "barre sans SP (%s)" % [_bar_texts(hud)])
	_cast(player, 2)
	await process_frame
	var labels: Array = _bar_slots(hud).map(func(slot: Node) -> bool: return (slot.get_node("CooldownLabel") as Label).visible)
	_check(labels == [false, false, true, false], "seule la compétence lancée affiche sa recharge (%s)" % [labels])
	_activate(ASSASSIN)
	_check(_bar_texts(hud) == ["Riposte Espace", "Pas de l'ombre 1", "Marque 2"], "barre avec l'Assassin (%s)" % [_bar_texts(hud)])
	(_sps.get(&"active_sp").get(&"skills") as Array).append(load("res://data/skills/skill_charge.tres"))
	hud.call(&"_refresh_skill_bar")
	_check(_bar_slots(hud).size() == 4, "la barre s'adapte au nombre de compétences")
	(_sps.get(&"active_sp").get(&"skills") as Array).pop_back()
	_sps.call(&"deactivate_sp")
	_check(_bar_texts(hud)[1] == "Charge 1", "la barre de base revient sans SP")
	hud.queue_free()


func _test_no_skill_while_dead() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	_state.set(&"is_dead", true)
	_cast(player, 2)
	_state.set(&"is_dead", false)
	_check(_used.is_empty() and _cooldown(player, 2) == 0.0, "aucune compétence après la mort")


func _test_cooldown_blocks_and_ends() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	_cast(player, 1)
	_cast(player, 1)
	_check(_used.size() == 1, "une compétence en recharge ne part pas")
	await create_timer(2.4).timeout
	_check(_cooldown(player, 1) > 0.0, "la recharge dure encore à 2,4 s")
	await create_timer(0.2).timeout
	_check(_cooldown(player, 1) == 0.0, "la recharge est finie à 2,6 s")
	_cast(player, 1)
	_check(_used.size() == 2, "la compétence repart ensuite")


func _test_cooldown_survives_sp_change() -> void:
	var player: Node3D = await _spawn_fighter(BASE_CLASS)
	_cast(player, 2)
	_activate(MAGE)
	_check(_cooldown(player, 2) == 0.0, "le Mage n'hérite pas de la recharge du Tourbillon")
	await create_timer(1.0).timeout
	_sps.call(&"deactivate_sp")
	_check(absf(_cooldown(player, 2) - 5.0) < 0.1, "la recharge continue sous une spécialisation (%.2f)" % _cooldown(player, 2))


func _test_skill_cancels_attack() -> void:
	for skill: Array in [[BASE_CLASS, 1], [MAGE, 2]]:
		var player: Node3D = await _spawn_fighter(skill[0])
		var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -1.3))
		_engage(player, enemy)
		await _wait_until(func() -> bool: return player.get(&"_is_attack_in_progress"), 1.0)
		_aim(player, Vector3(0.0, 1.0, 8.0))
		_cast(player, skill[1])
		var lost: int = _lost(enemy)
		await create_timer(0.6).timeout
		_check(_lost(enemy) == lost and player.get(&"current_target") == null,
			"%s : la compétence %d annule le coup en cours" % skill)


# ── Outils ───────────────────────────────────────────────

## Joueur avec l'épée du boss (58 dégâts) et une spécialisation active.
func _spawn_fighter(sp_id: String) -> Node3D:
	var player: Node3D = await _spawn_player()
	_equip(BOSS_SWORD)
	if sp_id != BASE_CLASS:
		_activate(sp_id)
	_watch(player)
	# Les pauses d'impact suivent l'horloge, pas le jeu.
	player.get_node("CombatJuice").set(&"enabled", false)
	return player


func _watch(player: Node) -> void:
	_used.clear()
	_skills(player).connect(&"skill_used", func(slot: int, cooldown: float) -> void: _used.append([slot, cooldown]))


func _place_enemy(player: Node3D, at: Vector3) -> Node3D:
	var enemy: Node3D = _spawn_enemy(player, FAR_ENEMY_HP)
	enemy.global_position = at
	# Le moteur physique voit le déplacement à l'image suivante.
	for i: int in 2:
		await physics_frame
	return enemy


func _lost(enemy: Node) -> int:
	return FAR_ENEMY_HP - int(_health(enemy).get(&"current_health"))


## Compte en images de jeu, sans les pauses d'impact.
func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		await physics_frame


func _click(player: Node3D, point: Vector3) -> void:
	player.set(&"_pending_click_pos", _screen(player, point))
	player.set(&"_has_pending_click", true)


func _is_spinning(player: Node) -> bool:
	return player.call(&"is_spinning")


## Angle du corps par rapport à la direction du joueur, en degrés.
func _body_yaw(player: Node) -> float:
	var skeleton: Skeleton3D = player.get_node("VisualRoot").find_children("*", "Skeleton3D", true, false)[0]
	return rad_to_deg(skeleton.get_bone_global_pose(skeleton.find_bone("hips")).basis.get_euler().y)


func _trails(player: Node) -> int:
	return player.find_children("*", "SpinTrail", true, false).size()


func _knockback(enemy: Node) -> Vector3:
	return enemy.get(&"_knockback_velocity")


func _bar_slots(hud: Node) -> Array:
	return hud.get_node("RootControl/SkillBar").get_children()


func _bar_texts(hud: Node) -> Array:
	return _bar_slots(hud).map(func(slot: Node) -> String:
		return "%s %s" % [(slot.get_node("VBox/NameLabel") as Label).text, (slot.get_node("VBox/KeyLabel") as Label).text])


func _skill_ids(player: Node) -> Array:
	return (_skills(player).call(&"get_skills") as Array).map(func(skill: Resource) -> String: return skill.get(&"skill_id"))


func _screen(player: Node3D, point: Vector3) -> Vector2:
	return (player.get(&"camera") as Camera3D).unproject_position(point)


## Place le curseur au-dessus d'un point du monde.
func _aim(player: Node3D, point: Vector3) -> void:
	var event := InputEventMouseMotion.new()
	# Sans affichage, la fenêtre et l'image n'ont pas la même taille.
	event.position = root.get_final_transform() * _screen(player, point)
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _wait_idle(player: Node3D) -> void:
	for i: int in 60:
		await physics_frame
		if player.get(&"_state") == 0:
			return
