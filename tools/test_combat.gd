## Teste le combat avec les vraies scènes : épée, enchaînement, esquive et squelettes.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_combat.gd
## À lancer avec un APPDATA temporaire : le test s'arrête s'il trouve une sauvegarde.
## Code de sortie : 0 si tout est valide, 1 sinon.
extends SceneTree

const PLAYER_SCENE: String = "res://entities/player/player.tscn"
const ENEMY_SCENE: String = "res://entities/enemies/enemy.tscn"
const SKELETON_SCENE: String = "res://entities/enemies/enemy_skeleton.tscn"
const BOSS_SCENE: String = "res://entities/bosses/boss_skeleton_lord.tscn"
const BOSS_SWORD: String = "res://data/weapons/sword_floor2_boss.tres"
const GOLD: Color = Color("#ffd24d")
const HURT_RED: Color = Color("#ff5a4d")
const COMBO_SCRIPT: String = "res://combat/combo_tracker.gd"
const STEP_PATHS: PackedStringArray = [
	"res://data/attacks/player_slash.tres",
	"res://data/attacks/player_stab.tres",
	"res://data/attacks/player_finisher.tres",
]

var _failures: int = 0
var _checked: int = 0
var _world: Node3D = null
## Dégâts reçus par l'ennemi de test, dans l'ordre.
var _losses: Array[int] = []
## Animation du joueur et position dans celle-ci à chaque impact.
var _impacts: Array[Dictionary] = []


## Nom affiché dans les résultats ; changé par les tests qui héritent de celui-ci.
var _suite: String = "test_combat"


func _initialize() -> void:
	# Les scripts du jeu dépendent des autoloads : ils sont chargés après leur démarrage.
	await process_frame
	if FileAccess.file_exists("user://savegame.save"):
		printerr("[%s] ÉCHEC : sauvegarde présente, relance avec un APPDATA temporaire." % _suite)
		quit(1)
		return

	await _run_tests()

	await _reset_world()
	# Laisse finir les sons et les effets avant de quitter.
	await create_timer(0.5).timeout
	print("[%s] %d vérifications, %d échec(s)." % [_suite, _checked, _failures])
	quit(1 if _failures > 0 or _checked == 0 else 0)


func _run_tests() -> void:
	await _test_sword_follows_weapon()
	await _test_sword_tint_survives_flash()
	await _test_sword_tint_survives_specialisation()
	_test_combo_order()
	_test_combo_resets_after_grace()
	_test_cancel_keeps_step()
	_test_grace_frozen_during_windup()
	_test_land_after_reset()
	_test_step_totals()
	_test_step_sync()
	await _test_three_hits()
	await _test_target_dies_during_windup()
	await _test_killing_hit_advances()
	await _test_weapon_change_resets()
	await _test_dodge_cancels_hit()
	await _test_run_animation_after_hit()
	await _test_weapon_change_during_windup()
	await _test_retarget_during_windup()
	await _test_target_leaves_during_windup()
	await _test_no_hit_while_paused()
	await _test_dodge_animation()
	await _test_player_damage_is_red()
	await _test_skeleton_sword_attack()
	await _test_boss_sword_attack()


# ── Épée ─────────────────────────────────────────────────

func _test_sword_follows_weapon() -> void:
	var player: Node3D = await _spawn_player()
	_check(_sword_mesh(player) != null, "épée dans la main du joueur")
	_equip(BOSS_SWORD)
	_check(_blade_color(player).is_equal_approx(GOLD), "épée teintée selon l'arme équipée")
	_equip("")
	_check(_blade_color(player).is_equal_approx(Color.WHITE), "épée blanche sans arme équipée")


func _test_sword_tint_survives_flash() -> void:
	var player: Node3D = await _spawn_player()
	_equip(BOSS_SWORD)
	player.call(&"_trigger_hit_flash")
	var mesh: MeshInstance3D = _sword_mesh(player)
	_check(mesh != null and mesh.material_override != null, "flash visible sur l'épée")
	await create_timer(0.3).timeout
	_check(mesh != null and mesh.material_override == null, "flash retiré de l'épée")
	_check(_blade_color(player).is_equal_approx(GOLD), "teinte conservée après le flash")


func _test_sword_tint_survives_specialisation() -> void:
	var player: Node3D = await _spawn_player()
	_equip(BOSS_SWORD)
	var specialisation: Resource = load("res://data/sps/sp_guerrier.tres")
	player.call(&"_on_sp_activated", specialisation)
	player.call(&"_on_sp_deactivated", specialisation)
	var mesh: MeshInstance3D = _sword_mesh(player)
	_check(mesh.material_override == null and _blade_color(player).is_equal_approx(GOLD),
		"teinte conservée après une spécialisation")


# ── Enchaînement : logique ───────────────────────────────

func _test_combo_order() -> void:
	var combo: RefCounted = _new_combo()
	if combo == null:
		return
	var order: Array[int] = []
	for i: int in 4:
		order.append(combo.call(&"begin_hit"))
		combo.call(&"land_hit", 0.8)
	_check(order == [0, 1, 2, 0], "coups dans l'ordre 0, 1, 2 puis retour à 0")


func _test_combo_resets_after_grace() -> void:
	var combo: RefCounted = _new_combo()
	if combo == null:
		return
	combo.call(&"begin_hit")
	combo.call(&"land_hit", 0.8)
	combo.call(&"tick", 1.39)
	_check(combo.call(&"begin_hit") == 1, "enchaînement gardé pendant le délai de grâce")
	combo.call(&"cancel_hit", 0.8)
	combo.call(&"tick", 1.41)
	_check(combo.call(&"begin_hit") == 0, "retour au premier coup après le délai de grâce")


func _test_cancel_keeps_step() -> void:
	var combo: RefCounted = _new_combo()
	if combo == null:
		return
	combo.call(&"begin_hit")
	combo.call(&"land_hit", 0.8)
	combo.call(&"begin_hit")
	combo.call(&"cancel_hit", 0.5)
	combo.call(&"tick", 1.0)
	_check(combo.call(&"begin_hit") == 1, "un coup annulé ne fait pas avancer l'enchaînement")


func _test_grace_frozen_during_windup() -> void:
	var combo: RefCounted = _new_combo()
	if combo == null:
		return
	combo.call(&"begin_hit")
	combo.call(&"land_hit", 0.0)
	combo.call(&"tick", 0.55)
	combo.call(&"begin_hit")
	combo.call(&"tick", 0.5)
	combo.call(&"land_hit", 1.4)
	_check(combo.call(&"begin_hit") == 2, "le délai de grâce est figé pendant l'élan")


func _test_land_after_reset() -> void:
	var combo: RefCounted = _new_combo()
	if combo == null:
		return
	combo.call(&"begin_hit")
	combo.call(&"reset")
	combo.call(&"land_hit", 0.8)
	_check(combo.call(&"begin_hit") == 0, "une remise à zéro pendant l'élan est conservée")


func _test_step_totals() -> void:
	var damage: float = 0.0
	var interval: float = 0.0
	for step: Resource in _load_steps():
		damage += step.get(&"damage_mult")
		interval += step.get(&"interval_mult")
	_check(is_equal_approx(damage, 3.0), "dégâts totaux de trois coups normaux")
	_check(is_equal_approx(interval, 3.0), "durée totale de trois coups normaux")


func _test_step_sync() -> void:
	for step: Resource in _load_steps():
		for speed: float in [1.0, 1.2]:
			var anim_time: float = step.call(&"get_hit_delay", speed) * step.call(&"get_anim_speed", speed)
			_check(is_equal_approx(anim_time, step.get(&"anim_hit_time")),
				"%s synchronisé à %.1f coup/s" % [step.get(&"animation"), speed])


func _new_combo() -> RefCounted:
	var exists: bool = ResourceLoader.exists(COMBO_SCRIPT)
	_check(exists, "ComboTracker disponible")
	return (load(COMBO_SCRIPT) as GDScript).new(3, 0.6) if exists else null


func _load_steps() -> Array[Resource]:
	var steps: Array[Resource] = []
	for path: String in STEP_PATHS:
		if ResourceLoader.exists(path):
			steps.append(load(path))
	_check(steps.size() == STEP_PATHS.size(), "trois coups décrits")
	return steps


# ── Enchaînement : en jeu ────────────────────────────────

func _test_three_hits() -> void:
	var player: Node3D = await _spawn_player()
	_engage(player, _spawn_enemy(player, 1000))
	await _wait_until(func() -> bool: return _losses.size() >= 3, 4.0)
	_check(_losses == [14, 14, 18], "dégâts des trois coups : %s" % [_losses])

	var steps: Array[Resource] = _load_steps()
	for i: int in mini(_impacts.size(), steps.size()):
		_check(_impacts[i]["animation"] == String(steps[i].get(&"animation")),
			"animation du coup %d : %s" % [i + 1, _impacts[i]["animation"]])
		var gap: float = absf(float(_impacts[i]["position"]) - float(steps[i].get(&"anim_hit_time")))
		_check(gap < 0.1, "impact du coup %d calé sur l'animation (écart %.2f s)" % [i + 1, gap])


func _test_target_dies_during_windup() -> void:
	var player: Node3D = await _spawn_player()
	var enemy: Node3D = _spawn_enemy(player, 1000)
	await _start_second_hit(player, enemy)
	enemy.get_node("HealthComponent").call(&"take_damage", 5000)
	await create_timer(0.5).timeout
	_check(_losses.size() == 2, "aucun coup sur une cible morte pendant l'élan")
	_check(_next_step(player) == 1, "enchaînement inchangé si la cible meurt pendant l'élan")


func _test_killing_hit_advances() -> void:
	var player: Node3D = await _spawn_player()
	_engage(player, _spawn_enemy(player, 1))
	await _wait_until(func() -> bool: return not _losses.is_empty(), 1.5)
	_check(_losses.size() == 1, "le premier coup tue la cible")
	_check(_next_step(player) == 1, "un coup mortel fait avancer l'enchaînement")


func _test_weapon_change_resets() -> void:
	var player: Node3D = await _spawn_player()
	_engage(player, _spawn_enemy(player, 1000))
	await _wait_until(func() -> bool: return _losses.size() >= 2, 3.0)
	_equip(BOSS_SWORD)
	_check(_next_step(player) == 0, "changer d'arme ramène au premier coup")


func _test_dodge_cancels_hit() -> void:
	var player: Node3D = await _spawn_player()
	await _start_second_hit(player, _spawn_enemy(player, 1000))
	player.call(&"_start_dodge")
	await create_timer(0.5).timeout
	_check(_losses.size() == 1, "l'esquive annule le coup en cours")
	_check(_next_step(player) == 1, "l'esquive garde l'enchaînement")


func _test_run_animation_after_hit() -> void:
	var player: Node3D = await _spawn_player()
	_engage(player, _spawn_enemy(player, 1000))
	await _wait_until(func() -> bool: return not _losses.is_empty(), 1.5)
	player.call(&"move_to", Vector3(0.0, 0.0, 6.0))
	await create_timer(0.1).timeout
	var anim_player: AnimationPlayer = player.get(&"anim_player")
	_check(anim_player.current_animation == "Running_A",
		"course sans glisser après un coup : %s" % anim_player.current_animation)


func _test_weapon_change_during_windup() -> void:
	var player: Node3D = await _spawn_player()
	await _start_second_hit(player, _spawn_enemy(player, 1000))
	_equip(BOSS_SWORD)
	await _wait_until(func() -> bool: return _losses.size() >= 2, 1.0)
	_check(_impacts.size() == 2 and _impacts[1]["animation"] == "Melee_1H_Attack_Stab",
		"le coup en cours finit après un changement d'arme")
	_check(_next_step(player) == 0, "le coup suivant un changement d'arme est le premier")


func _test_retarget_during_windup() -> void:
	var player: Node3D = await _spawn_player()
	var near: Node3D = _spawn_enemy(player, 1000)
	var far: Node3D = await _spawn_idle(ENEMY_SCENE)
	var far_health: Node = far.get_node("HealthComponent")
	var far_start: int = far_health.get(&"current_health")
	await _start_second_hit(player, near)
	_engage(player, far)
	await _wait_until(func() -> bool: return not player.get(&"_is_attack_in_progress"), 1.0)
	_check(far_health.get(&"current_health") == far_start, "aucun dégât à distance en changeant de cible")
	_check(_losses.size() == 2, "le coup touche l'ennemi visé au départ")


func _test_target_leaves_during_windup() -> void:
	var player: Node3D = await _spawn_player()
	var enemy: Node3D = _spawn_enemy(player, 1000)
	await _start_second_hit(player, enemy)
	var start: Vector3 = player.global_position
	enemy.global_position.z -= 7.0
	await _wait_until(func() -> bool: return not player.get(&"_is_attack_in_progress"), 1.0)
	var slide: float = start.distance_to(player.global_position)
	_check(_losses.size() == 1, "aucun coup sur une cible partie hors de portée")
	_check(slide < 0.1, "pas de glissade pendant l'élan (%.2f m)" % slide)
	_check(_next_step(player) == 1, "enchaînement inchangé si la cible s'éloigne")


func _test_no_hit_while_paused() -> void:
	var player: Node3D = await _spawn_player()
	await _start_second_hit(player, _spawn_enemy(player, 1000))
	paused = true
	await create_timer(0.6).timeout
	_check(_losses.size() == 1, "aucun coup pendant la pause")
	paused = false
	await _wait_until(func() -> bool: return _losses.size() >= 2, 1.0)
	_check(_losses.size() == 2, "le coup reprend après la pause")


# ── Esquive et dégâts reçus ──────────────────────────────

func _test_dodge_animation() -> void:
	var player: Node3D = await _spawn_player()
	var visual_root: Node3D = player.get(&"visual_root")
	var tilt: float = visual_root.rotation.x
	player.call(&"_start_dodge")
	await process_frame
	var anim_player: AnimationPlayer = player.get(&"anim_player")
	_check(anim_player.current_animation == "Dodge_Forward",
		"animation d'esquive : %s" % anim_player.current_animation)
	_check(is_equal_approx(visual_root.rotation.x, tilt), "plus d'inclinaison de secours pendant l'esquive")
	await create_timer(0.5).timeout
	_check(anim_player.current_animation == "Idle_A",
		"retour au repos après l'esquive : %s" % anim_player.current_animation)


func _test_player_damage_is_red() -> void:
	var player: Node3D = await _spawn_player()
	player.get_node("HealthComponent").call(&"take_damage", 10)
	var labels: Array[Node] = _world.find_children("*", "Label3D", false, false)
	_check(labels.size() == 1 and (labels[0] as Label3D).modulate.is_equal_approx(HURT_RED),
		"dégâts reçus affichés en rouge")


# ── Squelettes ───────────────────────────────────────────

func _test_skeleton_sword_attack() -> void:
	await _spawn_player()
	var skeleton: Node3D = await _spawn_idle(SKELETON_SCENE)
	_check(_sword_mesh(skeleton) != null, "épée dans la main du squelette")
	var hit_delay: float = skeleton.get(&"attack_hit_delay")
	_check(is_equal_approx(hit_delay, 0.22) and is_equal_approx(skeleton.get(&"attack_cooldown"), 1.0),
		"délais du squelette inchangés")

	var anim_player: AnimationPlayer = skeleton.get(&"anim_player")
	_check(_animation_file(anim_player, &"Melee_1H_Attack_Slice_Diagonal") == "Melee_1H_Attack_Slice_Diagonal.res",
		"vraie attaque du squelette")
	skeleton.call(&"_perform_attack")
	await create_timer(hit_delay).timeout
	_check(anim_player.current_animation == "Melee_1H_Attack_Slice_Diagonal",
		"animation du squelette : %s" % anim_player.current_animation)
	_check_position(anim_player, 0.40, "impact du squelette calé sur l'animation")


func _test_boss_sword_attack() -> void:
	await _spawn_player()
	var boss: Node3D = await _spawn_idle(BOSS_SCENE)
	_check(_sword_mesh(boss) != null, "épée dans la main du Seigneur Squelette")
	var windup: float = boss.get(&"melee_windup")
	_check(is_equal_approx(windup, 0.85), "délai du Seigneur Squelette inchangé")

	var anim_player: AnimationPlayer = boss.get(&"anim_player")
	_check(_animation_file(anim_player, &"1H_Melee_Attack_Chop") == "Melee_1H_Attack_Chop.res",
		"vraie attaque du Seigneur Squelette")
	boss.call(&"_start_melee_slam")
	await create_timer(windup).timeout
	_check_position(anim_player, 0.60, "impact du Seigneur Squelette calé sur l'animation")


func _spawn_idle(scene_path: String) -> Node3D:
	var entity: Node3D = (load(scene_path) as PackedScene).instantiate()
	entity.position = Vector3(0.0, 0.0, -8.0)
	_world.add_child(entity)
	entity.set_physics_process(false)
	await process_frame
	return entity


## Fichier réellement chargé : un ancien UID l'emporte sur le chemin écrit dans la scène.
func _animation_file(anim_player: AnimationPlayer, anim_name: StringName) -> String:
	if not anim_player.has_animation(anim_name):
		return ""
	return anim_player.get_animation(anim_name).resource_path.get_file()


func _check_position(anim_player: AnimationPlayer, expected: float, label: String) -> void:
	var position: float = anim_player.current_animation_position if anim_player.is_playing() else -1.0
	_check(absf(position - expected) < 0.1, "%s (%.2f s au lieu de %.2f s)" % [label, position, expected])


# ── Outils ───────────────────────────────────────────────

func _check(condition: bool, label: String) -> void:
	_checked += 1
	if not condition:
		_failures += 1
		printerr("[%s] ÉCHEC : %s" % [_suite, label])


## Vide le monde de test et remet le joueur à neuf entre deux tests.
func _reset_world() -> void:
	if is_instance_valid(_world):
		_world.queue_free()
		await process_frame
	Engine.time_scale = 1.0
	root.get_node("SaveManager").call(&"reset_save")


func _spawn_player() -> Node3D:
	await _reset_world()
	_world = Node3D.new()
	root.add_child(_world)
	current_scene = _world

	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	_world.add_child(ground)

	var nav_mesh := NavigationMesh.new()
	nav_mesh.vertices = PackedVector3Array([
		Vector3(-20.0, 0.0, -20.0), Vector3(-20.0, 0.0, 20.0),
		Vector3(20.0, 0.0, 20.0), Vector3(20.0, 0.0, -20.0),
	])
	nav_mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	_add_navigation(nav_mesh)

	var player: Node3D = (load(PLAYER_SCENE) as PackedScene).instantiate()
	player.set(&"debug_log", false)
	player.position = Vector3(0.0, 1.0, 0.0)
	_world.add_child(player)
	for i: int in 4:
		await physics_frame
	return player


## Ajoute un sol navigable, prêt dès les prochaines images physiques.
## Par défaut, Godot le prépare en arrière-plan : les images du test passent trop vite pour l'attendre.
func _add_navigation(nav_mesh: NavigationMesh) -> void:
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nav_mesh
	NavigationServer3D.region_set_use_async_iterations(region.get_rid(), false)
	NavigationServer3D.map_set_use_async_iterations(_world.get_world_3d().navigation_map, false)
	_world.add_child(region)


## Place un ennemi immobile à portée de l'épée.
func _spawn_enemy(player: Node3D, health: int) -> Node3D:
	_losses.clear()
	_impacts.clear()
	var enemy: Node3D = (load(ENEMY_SCENE) as PackedScene).instantiate()
	enemy.position = Vector3(0.0, 1.0, -1.3)
	_world.add_child(enemy)
	enemy.set_physics_process(false)
	var enemy_health: Node = enemy.get_node("HealthComponent")
	enemy_health.set(&"max_health", health)
	enemy_health.set(&"current_health", health)
	enemy_health.connect(&"damage_taken", func(amount: int, _attacker: Node3D) -> void:
		var anim_player: AnimationPlayer = player.get(&"anim_player")
		_losses.append(amount)
		_impacts.append({
			"animation": anim_player.current_animation,
			"position": anim_player.current_animation_position if anim_player.is_playing() else -1.0,
		})
	)
	return enemy


func _engage(player: Node3D, enemy: Node3D) -> void:
	player.call(&"_set_target", enemy, enemy.get_node("HealthComponent"))


## Laisse porter le premier coup, puis s'arrête pendant l'élan du deuxième.
func _start_second_hit(player: Node3D, enemy: Node3D) -> void:
	_engage(player, enemy)
	await _wait_until(func() -> bool: return not _losses.is_empty(), 1.5)
	await _wait_until(func() -> bool: return not player.get(&"_is_attack_in_progress"), 0.5)
	await _wait_until(func() -> bool: return player.get(&"_is_attack_in_progress"), 1.5)


func _wait_until(condition: Callable, timeout: float) -> void:
	var deadline: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame


## Numéro du prochain coup, ou -1 si le joueur n'a pas d'enchaînement.
func _next_step(player: Node3D) -> int:
	var combo: RefCounted = player.get(&"_combo")
	return combo.call(&"begin_hit") if combo != null else -1


func _equip(weapon_path: String) -> void:
	var weapon: Resource = load(weapon_path) if not weapon_path.is_empty() else null
	root.get_node("InventoryManager").call(&"equip_weapon", weapon)


func _sword_mesh(entity: Node) -> MeshInstance3D:
	var sword: Node = entity.get_node_or_null("HeldSword")
	return sword.call(&"get_mesh") if sword != null else null


## Couleur de la lame, ou transparent si l'épée manque.
func _blade_color(entity: Node) -> Color:
	var mesh: MeshInstance3D = _sword_mesh(entity)
	var material: BaseMaterial3D = mesh.get_active_material(0) as BaseMaterial3D if mesh != null else null
	return material.albedo_color if material != null else Color.TRANSPARENT
