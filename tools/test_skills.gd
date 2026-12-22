## Vérifie les compétences du Guerrier et du Mage, et les règles communes à toutes.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_skills.gd
extends "res://tools/test_assassin.gd"

const WARRIOR: String = "sp_guerrier"
const MAGE: String = "sp_mage"
const FAR_ENEMY_HP: int = 100000

## Emplacement et recharge de chaque compétence lancée, dans l'ordre.
var _used: Array[Array] = []


func _run_tests() -> void:
	_suite = "test_skills"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")

	await _test_whirlwind_hits_around()
	await _test_whirlwind_knockback()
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
	await _test_no_skill_without_sp()
	await _test_no_skill_while_dead()
	await _test_no_skill_while_dodging()
	await _test_cooldown_blocks_and_ends()
	await _test_cooldown_survives_sp_change()
	await _test_skill_cancels_attack()
	_save.call(&"reset_save")


# ── Tourbillon ───────────────────────────────────────────

func _test_whirlwind_hits_around() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	var front: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -3.0))
	var back: Node3D = await _place_enemy(player, Vector3(2.0, 1.0, 2.0))
	var far: Node3D = await _place_enemy(player, Vector3(6.0, 1.0, 0.0))
	_cast(player, 0)
	# 58 × 1,5 × 2
	_check(_lost(front) == 174 and _lost(back) == 174, "le Tourbillon touche tout autour (%d, %d)" % [_lost(front), _lost(back)])
	_check(_lost(far) == 0, "le Tourbillon s'arrête à 4 m")
	_check(_used == [[0, 5.0]] and _cooldown(player, 0) == 5.0, "recharge du Tourbillon : 5 s (%s)" % [_used])


func _test_whirlwind_knockback() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	var right: Node3D = await _place_enemy(player, Vector3(2.0, 1.0, 0.0))
	var left: Node3D = await _place_enemy(player, Vector3(-2.0, 1.0, 0.0))
	_cast(player, 0)
	_check(_knockback(right).x > 1.0 and _knockback(left).x < -1.0,
		"le Tourbillon repousse vers l'extérieur (%s, %s)" % [_knockback(right), _knockback(left)])


# ── Charge ───────────────────────────────────────────────

func _test_charge_distance() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	_check(player.get(&"_state") == 4, "la Charge commence tout de suite")
	await _wait_idle(player)
	var pos: Vector3 = player.global_position
	_check(absf(pos.x - 5.0) < 0.4 and absf(pos.z) < 0.1, "la Charge avance de 5 m vers le curseur (%s)" % pos)
	_check(_used == [[1, 4.0]], "recharge de la Charge : 4 s (%s)" % [_used])


func _test_charge_hits_once() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	var first: Node3D = await _place_enemy(player, Vector3(2.0, 1.0, 1.2))
	var second: Node3D = await _place_enemy(player, Vector3(4.0, 1.0, -1.2))
	var behind: Node3D = await _place_enemy(player, Vector3(-3.0, 1.0, 0.0))
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	await _wait_idle(player)
	# 58 × 1,5 × 1,5
	_check(_lost(first) == 131 and _lost(second) == 131, "la Charge touche une fois chaque ennemi (%d, %d)" % [_lost(first), _lost(second)])
	_check(_lost(behind) == 0, "la Charge ne touche pas derrière")
	_check(_knockback(first).x > 1.0, "la Charge pousse vers l'avant (%s)" % _knockback(first))


func _test_charge_blocks_actions() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	_cast(player, 0)
	_check(_cooldown(player, 0) == 0.0 and _used.size() == 1, "pas de Tourbillon pendant la Charge")
	_check(not player.call(&"_can_start_dodge"), "pas d'esquive pendant la Charge")


func _test_charge_forgets_click() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	player.set(&"_has_pending_click", true)
	player.set(&"_pending_click_pos", _screen(player, Vector3(-8.0, 0.0, 0.0)))
	_aim(player, Vector3(8.0, 1.0, 0.0))
	_cast(player, 1)
	await _wait_idle(player)
	await create_timer(0.3).timeout
	_check(player.global_position.x > 4.5, "le clic d'avant la Charge est oublié (%s)" % player.global_position)


func _test_death_stops_charge() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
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
	_cast(player, 0)
	_check(_used == [[0, 2.5]], "recharge de la Boule d'Arcane : 2,5 s (%s)" % [_used])
	await create_timer(0.8).timeout
	# 58 × 1,7 = 99, puis × 1,8.
	_check(_lost(near) == 178 and _lost(far) == 0, "la Boule d'Arcane touche le premier ennemi (%d, %d)" % [_lost(near), _lost(far)])


func _test_arcane_follows_cursor() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	_aim(player, Vector3(-5.0, 1.0, 5.0))
	_cast(player, 0)
	var projectile: Node3D = _world.find_children("*", "SkillProjectile", true, false)[0]
	var wanted: Vector3 = Vector3(-1.0, 0.0, 1.0).normalized()
	_check((projectile.get(&"direction") as Vector3).dot(wanted) > 0.99 and projectile.get(&"speed") == 18.0,
		"la Boule d'Arcane part vers le curseur (%s)" % projectile.get(&"direction"))
	_check((player.call(&"_get_facing_direction") as Vector3).dot(wanted) > 0.99, "le joueur regarde le curseur")


# ── Transfert ────────────────────────────────────────────

func _test_transfer_distance() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	_aim(player, Vector3(9.0, 1.0, 0.0))
	_cast(player, 1)
	_check(player.global_position.distance_to(Vector3(6.0, 1.0, 0.0)) < 0.15, "le Transfert va à 6 m au plus (%s)" % player.global_position)
	_check(_used == [[1, 4.5]], "recharge du Transfert : 4,5 s (%s)" % [_used])

	player = await _spawn_fighter(MAGE)
	_aim(player, Vector3(0.0, 1.0, -3.0))
	_cast(player, 1)
	_check(player.global_position.distance_to(Vector3(0.0, 1.0, -3.0)) < 0.15, "le Transfert s'arrête au curseur (%s)" % player.global_position)


func _test_transfer_damage() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	var start: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -1.5))
	var arrival: Node3D = await _place_enemy(player, Vector3(6.0, 1.0, 1.8))
	_aim(player, Vector3(9.0, 1.0, 0.0))
	_cast(player, 1)
	# 58 × 1,7
	_check(_lost(arrival) == 99 and _lost(start) == 0, "le Transfert blesse autour de l'arrivée (%d, %d)" % [_lost(arrival), _lost(start)])


func _test_transfer_stays_on_ground() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	player.global_position = Vector3(18.0, 1.0, 0.0)
	await physics_frame
	_aim(player, Vector3(26.0, 1.0, 0.0))
	_cast(player, 1)
	_check(absf(player.global_position.x - 20.0) < 0.1, "le Transfert reste sur le sol (%s)" % player.global_position)


# ── Règles communes ──────────────────────────────────────

func _test_no_skill_without_sp() -> void:
	var player: Node3D = await _spawn_player()
	_watch(player)
	var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -2.0))
	_cast(player, 0)
	_check(_used.is_empty() and _lost(enemy) == 0, "aucune compétence sans spécialisation")
	_activate(WARRIOR)
	_cast(player, 2)
	_cast(player, -1)
	_check(_used.is_empty(), "un emplacement vide ne fait rien")


func _test_no_skill_while_dead() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	_state.set(&"is_dead", true)
	_cast(player, 0)
	_state.set(&"is_dead", false)
	_check(_used.is_empty() and _cooldown(player, 0) == 0.0, "aucune compétence après la mort")


func _test_no_skill_while_dodging() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	player.call(&"_start_dodge")
	_cast(player, 0)
	_cast(player, 1)
	_check(_used.is_empty() and _cooldown(player, 0) == 0.0 and _cooldown(player, 1) == 0.0,
		"aucune compétence pendant une esquive")


func _test_cooldown_blocks_and_ends() -> void:
	var player: Node3D = await _spawn_fighter(MAGE)
	_cast(player, 0)
	_cast(player, 0)
	_check(_used.size() == 1, "une compétence en recharge ne part pas")
	await create_timer(2.4).timeout
	_check(_cooldown(player, 0) > 0.0, "la recharge dure encore à 2,4 s")
	await create_timer(0.2).timeout
	_check(_cooldown(player, 0) == 0.0, "la recharge est finie à 2,6 s")
	_cast(player, 0)
	_check(_used.size() == 2, "la compétence repart ensuite")


func _test_cooldown_survives_sp_change() -> void:
	var player: Node3D = await _spawn_fighter(WARRIOR)
	_cast(player, 0)
	_activate(MAGE)
	_check(_cooldown(player, 0) == 0.0, "le Mage n'hérite pas de la recharge du Guerrier")
	await create_timer(1.0).timeout
	_activate(WARRIOR)
	_check(absf(_cooldown(player, 0) - 4.0) < 0.1, "la recharge continue sous une autre spécialisation (%.2f)" % _cooldown(player, 0))
	_sps.call(&"deactivate_sp")
	_check(_cooldown(player, 0) == 0.0, "pas de recharge affichée sans spécialisation")


func _test_skill_cancels_attack() -> void:
	for skill: Array in [[WARRIOR, 1], [MAGE, 1]]:
		var player: Node3D = await _spawn_fighter(skill[0])
		var enemy: Node3D = await _place_enemy(player, Vector3(0.0, 1.0, -1.3))
		_engage(player, enemy)
		await _wait_until(func() -> bool: return player.get(&"_is_attack_in_progress"), 1.0)
		_aim(player, Vector3(0.0, 1.0, 8.0))
		_cast(player, skill[1])
		var lost: int = _lost(enemy)
		await create_timer(0.6).timeout
		_check(_lost(enemy) == lost and player.get(&"current_target") == null,
			"%s : la compétence %d annule le coup en cours" % [skill[0], skill[1] + 1])


# ── Outils ───────────────────────────────────────────────

## Joueur avec l'épée du boss (58 dégâts) et une spécialisation active.
func _spawn_fighter(sp_id: String) -> Node3D:
	var player: Node3D = await _spawn_player()
	_equip(BOSS_SWORD)
	_activate(sp_id)
	_watch(player)
	return player


func _watch(player: Node) -> void:
	_used.clear()
	_skill_source(player).connect(&"skill_used", func(slot: int, cooldown: float) -> void: _used.append([slot, cooldown]))


## Nœud qui annonce les compétences lancées.
func _skill_source(player: Node) -> Node:
	return player


func _place_enemy(player: Node3D, at: Vector3) -> Node3D:
	var enemy: Node3D = _spawn_enemy(player, FAR_ENEMY_HP)
	enemy.global_position = at
	# Le moteur physique voit le déplacement à l'image suivante.
	for i: int in 2:
		await physics_frame
	return enemy


func _lost(enemy: Node) -> int:
	return FAR_ENEMY_HP - int(_health(enemy).get(&"current_health"))


func _knockback(enemy: Node) -> Vector3:
	return enemy.get(&"_knockback_velocity")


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
