## Centralized registry of every weapon in the game.
##
## Holds an exported array of [WeaponData] resources, indexed by GameData.
## Create a single .tres file (e.g. res://data/weapon_database.tres),
## populate it in the Inspector, then reference it from an Autoload.
class_name WeaponDatabase
extends Resource

# ── Data ─────────────────────────────────────────────────
## Master list of all weapons.  Drag-and-drop .tres files here
## in the Inspector to populate the catalogue.
@export var weapons: Array[WeaponData] = []
