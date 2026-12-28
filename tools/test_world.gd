## Vérifie ce qui entoure le combat : menus, PNJ, quêtes, portails et fin de boss.
##
## Refuse de démarrer si une sauvegarde existe : lance-le avec un APPDATA temporaire.
## Usage : godot --headless --fixed-fps 60 --path . --script res://tools/test_world.gd
extends "res://tools/test_assassin.gd"

const MAIN_MENU: String = "res://ui/main_menu.tscn"
const PAUSE_MENU: String = "res://ui/pause_menu.tscn"
const NPC_SCENE: String = "res://entities/npcs/npc.tscn"
const BLACKSMITH_SCENE: String = "res://entities/npcs/blacksmith.tscn"
const PORTAL_SCENE: String = "res://world/portal.tscn"
const GUARDIAN_SCENE: String = "res://entities/bosses/boss_guardian.tscn"
const FOE_SCENES: PackedStringArray = [
	"res://entities/enemies/enemy.tscn", "res://entities/enemies/enemy_brute.tscn",
	"res://entities/enemies/enemy_skeleton.tscn", "res://entities/enemies/enemy_skeleton_mage.tscn",
	GUARDIAN_SCENE, BOSS_SCENE,
]
const SETTINGS_FILE: String = "user://settings.cfg"
const QUEST_ORDER: PackedStringArray = [
	"quest_f1_mushnub", "quest_f1_orc", "quest_f1_boss",
	"quest_f2_warrior", "quest_f2_mage", "quest_f2_boss",
]

var _quests: Node
var _inventory: Node
var _audio: Node


func _run_tests() -> void:
	_suite = "test_world"
	_state = root.get_node("PlayerState")
	_save = root.get_node("SaveManager")
	_sps = root.get_node("SPManager")
	_quests = root.get_node("QuestManager")
	_inventory = root.get_node("InventoryManager")
	_audio = root.get_node("AudioManager")

	await _test_audio_settings(MAIN_MENU)
	await _test_audio_settings(PAUSE_MENU)
	await _test_main_menu()
	await _test_pause_menu()
	await _test_npc_idle(NPC_SCENE)
	await _test_npc_idle(BLACKSMITH_SCENE)
	await _test_quest_chain()
	await _test_floor_npc_quests()
	await _test_npc_label_and_marker()
	await _test_blacksmith()
	await _test_overlapping_npcs()
	await _test_quest_tracker()
	_test_quest_rewards()
	_test_legacy_quests()
	await _test_locked_portal()
	await _test_floor_selector()
	await _test_scene_music()
	await _test_boss_victory(GUARDIAN_SCENE, 2, "Etage 2 débloqué")
	await _test_boss_victory(BOSS_SCENE, 2, "Etage suivant debloque !")
	await _test_boss_victory(BOSS_SCENE, 3, "La suite du donjon n'est pas encore ouverte")
	_save.call(&"reset_save")


# ── Menus ────────────────────────────────────────────────

func _test_audio_settings(menu_path: String) -> void:
	await _spawn_player()
	var menu: Node = _add(menu_path)
	_audio.call(&"set_master_volume", 0.5)
	_audio.call(&"set_sfx_volume", 0.25)
	_save.call(&"set_music_volume", 0.75)
	if menu_path == PAUSE_MENU:
		menu.call(&"open_menu")
	else:
		_press_button(menu, "OptionsButton")

	var master: HSlider = _find(menu, "MasterSlider")
	var sfx: HSlider = _find(menu, "SfxSlider")
	var music: HSlider = _find(menu, "MusicSlider")
	_check([master.value, sfx.value, music.value] == [0.5, 0.25, 0.75],
		"%s : les curseurs suivent les volumes (%s)" % [menu.name, [master.value, sfx.value, music.value]])
	_check(_volume_texts(menu) == ["Volume Général : 50%", "Volume Effets (SFX) : 25%", "Volume Musique : 75%"],
		"%s : textes des volumes (%s)" % [menu.name, _volume_texts(menu)])

	master.value = 0.3
	sfx.value = 0.0
	music.value = 0.6
	_check([_audio.call(&"get_master_volume"), _audio.call(&"get_sfx_volume"), _save.call(&"get_music_volume")] == [0.3, 0.0, 0.6],
		"%s : bouger un curseur change le volume" % menu.name)
	_check(_volume_texts(menu) == ["Volume Général : 30%", "Volume Effets (SFX) : 0%", "Volume Musique : 60%"],
		"%s : les textes suivent les curseurs (%s)" % [menu.name, _volume_texts(menu)])

	for slider: HSlider in [master, sfx, music]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_FILE))
		slider.drag_ended.emit(false)
		_check(not FileAccess.file_exists(SETTINGS_FILE), "%s : rien à enregistrer sans changement" % slider.name)
		slider.drag_ended.emit(true)
		_check(_saved_volumes() == [0.3, 0.0, 0.6], "%s : volumes enregistrés (%s)" % [slider.name, _saved_volumes()])

	paused = false
	_audio.call(&"set_master_volume", 1.0)
	_audio.call(&"set_sfx_volume", 1.0)
	_save.call(&"set_music_volume", 0.7)


func _test_main_menu() -> void:
	await _spawn_player()
	var menu: Node = _add(MAIN_MENU)
	_check((_find(menu, "ContinueButton") as Button).disabled, "pas de « Continuer » sans sauvegarde")
	_save.call(&"save_game")
	menu = _add(MAIN_MENU)
	_check(not (_find(menu, "ContinueButton") as Button).disabled, "« Continuer » avec une sauvegarde")
	_press_button(menu, "NewGameButton")
	_check((_find(menu, "ConfirmOverlay") as Control).visible, "une nouvelle partie demande confirmation")
	_press_button(menu, "ConfirmCancelButton")
	_check(not (_find(menu, "ConfirmOverlay") as Control).visible and FileAccess.file_exists(SAVE_FILE),
		"annuler garde la sauvegarde")


func _test_pause_menu() -> void:
	await _spawn_player()
	var menu: Node = _add(PAUSE_MENU)
	await _press(KEY_ESCAPE)
	_check(paused and menu.get(&"visible"), "Échap ouvre la pause")
	_press_button(menu, "SaveButton")
	_check(FileAccess.file_exists(SAVE_FILE) and (_find(menu, "SaveFeedbackLabel") as Label).text == "Sauvegardé !",
		"le bouton de sauvegarde enregistre la partie")
	await _press(KEY_ESCAPE)
	_check(not paused and not menu.get(&"visible"), "Échap ferme la pause")
	_state.set(&"is_dead", true)
	menu.call(&"open_menu")
	_state.set(&"is_dead", false)
	_check(not paused and not menu.get(&"visible"), "pas de pause pendant la mort")


# ── PNJ et quêtes ────────────────────────────────────────

func _test_npc_idle(scene_path: String) -> void:
	await _spawn_player()
	var npc: Node = _add(scene_path)
	var anim_player: AnimationPlayer = npc.find_children("*", "AnimationPlayer", true, false)[0]
	_check(anim_player.is_playing() and anim_player.current_animation == "Idle_A"
		and anim_player.get_animation("Idle_A").loop_mode == Animation.LOOP_LINEAR,
		"%s : animation au repos en boucle" % npc.name)


func _test_quest_chain() -> void:
	await _spawn_player()
	var npc: Node = _add(NPC_SCENE)
	var given: PackedStringArray = []
	for i: int in QUEST_ORDER.size():
		npc.call(&"_interact")
		var active: Array = _quests.call(&"get_active_quests")
		if active.is_empty():
			break
		var quest: Resource = active[0]
		given.append(quest.get(&"quest_id"))
		npc.call(&"_interact")
		_check((_quests.call(&"get_active_quests") as Array).size() == 1, "une seule quête à la fois")
		_finish(quest)
		npc.call(&"_interact")
		if quest.get(&"quest_id") == "quest_f1_boss":
			npc.call(&"_interact")
			_check((_quests.call(&"get_active_quests") as Array).is_empty(), "les quêtes de l'étage 2 attendent son ouverture")
			_state.call(&"unlock_floor", 2)
	_check(given == QUEST_ORDER, "ordre des quêtes du village (%s)" % given)
	_check(FileAccess.file_exists(SAVE_FILE), "rendre une quête sauvegarde la partie")
	npc.call(&"_interact")
	_check((_quests.call(&"get_active_quests") as Array).is_empty(), "plus de quête à la fin")


func _test_floor_npc_quests() -> void:
	await _spawn_player()
	_state.call(&"unlock_floor", 2)
	var npc: Node = (load(NPC_SCENE) as PackedScene).instantiate()
	npc.set(&"assigned_quest_ids", Array(["quest_f2_mage", "inconnue", "quest_f1_mushnub"], TYPE_STRING, &"", null))
	_world.add_child(npc)
	npc.call(&"_interact")
	var active: Array = _quests.call(&"get_active_quests")
	_check(active.size() == 1 and (active[0] as Resource).get(&"quest_id") == "quest_f1_mushnub",
		"un PNJ d'étage ne donne que ses quêtes, une fois débloquées")


func _test_npc_label_and_marker() -> void:
	var player: Node3D = await _spawn_player()
	player.global_position = Vector3(10.0, 1.0, 0.0)
	await physics_frame
	var npc: Node3D = _add(NPC_SCENE)
	var label: Label3D = npc.get_node("Label3D")
	var marker: Node = npc.get_node("QuestIndicator")
	await physics_frame
	_check(label.text == "Maître des Quêtes" and marker.get(&"_current_state") == &"available", "PNJ de loin : son nom et un repère")
	player.global_position = Vector3(1.5, 1.0, 0.0)
	await create_timer(0.1).timeout
	_check(label.text == "Maître des Quêtes\n[E] Parler", "PNJ de près : invitation à parler (%s)" % label.text)
	await _press(KEY_E)
	_check(_quests.call(&"is_quest_active", QUEST_ORDER[0]) and marker.get(&"_current_state") == &"in_progress", "E prend la quête")
	_finish(load("res://data/quests/%s.tres" % QUEST_ORDER[0]))
	_check(label.text == "Maître des Quêtes\n[E] Rendre la quête" and marker.get(&"_current_state") == &"ready", "quête prête à rendre")
	player.global_position = Vector3(10.0, 1.0, 0.0)
	await create_timer(0.1).timeout
	_check(label.text == "Maître des Quêtes", "le texte s'efface en s'éloignant")
	await _press(KEY_E)
	_check(_quests.call(&"is_quest_active", QUEST_ORDER[0]), "E ne fait rien de loin")


func _test_blacksmith() -> void:
	var player: Node3D = await _spawn_player()
	_inventory.call(&"add_resource", "minerai", 3)
	_inventory.call(&"add_gold", 200)
	player.global_position = Vector3(1.5, 1.0, 0.0)
	var smith: Node3D = _add(BLACKSMITH_SCENE)
	await create_timer(0.1).timeout
	var label: Label3D = smith.get_node("Label3D")
	_check(label.text == "Forgeron (3 minerai | 200 or)\n[E] Arme (+0) : 1 minerai(s)\n[F] Armure (+0, 100 PV) : 1 minerai(s)\n[G] Acheter Palier 2 (22.5 DMG) : 150 or",
		"offre du forgeron (%s)" % label.text)
	await _press(KEY_E)
	await _press(KEY_F)
	await _press(KEY_G)
	_check(_inventory.get(&"weapon_upgrade_level") == 1 and _state.get(&"armor_level") == 1, "E et F améliorent l'arme et l'armure")
	_check((_inventory.get(&"equipped_weapon") as Resource).resource_path.ends_with("sword_floor1_mid.tres")
		and _inventory.call(&"get_gold") == 50, "G achète l'arme suivante")
	_check(label.text == "Forgeron (1 minerai | 50 or)\n[E] Arme (+1) : 2 minerai(s)\n[F] Armure (+1, 125 PV) : 2 minerai(s)\n[G] Acheter Palier 3 (32.0 DMG) : 400 or",
		"offre mise à jour (%s)" % label.text)
	await _press(KEY_G)
	_check(_inventory.call(&"get_gold") == 50, "pas d'achat sans assez d'or")
	player.global_position = Vector3(10.0, 1.0, 0.0)
	await create_timer(0.1).timeout
	_check(label.text == "Forgeron\nArme +1 | Armure +1", "forgeron de loin (%s)" % label.text)


## Au village, les deux PNJ sont si proches que leurs zones se chevauchent.
func _test_overlapping_npcs() -> void:
	var player: Node3D = await _spawn_player()
	_inventory.call(&"add_resource", "minerai", 5)
	player.global_position = Vector3(1.5, 1.0, 0.9)
	var npc: Node3D = _add(NPC_SCENE)
	var smith: Node3D = (load(BLACKSMITH_SCENE) as PackedScene).instantiate()
	smith.position = Vector3(0.0, 0.0, 2.5)
	_world.add_child(smith)
	var npc_label: Label3D = npc.get_node("Label3D")
	var smith_label: Label3D = smith.get_node("Label3D")
	await create_timer(0.1).timeout
	_check(npc_label.text.contains("[E]") and not smith_label.text.contains("[E]"), "zones communes : seul le PNJ le plus proche invite")
	await _press(KEY_E)
	_check(_quests.call(&"is_quest_active", QUEST_ORDER[0]) and _inventory.get(&"weapon_upgrade_level") == 0,
		"zones communes : E parle au PNJ le plus proche")

	player.global_position = Vector3(1.5, 1.0, 1.6)
	await create_timer(0.1).timeout
	_check(smith_label.text.contains("[E]") and not npc_label.text.contains("[E]"), "zones communes : l'invitation change en marchant")
	await _press(KEY_E)
	_check(_inventory.get(&"weapon_upgrade_level") == 1, "zones communes : E améliore l'arme près du forgeron")

	npc.queue_free()
	smith.position = Vector3(0.0, 0.0, 3.0)
	await create_timer(0.1).timeout
	_check(smith_label.text.contains("[E]"), "un PNJ disparu ne garde pas la place")


## Le suivi de quête montre le nom de l'ennemi, le même que dans sa scène, pas son identifiant.
func _test_quest_tracker() -> void:
	await _spawn_player()
	var hud: Node = _add("res://ui/hud.tscn")
	var status: Label = _find(hud, "QuestStatusLabel")
	var names: Dictionary = {}
	for path: String in FOE_SCENES:
		var foe: Node = (load(path) as PackedScene).instantiate()
		names[foe.get(&"enemy_id")] = foe.get(&"boss_name") if foe.get(&"boss_name") != null else foe.get(&"display_name")
		foe.free()
	for quest_id: String in QUEST_ORDER:
		var quest: Resource = load("res://data/quests/%s.tres" % quest_id)
		_quests.emit_signal(&"quest_updated", quest, 0, quest.get(&"required_amount"))
		_check(status.text == "%s : 0 / %d" % [names.get(quest.get(&"target_id")), quest.get(&"required_amount")],
			"suivi de %s (%s)" % [quest_id, status.text])


func _test_quest_rewards() -> void:
	_new_game()
	var quest: Resource = load("res://data/quests/quest_f1_orc.tres").duplicate()
	quest.set(&"prerequisite_quest_id", "")
	quest.set(&"reward_mineral_amount", 4)
	_quests.call(&"start_quest", quest)
	_check(not _quests.call(&"turn_in_quest", "quest_f1_orc"), "une quête inachevée ne se rend pas")
	_finish(quest)
	_check(_quests.call(&"turn_in_quest", "quest_f1_orc"), "une quête finie se rend")
	_check([_inventory.call(&"get_gold"), _inventory.call(&"get_resource", "minerai"), _level(), _xp()] == [80, 4, 2, 150],
		"or, minerai et expérience de la quête")
	_check(_sps.call(&"is_sp_unlocked", "sp_guerrier"), "spécialisation de la quête")


func _test_legacy_quests() -> void:
	_new_game()
	_write_save(func(data: Dictionary) -> void:
		data["quests"] = {
			"completed": ["chasse_mannequin", {"quest_id": "disparue"}],
			"active": [{"resource_path": "res://data/quests/quest_brutes.tres", "progress": 2}],
		}
	)
	_save.call(&"load_game")
	_check(_quests.call(&"is_quest_completed", "chasse_mannequin") and _quests.call(&"get_quest_progress", "chasse_brutes") == 2,
		"les quêtes des anciennes parties se chargent")
	_check((_quests.call(&"get_completed_quests") as Array).size() == 1, "une quête disparue est ignorée")


# ── Monde ────────────────────────────────────────────────

func _test_locked_portal() -> void:
	await _spawn_player()
	var portal: Area3D = (load(PORTAL_SCENE) as PackedScene).instantiate()
	portal.set(&"locked_until_floor", 2)
	portal.position = Vector3(12.0, 0.0, 0.0)
	_world.add_child(portal)
	await physics_frame
	_check(not portal.visible and not portal.monitoring, "portail fermé avant le boss")
	_state.call(&"unlock_floor", 2)
	await physics_frame
	_check(portal.visible and portal.monitoring, "portail ouvert une fois l'étage débloqué")


func _test_floor_selector() -> void:
	var player: Node3D = await _spawn_player()
	var portal: Area3D = (load(PORTAL_SCENE) as PackedScene).instantiate()
	portal.set(&"use_floor_selector", true)
	portal.position = Vector3(12.0, 0.0, 0.0)
	_world.add_child(portal)
	portal.call(&"_on_body_entered", player)
	var buttons: Array[Node] = _find(portal, "FloorsVBox").get_children()
	_check(buttons.size() == 2 and not (buttons[0] as Button).disabled and (buttons[1] as Button).disabled,
		"choix de l'étage : le deuxième est fermé")
	_check(paused, "le choix de l'étage met le jeu en pause")
	await _press(KEY_ESCAPE)
	await process_frame
	_check(not paused and portal.find_child("FloorsVBox", true, false) == null, "Échap ferme le choix de l'étage")


func _test_scene_music() -> void:
	await _spawn_player()
	var music: Node = (load("res://world/scene_music.gd") as Script).new()
	music.set(&"track_id", &"floor_2")
	_world.add_child(music)
	_check(_audio.call(&"get_current_music_id") == &"floor_2", "la scène lance sa musique")


func _test_boss_victory(scene_path: String, next_floor: int, banner_text: String) -> void:
	for first_time: bool in [true, false]:
		if first_time:
			await _spawn_player()
		var boss: Node3D = (load(scene_path) as PackedScene).instantiate()
		boss.position = Vector3(8.0, 0.0, 0.0)
		boss.set(&"unlocks_floor_index", next_floor)
		_world.add_child(boss)
		await physics_frame
		var gold: int = _inventory.call(&"get_gold")
		var boss_name: String = boss.name
		_health(boss).call(&"take_damage", 999999)
		await physics_frame
		var banner: Node = _world.find_child("FloorUnlockBanner", true, false)
		if not first_time:
			_check(banner == null, "%s : pas de message la deuxième fois" % boss_name)
			continue
		_check(_state.call(&"is_floor_unlocked", next_floor) and _inventory.call(&"get_gold") > gold and _xp() + _level() > 1,
			"%s : étage, or et expérience" % boss_name)
		_check(banner != null and (banner.find_children("*", "Label", true, false)[0] as Label).text == banner_text,
			"%s : message d'étage débloqué" % boss_name)
		_check(FileAccess.file_exists(SAVE_FILE), "%s : partie sauvegardée" % boss_name)
		await create_timer(3.3).timeout
		_check(_world.find_child("FloorUnlockBanner", true, false) == null, "%s : le message s'efface" % boss_name)


# ── Outils ───────────────────────────────────────────────

func _add(scene_path: String) -> Node:
	var node: Node = (load(scene_path) as PackedScene).instantiate()
	_world.add_child(node)
	return node


func _find(parent: Node, node_name: String) -> Node:
	return parent.find_child(node_name, true, false)


func _press_button(menu: Node, button_name: String) -> void:
	(_find(menu, button_name) as Button).pressed.emit()


func _volume_texts(menu: Node) -> Array:
	return ["MasterVolumeLabel", "SfxVolumeLabel", "MusicVolumeLabel"].map(
		func(label_name: String) -> String: return (_find(menu, label_name) as Label).text)


func _saved_volumes() -> Array:
	var config := ConfigFile.new()
	config.load(SETTINGS_FILE)
	return ["master_volume", "sfx_volume", "music_volume"].map(
		func(key: String) -> float: return config.get_value("audio", key, -1.0))


## Atteint l'objectif d'une quête en cours.
func _finish(quest: Resource) -> void:
	for i: int in quest.get(&"required_amount"):
		_quests.call(&"notify_enemy_killed", quest.get(&"target_id"))
