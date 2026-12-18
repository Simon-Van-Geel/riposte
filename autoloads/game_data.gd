## Global singleton that exposes the weapon catalogue to every script.
##
## Register this node as an Autoload named "GameData" in
## Project → Project Settings → Globals → Autoload.
## Path: res://autoloads/game_data.gd
##
## Usage anywhere in the project:
##   var swords := GameData.weapon_db.get_weapons_for_floor(3)
extends Node

## Path to the .tres asset created in the Inspector.
const WEAPON_DB_PATH: String = "res://data/weapon_database.tres"
const WEAPON_PATHS: PackedStringArray = [
	"res://data/weapons/epee_basique.tres",
	"res://data/weapons/sword_floor1_mid.tres",
	"res://data/weapons/sword_floor1_boss.tres",
	"res://data/weapons/sword_floor2_mid.tres",
	"res://data/weapons/sword_floor2_boss.tres",
]
const QUEST_PATHS: PackedStringArray = [
	"res://data/quests/test_mannequin.tres",
	"res://data/quests/quest_brutes.tres",
	"res://data/quests/quest_f1_mushnub.tres",
	"res://data/quests/quest_f1_orc.tres",
	"res://data/quests/quest_f1_boss.tres",
	"res://data/quests/quest_f2_warrior.tres",
	"res://data/quests/quest_f2_mage.tres",
	"res://data/quests/quest_f2_boss.tres",
]
const FLOOR1_QUEST_CHAIN_PATHS: PackedStringArray = [
	"res://data/quests/quest_f1_mushnub.tres",
	"res://data/quests/quest_f1_orc.tres",
	"res://data/quests/quest_f1_boss.tres",
]
const FLOOR2_QUEST_CHAIN_PATHS: PackedStringArray = [
	"res://data/quests/quest_f2_warrior.tres",
	"res://data/quests/quest_f2_mage.tres",
	"res://data/quests/quest_f2_boss.tres",
]
const FLOOR_DEFINITIONS: Array = [
	{
		"index": 1,
		"id": "floor_1",
		"title": "[TODO: Etage 1 - Clairiere]",
		"scene_path": "res://floor_1.tscn",
		"recommended_level": 1,
	},
	{
		"index": 2,
		"id": "floor_2",
		"title": "[TODO: Etage 2 - Ruines]",
		"scene_path": "res://floor_2.tscn",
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
var floor1_quest_chain: Array[QuestData] = []
var floor2_quest_chain: Array[QuestData] = []
var equipped_weapon: WeaponData = null
var floors: Array[Dictionary] = []
var _floors_by_index: Dictionary = {}


func _ready() -> void:
	if ResourceLoader.exists(WEAPON_DB_PATH):
		weapon_db = load(WEAPON_DB_PATH) as WeaponDatabase
	if weapon_db == null:
		push_warning("GameData: failed to load WeaponDatabase at '%s'" % WEAPON_DB_PATH)

	_load_weapons()
	_load_quests()
	_load_floors()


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


## Returns the ordered Floor 1 quest chain ([QuestData] array).
func get_floor1_quest_chain() -> Array[QuestData]:
	return floor1_quest_chain.duplicate()


## Returns the ordered Floor 2 quest chain ([QuestData] array).
func get_floor2_quest_chain() -> Array[QuestData]:
	return floor2_quest_chain.duplicate()


## Returns the combined Floor 1 -> Floor 2 progression quest chain without duplicates.
func get_progression_quests() -> Array[QuestData]:
	var result: Array[QuestData] = []
	var seen_ids: Dictionary = {}
	for quest: QuestData in floor1_quest_chain:
		if quest == null or quest.quest_id.is_empty() or seen_ids.has(quest.quest_id):
			continue
		seen_ids[quest.quest_id] = true
		result.append(quest)
	for quest: QuestData in floor2_quest_chain:
		if quest == null or quest.quest_id.is_empty() or seen_ids.has(quest.quest_id):
			continue
		seen_ids[quest.quest_id] = true
		result.append(quest)
	return result


## Returns all registered floors sorted by ascending [code]index[/code].
func get_floors() -> Array[Dictionary]:
	if floors.is_empty():
		_load_floors()
	var result: Array[Dictionary] = []
	for floor_entry: Dictionary in floors:
		result.append(floor_entry.duplicate(true))
	return result


## Returns the floor definition matching [param floor_index], or an empty [Dictionary] if not found.
func get_floor_by_index(floor_index: int) -> Dictionary:
	if _floors_by_index.is_empty():
		_load_floors()
	if _floors_by_index.has(floor_index):
		return (_floors_by_index[floor_index] as Dictionary).duplicate(true)
	return {}


func _load_floors() -> void:
	floors.clear()
	_floors_by_index.clear()

	for raw_entry: Variant in FLOOR_DEFINITIONS:
		if not (raw_entry is Dictionary):
			continue
		var entry: Dictionary = (raw_entry as Dictionary).duplicate(true)
		var floor_index: int = int(entry.get("index", 0))
		if floor_index <= 0:
			continue
		floors.append(entry)
		_floors_by_index[floor_index] = entry

	floors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("index", 0)) < int(b.get("index", 0))
	)


func _load_weapons() -> void:
	weapons.clear()
	weapons_by_id.clear()

	for path: String in WEAPON_PATHS:
		if not ResourceLoader.exists(path):
			push_warning("GameData: missing weapon resource at '%s'" % path)
			continue
		var weapon: WeaponData = load(path) as WeaponData
		if weapon == null:
			push_warning("GameData: failed to load WeaponData at '%s'" % path)
			continue
		weapons.append(weapon)
		var stem: String = path.get_file().get_basename()
		weapons_by_id[stem] = weapon
		weapons_by_id[path] = weapon
		var display_name: String = String(weapon.name)
		if not display_name.is_empty():
			weapons_by_id[display_name] = weapon

	if equipped_weapon == null and not weapons.is_empty():
		equipped_weapon = weapons[0]


func _load_quests() -> void:
	quests.clear()
	quests_by_id.clear()
	floor1_quest_chain.clear()
	floor2_quest_chain.clear()

	var quests_by_path: Dictionary = {}
	for path: String in QUEST_PATHS:
		if not ResourceLoader.exists(path):
			push_warning("GameData: missing quest resource at '%s'" % path)
			continue
		var quest: QuestData = load(path) as QuestData
		if quest == null:
			push_warning("GameData: failed to load QuestData at '%s'" % path)
			continue
		quests.append(quest)
		quests_by_path[path] = quest
		if not quest.quest_id.is_empty():
			quests_by_id[quest.quest_id] = quest

	for chain_path: String in FLOOR1_QUEST_CHAIN_PATHS:
		var chain_quest: QuestData = quests_by_path.get(chain_path, null) as QuestData
		if chain_quest == null and ResourceLoader.exists(chain_path):
			chain_quest = load(chain_path) as QuestData
		if chain_quest != null:
			floor1_quest_chain.append(chain_quest)

	for chain_path: String in FLOOR2_QUEST_CHAIN_PATHS:
		var chain_quest: QuestData = quests_by_path.get(chain_path, null) as QuestData
		if chain_quest == null and ResourceLoader.exists(chain_path):
			chain_quest = load(chain_path) as QuestData
		if chain_quest != null:
			floor2_quest_chain.append(chain_quest)
