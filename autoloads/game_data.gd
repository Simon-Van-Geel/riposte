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

## The loaded weapon catalogue — available from any script via
## [code]GameData.weapon_db[/code].
var weapon_db: WeaponDatabase


func _ready() -> void:
	weapon_db = load(WEAPON_DB_PATH) as WeaponDatabase
	if weapon_db == null:
		push_error("GameData: failed to load WeaponDatabase at '%s'" % WEAPON_DB_PATH)
