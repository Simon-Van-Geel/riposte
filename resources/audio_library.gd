## Resource holding all SFX AudioStream slots for the game.
##
## Leave slots empty (null) until CC0 .wav/.ogg assets are assigned in the Inspector.
class_name AudioLibrary
extends Resource

@export_group("Combat")
@export var hit: AudioStream = null
@export var swing: AudioStream = null
@export var player_hurt: AudioStream = null
@export var boss_slam: AudioStream = null
@export var guard: AudioStream = null
@export var guard_block: AudioStream = null
@export var enemy_death: AudioStream = null
@export var player_death: AudioStream = null

@export_group("Skills")
@export var skill_aoe: AudioStream = null
@export var skill_dash: AudioStream = null
@export var skill_projectile: AudioStream = null
@export var skill_teleport: AudioStream = null

@export_group("Interactions & UI")
@export var loot_pickup: AudioStream = null
@export var forge_upgrade: AudioStream = null
@export var potion_drink: AudioStream = null
@export var fountain_heal: AudioStream = null
@export var ui_click: AudioStream = null
@export var level_up: AudioStream = null
@export var footstep: AudioStream = null

@export_group("Music")
@export var music_menu: AudioStream = null
@export var music_village: AudioStream = null
@export var music_floor_1: AudioStream = null
@export var music_floor_2: AudioStream = null
@export var music_boss: AudioStream = null


## Returns the AudioStream matching [param sfx_id], or null if unknown or unassigned.
func get_stream(sfx_id: String) -> AudioStream:
	match sfx_id:
		"hit":
			return hit
		"swing":
			return swing
		"skill_aoe":
			return skill_aoe
		"skill_dash":
			return skill_dash
		"skill_projectile":
			return skill_projectile
		"skill_teleport":
			return skill_teleport
		"loot_pickup":
			return loot_pickup
		"forge_upgrade":
			return forge_upgrade
		"potion_drink":
			return potion_drink
		"fountain_heal":
			return fountain_heal
		"player_hurt":
			return player_hurt
		"boss_slam":
			return boss_slam
		"guard":
			return guard
		"guard_block":
			return guard_block
		"enemy_death":
			return enemy_death
		"player_death":
			return player_death
		"ui_click":
			return ui_click
		"level_up":
			return level_up
		"footstep":
			return footstep
		_:
			return null


## Returns the music AudioStream matching [param track_id], or null if unknown or unassigned.
func get_music_stream(track_id: StringName) -> AudioStream:
	match track_id:
		&"menu":
			return music_menu
		&"village":
			return music_village
		&"floor_1":
			return music_floor_1
		&"floor_2":
			return music_floor_2
		&"boss":
			return music_boss
		_:
			return null
