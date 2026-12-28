## Vérifie le comportement des ennemis et des boss : détection, attaques, retour, coups reçus et mort.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_enemies.gd
extends "res://tools/test_assassin.gd"

const MUSHNUB: String = "res://entities/enemies/enemy.tscn"
const BRUTE: String = "res://entities/enemies/enemy_brute.tscn"
const WARRIOR: String = "res://entities/enemies/enemy_skeleton.tscn"
const MAGE: String = "res://entities/enemies/enemy_skeleton_mage.tscn"
const GUARDIAN: String = "res://entities/bosses/boss_guardian.tscn"
const LORD: String = "res://entities/bosses/boss_skeleton_lord.tscn"

## Valeurs attendues en jeu. « near » est une distance où l'ennemi attaque sans bouger.
const FOES: Dictionary = {
	MUSHNUB: {"id": "mushnub", "hp": 45, "damage": 15, "gold": 15, "xp": 25, "loot": 1, "aggro": 6.0, "resist": 0.0, "near": 1.5},
	BRUTE: {"id": "brute", "hp": 105, "damage": 30, "gold": 30, "xp": 65, "loot": 3, "aggro": 7.0, "resist": 0.65, "near": 1.7},
	WARRIOR: {"id": "skeleton_warrior", "hp": 130, "damage": 20, "gold": 110, "xp": 45, "loot": 2, "aggro": 7.5, "resist": 0.0, "near": 1.5},
	MAGE: {"id": "skeleton_mage", "hp": 100, "damage": 24, "gold": 120, "xp": 60, "loot": 2, "aggro": 12.0, "resist": 0.0, "near": 7.0},
	GUARDIAN: {"id": "boss_guardian", "hp": 1080, "damage": 38, "gold": 90, "xp": 250, "loot": 8, "aggro": 10.0, "resist": 0.85, "near": 3.0},
	LORD: {"id": "skeleton_lord", "hp": 2160, "damage": 38, "gold": 300, "xp": 300, "loot": 10, "aggro": 14.0, "resist": 0.85, "near": 3.0},
}
const BOSSES: Dictionary = {
	GUARDIAN: {"name": "Gardien de l'Étage 1", "music": &"floor_1"},
	LORD: {"name": "Seigneur Squelette", "music": &"floor_2"},
}

## Valeurs de l'état d'un ennemi.
const IDLE: int = 0
const CHASE: int = 1
const ATTACK: int = 2
const RETURNING: int = 3
const DEAD: int = 4

const FAR_AWAY: Vector3 = Vector3(18.0, 0.0, 18.0)
const HEAVY_COLOR: Color = Color(1.0, 0.85, 0.28, 1.0)

var _quests: Node
var _inventory: Node
var _audio: Node
var _player: Node3D
## Dégâts reçus par le joueur, dans l'ordre.
var _hurts: Array[int] = []


func _run_tests() -> void:
	_suite = "test_enemies"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")
	_quests = root.get_node("QuestManager")
	_inventory = root.get_node("InventoryManager")
	_audio = root.get_node("AudioManager")

	# Un numéro après « -- » ne teste que cet ennemi, pour aller plus vite.
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for scene_path: String in FOES:
		if not only.is_empty() and FOES.keys().find(scene_path) != int(only[0]):
			continue
		await _test_detection(scene_path)
		await _test_woken_by_hit(scene_path)
		await _test_player_comes_during_fall(scene_path)
		await _test_attack(scene_path)
		await _test_attack_avoided(scene_path)
		await _test_return_to_spawn(scene_path)
		await _test_gives_up_on_dead_player(scene_path)
		await _test_knockback(scene_path)
		await _test_hit_feedback(scene_path)
		await _test_death(scene_path)
		await _test_death_stops_attack(scene_path)
	if not only.is_empty() and int(only[0]) < FOES.size():
		return
	for scene_path: String in BOSSES:
		await _test_boss_bar_and_music(scene_path)
	await _test_no_loot()
	await _test_death_sound()
	await _test_brute_slam_radius()
	await _test_mage_distance()
	await _test_mage_aim_lock()
	_test_cast_gesture(MAGE, 0.75)
	_test_cast_gesture(LORD, 0.8)
	await _test_guardian_patterns()
	await _test_lord_volley_from_afar()
	await _test_lord_patterns()
	await _test_lord_enraged()


# ── Communs à tous ───────────────────────────────────────

func _test_detection(scene_path: String) -> void:
	var aggro: float = FOES[scene_path]["aggro"]
	var foe: Node3D = await _spawn_foe(scene_path, aggro + 1.0)
	await _wait(0.3)
	_check(foe.get(&"_state") == IDLE, "%s : calme au-delà de %.1f m" % [foe.name, aggro])
	_player.global_position.z -= 1.7
	await _wait(0.1)
	_check(foe.get(&"_state") in [CHASE, ATTACK], "%s : poursuit le joueur à moins de %.1f m" % [foe.name, aggro])
	var start: float = _distance(foe)
	await _wait(0.5)
	_check(_distance(foe) < start - 0.5 or foe.get(&"_state") == ATTACK, "%s : s'approche" % foe.name)
	var facing: Vector3 = -foe.global_transform.basis.z
	_check(facing.dot((_player.global_position - foe.global_position).normalized()) > 0.9, "%s : regarde le joueur" % foe.name)


func _test_woken_by_hit(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, float(FOES[scene_path]["aggro"]) + 1.0)
	_health(foe).call(&"take_damage", 1, _player)
	_check(foe.get(&"_state") == CHASE, "%s : un coup le réveille" % foe.name)


## L'Onde de choc fait tomber sans blesser : l'ennemi doit quand même remarquer le joueur en se relevant.
func _test_player_comes_during_fall(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, 19.0)
	foe.call(&"knock_down", 1.0)
	await _wait(2.0)
	_check(foe.get(&"_state") == IDLE, "%s : renversé loin du joueur, il se relève et reste calme" % foe.name)
	foe.call(&"knock_down", 1.0)
	await _wait(0.2)
	_player.global_position = foe.global_position + Vector3(0.0, _player.global_position.y - foe.global_position.y, FOES[scene_path]["near"])
	await _wait_until(func() -> bool: return not _hurts.is_empty(), 5.0)
	_check(_hurts == [FOES[scene_path]["damage"]], "%s : attaque le joueur arrivé pendant sa chute (%s)" % [foe.name, _hurts])


func _test_attack(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, FOES[scene_path]["near"])
	await _wait_until(func() -> bool: return not _hurts.is_empty(), 4.0)
	_check(_hurts == [FOES[scene_path]["damage"]], "%s : dégâts d'une attaque (%s)" % [foe.name, _hurts])


func _test_attack_avoided(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, FOES[scene_path]["near"])
	await _wait_attack(foe)
	# Le mage vise jusqu'à la fin de son incantation : on part juste après.
	await _wait(0.62 if scene_path == MAGE else 0.05)
	_player.global_position += Vector3(10.0, 0.0, 0.0)
	await _wait(0.95)
	_check(_hurts.is_empty(), "%s : attaque évitée en s'éloignant (%s)" % [foe.name, _hurts])


func _test_return_to_spawn(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, FOES[scene_path]["near"])
	var spawn: Vector3 = foe.global_position
	_health(foe).call(&"take_damage", 20, _player)
	await _wait_attack(foe)
	foe.set(&"max_chase_distance", 3.0)
	foe.global_position += Vector3(4.0, 0.0, 0.0)
	_player.global_position = FAR_AWAY
	await _wait(0.1)
	_check(foe.get(&"_state") == RETURNING, "%s : rentre quand il va trop loin" % foe.name)
	_health(foe).call(&"take_damage", 5, _player)
	_check(foe.get(&"_state") == RETURNING, "%s : un coup ne l'arrête pas sur le retour" % foe.name)
	await _wait_until(func() -> bool: return foe.get(&"_state") == IDLE, 4.0)
	_check(_flat(foe.global_position - spawn) <= 1.5 and _health(foe).get(&"current_health") == FOES[scene_path]["hp"],
		"%s : revenu à sa place, soigné" % foe.name)
	_check(_hurts.is_empty() and _effects().is_empty(), "%s : son attaque est annulée (%s, %s)" % [foe.name, _hurts, _effects()])


func _test_gives_up_on_dead_player(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, FOES[scene_path]["near"])
	await _wait_until(func() -> bool: return foe.get(&"_state") == ATTACK, 2.0)
	_player.get_node("HealthComponent").set(&"current_health", 0)
	await _wait(2.5)
	_check(foe.get(&"_state") == IDLE, "%s : abandonne un joueur mort" % foe.name)


func _test_knockback(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, 19.0)
	var ratio: float = 1.0 - float(FOES[scene_path]["resist"])
	var start: Vector3 = foe.global_position
	foe.call(&"apply_knockback", Vector3.UP, 10.0)
	_check(_push(foe) == Vector3.ZERO, "%s : pas de recul vertical" % foe.name)
	foe.call(&"apply_knockback", Vector3(2.0, 5.0, 0.0), 10.0)
	_check(_push(foe).is_equal_approx(Vector3(10.0 * ratio, 0.0, 0.0)), "%s : recul de %s" % [foe.name, _push(foe)])
	await _wait(0.8)
	_check(foe.global_position.x > start.x + 0.04 and _push(foe) == Vector3.ZERO, "%s : recule puis s'arrête" % foe.name)
	foe.call(&"apply_knockback", Vector3.RIGHT, 500.0)
	_check(is_equal_approx(_push(foe).length(), 12.0), "%s : recul limité (%.1f)" % [foe.name, _push(foe).length()])
	_health(foe).call(&"take_damage", 99999)
	foe.call(&"apply_knockback", Vector3.RIGHT, 10.0)
	_check(_push(foe) == Vector3.ZERO, "%s : plus de recul une fois mort" % foe.name)


func _test_hit_feedback(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, 19.0)
	var meshes: Array[Node] = foe.get_node("VisualRoot").find_children("*", "MeshInstance3D", true, false)
	var before: Array = meshes.map(func(mesh: MeshInstance3D) -> Material: return mesh.material_override)
	foe.call(&"mark_next_hit_heavy")
	_health(foe).call(&"take_damage", 7)
	_health(foe).call(&"take_damage", 6)
	var numbers: Array[Node] = _world.get_children().filter(func(node: Node) -> bool: return node is Label3D)
	_check(numbers.map(func(label: Label3D) -> String: return label.text) == ["7", "6"], "%s : dégâts affichés" % foe.name)
	_check(numbers.size() == 2 and (numbers[0] as Label3D).modulate == HEAVY_COLOR and (numbers[1] as Label3D).modulate == Color.WHITE,
		"%s : seul le coup lourd est doré" % foe.name)
	_check(meshes.all(func(mesh: MeshInstance3D) -> bool:
		var flash := mesh.material_override as StandardMaterial3D
		return flash != null and flash.albedo_color == Color.WHITE and flash.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED),
		"%s : flash blanc" % foe.name)
	_check((foe.get(&"anim_player") as AnimationPlayer).current_animation == String(_hit_animation(scene_path)),
		"%s : animation de coup reçu (%s)" % [foe.name, (foe.get(&"anim_player") as AnimationPlayer).current_animation])
	await _wait(0.2)
	_check(meshes.map(func(mesh: MeshInstance3D) -> Material: return mesh.material_override) == before, "%s : couleurs rendues" % foe.name)


func _test_death(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, 19.0)
	var foe_name: String = foe.name
	var expected: Dictionary = FOES[scene_path]
	foe.set(&"loot_drop_chance", 1.0)
	var killed: Array[String] = []
	var quest: Resource = load("res://data/quests/quest_f1_mushnub.tres").duplicate()
	quest.set(&"quest_id", "essai")
	quest.set(&"target_id", expected["id"])
	quest.set(&"required_amount", 3)
	_quests.call(&"start_quest", quest)
	_health(foe).connect(&"died", func() -> void: killed.append(foe_name))
	_check(_health(foe).get(&"max_health") == expected["hp"], "%s : %d PV" % [foe_name, expected["hp"]])
	_health(foe).call(&"take_damage", int(expected["hp"]) - 1)
	_check(foe.get(&"_state") != DEAD, "%s : en vie avec 1 PV" % foe_name)
	_health(foe).call(&"take_damage", 1)
	_health(foe).call(&"take_damage", 1)
	_check(killed.size() == 1 and foe.get(&"_state") == DEAD and foe.get(&"collision_layer") == 0, "%s : meurt une fois" % foe_name)
	_check([_inventory.call(&"get_gold"), _total_xp()] == [expected["gold"], expected["xp"]],
		"%s : or et expérience (%s)" % [foe_name, [_inventory.call(&"get_gold"), _total_xp()]])
	_check(_quests.call(&"get_quest_progress", "essai") == 1, "%s : compte pour sa quête" % foe_name)
	await _wait(0.1)
	var loots: Array[Node] = _loots()
	_check(loots.size() == 1 and loots[0].get(&"amount") == expected["loot"]
		and _flat((loots[0] as Node3D).global_position - foe.global_position) < 0.1, "%s : butin à ses pieds" % foe_name)
	_check(is_instance_valid(foe) and (foe.get(&"anim_player") as AnimationPlayer).is_playing(), "%s : joue sa mort" % foe_name)
	await _wait(5.0)
	_check(not is_instance_valid(foe), "%s : disparaît" % foe_name)


func _test_death_sound() -> void:
	var foe: Node3D = await _spawn_foe(MUSHNUB, 1.5)
	var played: Dictionary = _audio.get(&"_last_play_msec")
	played.erase("enemy_death")
	_health(foe).call(&"take_damage", 10)
	_check(not played.has("enemy_death"), "un coup non mortel ne joue pas le son de mort")
	_health(foe).call(&"take_damage", 999)
	_check(played.has("enemy_death"), "un ennemi tué joue le son de mort")


func _test_death_stops_attack(scene_path: String) -> void:
	var foe: Node3D = await _spawn_foe(scene_path, FOES[scene_path]["near"])
	var foe_name: String = foe.name
	foe.set(&"loot_drop_chance", 0.0)
	await _wait_attack(foe)
	await _wait(0.05)
	_health(foe).call(&"take_damage", 99999)
	await _wait(5.0)
	_check(_hurts.is_empty(), "%s : mourir annule son attaque (%s)" % [foe_name, _hurts])
	_check(_effects().is_empty(), "%s : rien ne reste au sol (%s)" % [foe_name, _effects()])


func _test_no_loot() -> void:
	var foe: Node3D = await _spawn_foe(MUSHNUB, 19.0)
	foe.set(&"loot_drop_chance", 0.0)
	_health(foe).call(&"take_damage", 99999)
	await _wait(0.1)
	_check(_loots().is_empty(), "pas de butin quand la chance est nulle")


# ── Boss ─────────────────────────────────────────────────

func _test_boss_bar_and_music(scene_path: String) -> void:
	var expected: Dictionary = BOSSES[scene_path]
	var hp: int = FOES[scene_path]["hp"]
	var boss: Node3D = await _spawn_foe(scene_path, float(FOES[scene_path]["aggro"]) + 1.0)
	_audio.call(&"play_music", &"village", 0.0)
	var bar: Array = []
	var defeats: Array[int] = []
	boss.connect(&"boss_hp_changed", func(current: int, max_val: int, boss_name: String) -> void: bar.append([current, max_val, boss_name]))
	boss.connect(&"boss_defeated", func() -> void: defeats.append(1))
	_player.global_position.z -= 1.7
	await _wait(0.1)
	_check(bar == [[hp, hp, expected["name"]]], "%s : barre affichée au début du combat (%s)" % [boss.name, bar])
	_check(_audio.call(&"get_current_music_id") == &"boss", "%s : musique de combat" % boss.name)
	bar.clear()
	_health(boss).call(&"take_damage", 50, _player)
	_check(bar == [[hp - 50, hp, expected["name"]]], "%s : barre mise à jour (%s)" % [boss.name, bar])

	bar.clear()
	boss.set(&"max_chase_distance", 3.0)
	boss.global_position += Vector3(4.0, 0.0, 0.0)
	_player.global_position = FAR_AWAY
	await _wait_until(func() -> bool: return boss.get(&"_state") == IDLE, 4.0)
	_check(bar == [[hp, hp, expected["name"]]], "%s : barre pleine au retour (%s)" % [boss.name, bar])
	_check(_audio.call(&"get_current_music_id") == expected["music"], "%s : musique de l'étage au retour" % boss.name)

	_health(boss).call(&"take_damage", 1, _player)
	_check(_audio.call(&"get_current_music_id") == &"boss", "%s : un coup relance le combat" % boss.name)
	_health(boss).call(&"take_damage", 99999, _player)
	_check(defeats.size() == 1 and _audio.call(&"get_current_music_id") == expected["music"], "%s : victoire annoncée une fois" % boss.name)


func _test_guardian_patterns() -> void:
	var boss: Node3D = await _spawn_foe(GUARDIAN, 3.0)
	await _wait_until(func() -> bool: return _hurts.size() == 1, 3.0)
	await _wait_attack(boss)
	# Assez près pour la frappe de zone, mais à côté de la frappe en ligne.
	var forward: Vector3 = (_player.global_position - boss.global_position).normalized()
	_player.global_position = boss.global_position + forward * 2.0 + forward.cross(Vector3.UP) * 2.0
	await _wait(1.0)
	_check(_hurts == [38], "Gardien : sa deuxième attaque est une ligne (%s)" % [_hurts])
	await _wait_attack(boss)
	_player.global_position = boss.global_position + forward * 2.0 + forward.cross(Vector3.UP) * 2.0
	await _wait(1.0)
	_check(_hurts == [38, 38], "Gardien : la troisième est de nouveau une zone (%s)" % [_hurts])


func _test_lord_volley_from_afar() -> void:
	var boss: Node3D = await _spawn_foe(LORD, 9.0)
	await _wait_until(func() -> bool: return _projectiles().size() > 0, 2.0)
	_check(_projectiles().size() == 5, "Seigneur Squelette : cinq projectiles (%d)" % _projectiles().size())
	_check(_flat(boss.global_position - _player.global_position) > 7.0, "Seigneur Squelette : tire de loin")
	await _wait_until(func() -> bool: return not _hurts.is_empty(), 2.0)
	_check(_hurts == [24], "Seigneur Squelette : dégâts d'un projectile (%s)" % [_hurts])


func _test_lord_patterns() -> void:
	var boss: Node3D = await _spawn_foe(LORD, 3.0)
	await _wait_attack(boss)
	_check(_projectiles().is_empty() and _attack_pause(boss) == 0.85 + 1.9, "Seigneur Squelette : commence par une frappe (%.2f)" % _attack_pause(boss))
	await _wait_until(func() -> bool: return _hurts.size() == 1, 2.0)
	await _wait_attack(boss)
	_check(_attack_pause(boss) == 0.8 + 1.9, "Seigneur Squelette : puis une volée (%.2f)" % _attack_pause(boss))
	await _wait_until(func() -> bool: return _projectiles().size() == 5, 1.5)
	_check(_projectiles().size() == 5, "Seigneur Squelette : volée de près")


func _test_lord_enraged() -> void:
	var boss: Node3D = await _spawn_foe(LORD, 3.0)
	_health(boss).set(&"current_health", 1079)
	await _wait_until(func() -> bool: return _hurts.size() == 1, 2.0)
	await _wait_attack(boss)
	_check(is_equal_approx(_attack_pause(boss), 0.8 + 1.9 * 0.72), "Seigneur Squelette : plus rapide sous la moitié de ses PV (%.2f)" % _attack_pause(boss))


# ── Ennemis ──────────────────────────────────────────────

func _test_brute_slam_radius() -> void:
	for distance: float in [2.4, 2.7]:
		var brute: Node3D = await _spawn_foe(BRUTE, 1.7)
		await _wait_attack(brute)
		_player.global_position = brute.global_position + Vector3(distance, 0.0, 0.0)
		await _wait(0.8)
		_check(_hurts == ([30] if distance < 2.5 else []), "Brute : onde de choc à %.1f m (%s)" % [distance, _hurts])


func _test_mage_distance() -> void:
	var mage: Node3D = await _spawn_foe(MAGE, 11.0)
	await _wait_until(func() -> bool: return mage.get(&"_state") == ATTACK, 3.0)
	_check(absf(_distance(mage) - 9.5) < 0.2, "Mage : s'arrête pour tirer à 9,5 m (%.1f)" % _distance(mage))
	mage = await _spawn_foe(MAGE, 3.0)
	await _wait_until(func() -> bool: return mage.get(&"_state") == ATTACK, 3.0)
	_check(absf(_distance(mage) - 4.5) < 0.2, "Mage : recule jusqu'à 4,5 m avant de tirer (%.1f)" % _distance(mage))


## La main est tendue au plus loin quand le sort part.
func _test_cast_gesture(scene_path: String, cast_time: float) -> void:
	var foe: Node3D = (load(scene_path) as PackedScene).instantiate()
	_world.add_child(foe)
	var anim: AnimationPlayer = foe.get(&"anim_player")
	_check(anim.get_animation("Spellcast_Shoot").resource_path.ends_with("/Spellcast_Shoot.res"), "%s : geste de sort" % foe.name)
	var at_impact: float = cast_time * float(foe.get(&"anim_attack_speed"))
	_check(is_equal_approx(at_impact, 0.3), "%s : le sort part main tendue (%s)" % [foe.name, at_impact])
	foe.queue_free()


func _test_mage_aim_lock() -> void:
	for moves_before_lock: bool in [true, false]:
		var mage: Node3D = await _spawn_foe(MAGE, 7.0)
		await _wait_attack(mage)
		await _wait(0.4 if moves_before_lock else 0.65)
		_player.global_position = mage.global_position + Vector3(7.0, 0.0, 0.0)
		await _wait(1.1)
		_check(_hurts == ([24] if moves_before_lock else []), "Mage : la visée se fige à la fin (%s, %s)" % [moves_before_lock, _hurts])


# ── Outils ───────────────────────────────────────────────

## Place un ennemi à [param distance] devant le joueur, prêt à jouer.
func _spawn_foe(scene_path: String, distance: float) -> Node3D:
	_player = await _spawn_player()
	_hurts.clear()
	_player.get_node("HealthComponent").connect(&"damage_taken", func(amount: int, _attacker: Node3D) -> void: _hurts.append(amount))
	var foe: Node3D = (load(scene_path) as PackedScene).instantiate()
	foe.position = Vector3(0.0, 0.0, -distance)
	_world.add_child(foe)
	for i: int in 3:
		await physics_frame
	return foe


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		await physics_frame


## Compte en images : sans affichage, le jeu va bien plus vite que l'horloge.
func _wait_until(condition: Callable, timeout: float) -> void:
	for i: int in roundi(timeout * 60.0):
		if condition.call():
			return
		await physics_frame


## Attend le début de la prochaine attaque. Le mage n'arme sa recharge qu'au tir : on suit son état.
func _wait_attack(foe: Node3D) -> void:
	if foe.get(&"enemy_id") == "skeleton_mage":
		await _wait_until(func() -> bool: return foe.get(&"_state") == ATTACK, 5.0)
		return
	if _hurts.is_empty() and _attack_pause(foe) > 0.0:
		return
	var previous: float = _attack_pause(foe)
	for i: int in 300:
		await physics_frame
		if _attack_pause(foe) > previous:
			return
		previous = _attack_pause(foe)


## Temps restant avant la prochaine attaque.
func _attack_pause(foe: Node3D) -> float:
	return foe.get(&"_attack_cooldown_left")


func _push(foe: Node3D) -> Vector3:
	return foe.get(&"_knockback_velocity")


func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


func _distance(foe: Node3D) -> float:
	return _flat(foe.global_position - _player.global_position)


func _total_xp() -> int:
	var progression: Resource = load("res://data/progression.tres")
	var total: int = _xp()
	for level: int in range(1, _level()):
		total += int(progression.call(&"get_xp_to_next", level))
	return total


func _hit_animation(scene_path: String) -> StringName:
	return {MUSHNUB: &"HitRecieve", BRUTE: &"HitReact", GUARDIAN: &"HitReact"}.get(scene_path, &"Hit_A")


func _projectiles() -> Array[Node]:
	return _world.get_children().filter(func(node: Node) -> bool:
		return node.get_script() != null and (node.get_script() as Script).resource_path.ends_with("enemy_projectile.gd") and not node.is_queued_for_deletion())


func _loots() -> Array[Node]:
	return _world.get_children().filter(func(node: Node) -> bool: return &"amount" in node)


## Zones au sol, projectiles et autres effets encore présents dans la scène.
func _effects() -> Array[Node]:
	return _world.get_children().filter(func(node: Node) -> bool:
		return node is Node3D and not (node is CharacterBody3D or node is StaticBody3D or node is NavigationRegion3D
			or node is Label3D or node.is_queued_for_deletion() or &"amount" in node))
