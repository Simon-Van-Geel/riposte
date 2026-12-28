## Data model for a Specialist card (SP) transformation.
##
## Create .tres assets via Inspector → New Resource → SPData.
class_name SPData
extends Resource

# ── Identity ─────────────────────────────────────────────
## Unique identifier matching QuestData.reward_sp_id (e.g. "sp_guerrier").
@export var sp_id: String = ""

## Display name shown in UI and logs.
@export var sp_name: String = ""

## Son principe en une phrase, montré dans le menu de la SP.
@export_multiline var description: String = ""

# ── Combat & Movement Modifiers ──────────────────────────
## Multiplier applied to weapon damage while this SP is active.
@export_range(0.1, 10.0, 0.05, "suffix:x") var damage_multiplier: float = 1.5

## Multiplier applied to movement speed while this SP is active.
@export_range(0.1, 5.0, 0.05, "suffix:x") var speed_multiplier: float = 1.2

# ── Visual Feedback ──────────────────────────────────────
## Primary tint applied to the player's MeshInstance3D and VFX when transformed.
@export var sp_color: Color = Color(1.0, 0.35, 0.2, 1.0)

## Arme tenue en main pendant la transformation (vide = l'épée habituelle).
@export var weapon_scene: PackedScene = null

## Garde le bouclier du Guerrier à la main gauche pendant la transformation.
@export var has_shield: bool = true

# ── Active Skills ────────────────────────────────────────
## Défense sur Espace pendant la transformation (vide = celle de la classe de base).
@export var defense_skill: SkillData = null

## Active skills available while this SP is transformed (slots 1, 2…).
@export var skills: Array[SkillData] = []

## Versions au choix, deux par compétence. Elles remplacent la compétence de cette SP qui a le même skill_id.
## La première est celle par défaut. Une version au [member SkillData.variant_id] vide doit être la première.
@export var variants: Array[SkillData] = []
