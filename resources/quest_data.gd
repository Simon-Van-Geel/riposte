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

# ── Objective ────────────────────────────────────────────
## Identifier of the target to eliminate (matches Enemy.enemy_id).
@export var target_id: String = ""

## Number of kills required to complete this quest.
@export_range(1, 9999, 1) var required_amount: int = 1

# ── Reward ───────────────────────────────────────────────
## Optional Specialist / SP identifier unlocked upon completion.
@export var reward_sp_id: String = ""

## Amount of "minerai" resource granted upon completion.
@export var reward_mineral_amount: int = 0
