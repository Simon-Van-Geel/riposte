## Data model for a modular quest (Godot 4.3+).
##
## Create .tres assets via Inspector → New Resource → QuestData.
class_name QuestData
extends Resource

# ── Identity ─────────────────────────────────────────────
## Unique identifier used by QuestManager to track and save progress.
@export var quest_id: String = ""

## Display title shown in quest logs / notifications.
@export var title: String = ""

## Short summary of the quest objective.
@export_multiline var description: String = ""

# ── Progression ──────────────────────────────────────────
## Minimum dungeon floor that must be unlocked before this quest is available.
@export var required_floor: int = 1

## Optional quest_id that must be completed before this quest is unlocked.
@export var prerequisite_quest_id: String = ""

# ── Objective ────────────────────────────────────────────
## Identifier of the target to eliminate (matches Enemy.enemy_id).
@export var target_id: String = ""

## Nom de la cible montré au joueur, le même que dans la scène de l'ennemi.
@export var target_name: String = ""

## Number of kills required to complete this quest.
@export_range(1, 9999, 1) var required_amount: int = 1

# ── Reward ───────────────────────────────────────────────
## Optional Specialist / SP identifier unlocked upon completion.
@export var reward_sp_id: String = ""

## Amount of "minerai" resource granted upon completion.
@export var reward_mineral_amount: int = 0

## Amount of gold granted upon completion.
@export_range(0, 999999, 1) var reward_gold: int = 0

## Amount of XP granted upon completion.
@export_range(0, 999999, 1) var reward_xp: int = 0
