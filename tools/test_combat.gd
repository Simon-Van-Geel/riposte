## Teste le combat avec les vraies scènes : épée, enchaînement, esquive et squelettes.
## Usage : godot --headless --path . --script res://tools/test_combat.gd
## À lancer avec un APPDATA temporaire : le test s'arrête s'il trouve une sauvegarde.
## Code de sortie : 0 si tout est valide, 1 sinon.
extends SceneTree

const PLAYER_SCENE: String = "res://entities/player/player.tscn"
const BOSS_SWORD: String = "res://data/weapons/sword_floor2_boss.tres"
const GOLD: Color = Color("#ffd24d")

var _failures: int = 0
var _checked: int = 0
var _world: Node3D = null


func _initialize() -> void:
	# Les scripts du jeu dépendent des autoloads : ils sont chargés après leur démarrage.
	await process_frame
	if FileAccess.file_exists("user://savegame.save"):
		printerr("[test_combat] ÉCHEC : sauvegarde présente, relance avec un APPDATA temporaire.")
		quit(1)
		return

	await _test_sword_follows_weapon()
	await _test_sword_tint_survives_flash()

	await _reset_world()
	print("[test_combat] %d vérifications, %d échec(s)." % [_checked, _failures])
	quit(1 if _failures > 0 or _checked == 0 else 0)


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


# ── Outils ───────────────────────────────────────────────

func _check(condition: bool, label: String) -> void:
	_checked += 1
	if not condition:
		_failures += 1
		printerr("[test_combat] ÉCHEC : %s" % label)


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

	var player: Node3D = (load(PLAYER_SCENE) as PackedScene).instantiate()
	player.set(&"debug_log", false)
	player.position = Vector3(0.0, 1.0, 0.0)
	_world.add_child(player)
	await physics_frame
	await physics_frame
	return player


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
