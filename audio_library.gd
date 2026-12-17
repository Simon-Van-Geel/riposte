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
@export var dodge: AudioStream = null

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
		"dodge":
			return dodge
		"ui_click":
			return ui_click
		_:
			return null
