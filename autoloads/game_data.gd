## Global singleton that exposes the weapon catalogue to every script.
##
## Registered as the first Autoload, so every other manager can rely on it.
## Weapons come from data/weapon_database.tres, quests and floors from the lists below.
##
## Usage anywhere in the project:
##   var weapon := GameData.get_weapon("epee_basique")
extends Node

## Weapon catalogue, editable in the Inspector: add new weapons there.
const WEAPON_DB_PATH: String = "res://data/weapon_database.tres"
## Quêtes de la progression, étage par étage, dans l'ordre où les PNJ les donnent.
## Garder Array[Array] : Godot 4.7.2 plante avec une constante Array[PackedStringArray].
const FLOOR_QUEST_CHAINS: Array[Array] = [
	[
		"res://data/quests/quest_f1_mushnub.tres",
		"res://data/quests/quest_f1_orc.tres",
		"res://data/quests/quest_f1_boss.tres",
	],
	[
		"res://data/quests/quest_f2_warrior.tres",
		"res://data/quests/quest_f2_mage.tres",
		"res://data/quests/quest_f2_boss.tres",
	],
]
## Quêtes que plus personne ne donne, gardées pour les anciennes sauvegardes.
const LEGACY_QUEST_PATHS: PackedStringArray = [
	"res://data/quests/test_mannequin.tres",
	"res://data/quests/quest_brutes.tres",
]
## Étages, dans l'ordre.
const FLOOR_DEFINITIONS: Array = [
	{
		"index": 1,
		"id": "floor_1",
		"title": "Etage 1 - Clairiere",
		"scene_path": "res://scenes/floor_1.tscn",
		"recommended_level": 1,
	},
	{
		"index": 2,
		"id": "floor_2",
		"title": "Etage 2 - Ruines",
		"scene_path": "res://scenes/floor_2.tscn",
		"recommended_level": 4,
	},
]

## The loaded weapon catalogue — available from any script via
## [code]GameData.weapon_db[/code].
var weapon_db: WeaponDatabase
var weapons: Array[WeaponData] = []
var weapons_by_id: Dictionary = {}
var quests: Array[QuestData] = []
var quests_by_id: Dictionary = {}
## Quêtes de [constant FLOOR_QUEST_CHAINS], tous étages confondus.
var progression_quests: Array[QuestData] = []


func _ready() -> void:
	if ResourceLoader.exists(WEAPON_DB_PATH):
		weapon_db = load(WEAPON_DB_PATH) as WeaponDatabase
	if weapon_db == null:
		push_warning("GameData: failed to load WeaponDatabase at '%s'" % WEAPON_DB_PATH)

	_load_weapons()
	_load_quests()


## Returns the [WeaponData] matching an id, resource path, or weapon name, or [code]null[/code].
func get_weapon(weapon_id: String) -> WeaponData:
	if weapon_id.is_empty():
		return null
	if weapons_by_id.has(weapon_id):
		return weapons_by_id[weapon_id] as WeaponData
	return null


## Returns a snapshot array of all registered [WeaponData] assets.
func get_all_weapons() -> Array[WeaponData]:
	return weapons.duplicate()


## Returns the [QuestData] matching [param quest_id], or [code]null[/code].
func get_quest(quest_id: String) -> QuestData:
	if quest_id.is_empty():
		return null
	if quests_by_id.has(quest_id):
		return quests_by_id[quest_id] as QuestData
	return null


## Returns a snapshot array of all registered [QuestData] assets.
func get_all_quests() -> Array[QuestData]:
	return quests.duplicate()


## Returns the quests of every floor, in the order NPCs give them.
func get_progression_quests() -> Array[QuestData]:
	return progression_quests.duplicate()


## Returns every floor, in order.
func get_floors() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for floor_entry: Dictionary in FLOOR_DEFINITIONS:
		result.append(floor_entry.duplicate(true))
	return result


## Faux pour un étage qui n'est pas encore construit.
func has_floor(floor_index: int) -> bool:
	return FLOOR_DEFINITIONS.any(func(floor_entry: Dictionary) -> bool: return floor_entry["index"] == floor_index)


func _load_weapons() -> void:
	if weapon_db == null:
		return

	for weapon: WeaponData in weapon_db.weapons:
		if weapon == null:
			push_warning("GameData: empty weapon slot in '%s'" % WEAPON_DB_PATH)
			continue
		var path: String = weapon.resource_path
		weapons.append(weapon)
		var stem: String = path.get_file().get_basename()
		weapons_by_id[stem] = weapon
		weapons_by_id[path] = weapon
		var display_name: String = String(weapon.name)
		if not display_name.is_empty():
			weapons_by_id[display_name] = weapon


func _load_quests() -> void:
	for chain: Array in FLOOR_QUEST_CHAINS:
		for path: String in chain:
			var quest: QuestData = _load_quest(path)
			if quest != null:
				progression_quests.append(quest)
	for path: String in LEGACY_QUEST_PATHS:
		_load_quest(path)


func _load_quest(path: String) -> QuestData:
	var quest: QuestData = load(path) as QuestData
	if quest == null:
		push_warning("GameData: failed to load QuestData at '%s'" % path)
		return null
	quests.append(quest)
	quests_by_id[quest.quest_id] = quest
	return quest
