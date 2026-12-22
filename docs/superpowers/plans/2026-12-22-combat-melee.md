# Plan de réalisation : enchaînement de mêlée

> **Pour les agents :** SOUS-COMPÉTENCE REQUISE : superpowers:subagent-driven-development ou superpowers:executing-plans, tâche par tâche. Les étapes utilisent des cases à cocher (`- [ ]`).

**But :** remplacer l'attaque provisoire par un enchaînement automatique de trois coups d'épée, synchronisés avec leurs animations.

**Architecture :** `ComboTracker` (logique pure, testable seule) dit quel coup jouer. Trois ressources `AttackStep` décrivent les coups. `HeldSword` attache l'épée à la main, pour le joueur et les squelettes. `player.gd` relie le tout sans être réorganisé.

**Technique :** Godot 4.7.2, GDScript typé, animations KayKit `Rig_Medium` en `.res`.

**Conception :** `docs/superpowers/specs/2026-12-22-combat-melee-design.md`

## Contraintes globales

- Assets CC0 créés par des humains, uniquement les fichiers utilisés, source dans `CREDITS.md` dans le même commit.
- Code et noms en anglais, textes du jeu et documentation en français, variables et fonctions typées.
- Les dégâts passent par `HealthComponent.take_damage()`, les sons par `AudioManager`.
- Les réglages d'animation sont dans l'Inspecteur ou dans des ressources, pas en dur dans les scripts.
- Les sauvegardes existantes se chargent sans changement de format. Les tests utilisent un `APPDATA` temporaire.
- Un commit par tâche sur `feat/combat-melee`, sans mention d'outil ni de co-auteur.
- Avant chaque commit : `check_project` finit par `0 échec(s)`.

## Animations retenues

Mesurées sur le chevalier, épée en main. « Impact » est l'instant de l'animation où l'épée passe devant le personnage.

| Usage | Animation | Durée | Impact |
| --- | --- | --- | --- |
| Joueur, coup 1 | `Melee_1H_Attack_Slice_Horizontal` | 1,37 s | 0,27 s |
| Joueur, coup 2 | `Melee_1H_Attack_Stab` | 1,60 s | 0,43 s |
| Joueur, coup 3 | `Melee_1H_Attack_Jump_Chop` | 1,33 s | 0,77 s |
| Esquive | `Dodge_Forward` | 0,40 s | — |
| Squelette de mêlée | `Melee_1H_Attack_Slice_Diagonal` | 1,00 s | 0,40 s |
| Seigneur Squelette | `Melee_1H_Attack_Chop` | 1,07 s | 0,60 s |

## Points de vigilance

Cas que la conception ne détaille pas, chacun couvert par un test de la tâche indiquée :

1. La cible meurt pendant l'élan : aucun dégât, l'enchaînement n'avance pas, pas d'erreur (tâche 3).
2. Le coup tue la cible : l'enchaînement avance quand même vers l'ennemi suivant (tâche 3).
3. Le délai de grâce expire pendant l'élan : le coup garde ses valeurs et le suivant est le bon (tâche 3).
4. Changement d'arme pendant un coup : le coup finit, le suivant est le premier (tâche 3).
5. Flash d'impact ou spécialisation active : l'épée retrouve ensuite sa couleur (tâche 2).

---

### Tâche 1 : importer les animations et l'épée

**Fichiers :**
- Créer : `assets/models/players/anims/<nom>.res` pour les six animations du tableau
- Créer : `assets/models/players/sword_1handed.gltf` et `.bin` (à côté de `knight_texture.png`, déjà présent et identique)
- Modifier : `CREDITS.md`

**Produit :** six ressources `Animation` sans boucle, pistes `Rig_Medium/Skeleton3D:<os>` comme les animations existantes.

- [ ] Extraire les animations du pack 1.1 avec un script temporaire hors du dépôt (`ResourceSaver.save`), `loop_mode = LOOP_NONE`.
- [ ] Vérifier que chaque `.res` a la durée du tableau (± 0,02 s) et aucune dépendance externe (`ResourceLoader.get_dependencies` vide).
- [ ] Copier l'épée depuis KayKit Adventurers 2.0, importer, vérifier qu'aucune texture n'est dupliquée.
- [ ] Ajouter Character Animations 1.1 et l'épée dans `CREDITS.md`.
- [ ] `check_project`, puis commit `feat(lot6): animations de melee KayKit et modele d'epee`.

### Tâche 2 : épée en main

**Fichiers :**
- Créer : `combat/held_sword.gd`
- Modifier : `resources/weapon_data.gd`, les cinq `data/weapons/*.tres`, `entities/player/player.tscn`, `entities/player/player.gd`
- Test : `tools/test_combat.gd`, `.github/workflows/ci.yml`

**Produit :**
- `class_name HeldSword extends Node`, avec `@export var visual_root: Node3D`, `@export var tint: Color = Color.WHITE`, `func set_tint(color: Color) -> void`, `func get_mesh() -> MeshInstance3D`
- `WeaponData.blade_color: Color = Color.WHITE`

`HeldSword._ready()` cherche le `Skeleton3D` sous `visual_root`, ajoute un `BoneAttachment3D` sur `handslot.r` et y place l'épée. Le nœud est placé après `VisualRoot` dans la scène : l'épée existe donc avant que le parent recense ses modèles. La teinte passe par `set_surface_override_material`, jamais par `material_override`, réservé au flash et à la spécialisation.

Couleurs : Epee `#ffffff`, Epée débutante `#d9a066`, Epée décente `#7fb2ff`, Epee tranchante `#7fe0a0`, Epée de chevalier `#ffd24d`.

- [ ] Écrire `tools/test_combat.gd` (`extends SceneTree`, même forme de sortie que `check_project.gd` : `[test_combat] N vérifications, M échec(s).`, code 1 en cas d'échec) avec :

```gdscript
# test_sword_follows_weapon
_check(sword.get_mesh() != null, "épée présente")
InventoryManager.equip_weapon(load("res://data/weapons/sword_floor2_boss.tres"))
_check(blade_color(sword) == Color("#ffd24d"), "teinte de l'arme équipée")
# test_sword_tint_survives_flash : _trigger_hit_flash(), attendre 0,3 s
_check(sword.get_mesh().material_override == null, "flash retiré")
_check(blade_color(sword) == Color("#ffd24d"), "teinte conservée")
```

- [ ] Lancer : `godot --headless --path . --script res://tools/test_combat.gd`. Attendu : échec, `HeldSword` n'existe pas.
- [ ] Écrire `HeldSword`, `blade_color` et les couleurs. `player.gd` appelle `set_tint` au démarrage et sur `WeaponManager.weapon_changed` ; blanc sans arme.
- [ ] Relancer le test : `0 échec(s)`. L'ajouter à la CI après `check_project`.
- [ ] Capturer le chevalier au repos, en course et avec chaque arme : l'épée est visible et ne traverse pas le corps.
- [ ] Commit `feat(lot6): epee en main teintee selon l'arme`.

### Tâche 3 : enchaînement de trois coups

**Fichiers :**
- Créer : `combat/combo_tracker.gd`, `resources/attack_step.gd`, `data/attacks/player_slash.tres`, `player_stab.tres`, `player_finisher.tres`
- Modifier : `combat/weapon_manager.gd`, `entities/player/player.gd`, `entities/player/player.tscn`
- Test : `tools/test_combat.gd`

**Produit :**

```gdscript
class_name ComboTracker extends RefCounted
func _init(step_count: int, grace_time: float) -> void
func begin_hit() -> int                               # numéro du coup, fige le délai
func land_hit(time_until_next: float) -> void         # avance ; sans effet si aucun coup en cours
func cancel_hit(time_until_next: float) -> void       # n'avance pas ; sans effet si aucun coup en cours
func tick(delta: float) -> void                       # retour au coup 0 après délai + grâce
func reset() -> void

class_name AttackStep extends Resource
@export var animation: StringName
@export var anim_hit_time: float      # instant de l'impact dans l'animation
@export var hit_delay: float          # délai d'impact voulu pour 1 coup/s
@export var damage_mult: float = 1.0
@export var interval_mult: float = 1.0
@export var knockback_mult: float = 1.0
@export var shake: float = 0.4
@export var hitstop: float = 0.04
@export var is_heavy: bool = false
func get_hit_delay(attack_speed: float) -> float      # hit_delay / attack_speed
func get_anim_speed(attack_speed: float) -> float     # anim_hit_time / get_hit_delay()

# WeaponManager
func start_cooldown(interval_mult: float = 1.0) -> void
func get_cooldown_remaining() -> float
```

| | slash | stab | finisher |
| --- | --- | --- | --- |
| `anim_hit_time` | 0,27 | 0,43 | 0,77 |
| `hit_delay` | 0,20 | 0,22 | 0,35 |
| `damage_mult` | 0,9 | 0,9 | 1,2 |
| `interval_mult` | 0,8 | 0,8 | 1,4 |
| `knockback_mult` | 1,0 | 1,0 | 1,6 |
| `shake` | 0,4 | 0,4 | 0,6 |
| `hitstop` | 0,04 | 0,04 | 0,08 |
| `is_heavy` | non | non | oui |

- [ ] Ajouter les tests de logique, puis constater leur échec :

```gdscript
# test_combo_order : begin_hit/land_hit(0.8) répétés -> 0, 1, 2, 0
# test_combo_resets : après land_hit(0.8), tick(1.39) -> begin_hit() == 1 ; tick(1.41) -> 0
# test_cancel_keeps_step : land_hit(0.8), begin_hit(), cancel_hit(0.5), tick(1.0) -> begin_hit() == 1
# test_grace_frozen_during_windup : land_hit(0.0), tick(0.55), begin_hit() == 1, tick(0.5), land_hit(1.4) -> begin_hit() == 2
# test_land_after_reset : begin_hit(), reset(), land_hit(0.8) -> begin_hit() == 0
# test_step_totals : somme damage_mult == 3.0, somme interval_mult == 3.0
# test_step_sync : pour 1.0 et 1.2, get_hit_delay(s) * get_anim_speed(s) == anim_hit_time
```

- [ ] Écrire `ComboTracker`, `AttackStep`, les trois ressources et les deux fonctions de `WeaponManager`. Tests verts.
- [ ] Ajouter les tests en scène (joueur et ennemi réels), puis constater leur échec :

```gdscript
# test_three_hits_damage : arme 15, ennemi 1000 PV -> pertes successives 14, 14, 18
# test_target_dies_during_windup : tuer la cible avant l'impact -> aucun dégât, prochain coup inchangé
# test_killing_hit_advances : cible à 1 PV -> elle meurt et le prochain coup est le n° 1
# test_weapon_change_resets : après deux coups, equip_weapon() -> prochain coup n° 0
# test_dodge_cancels : _start_dodge() pendant l'élan -> aucun dégât, prochain coup inchangé
```

- [ ] Relier dans `player.gd` : `@export var attack_steps: Array[AttackStep]` et `@export var combo_grace_time: float = 0.6` remplacent `anim_attack`, `anim_attack_speed` et `attack_hit_delay`.
  - `_perform_attack()` choisit le coup par `begin_hit()` et le passe à `_execute_attack_hit(step: AttackStep)`.
  - `land_hit()` est appelé avant `take_damage()`, car la mort de la cible annule l'attaque en cours.
  - Toute sortie sans impact, `_cancel_attack()` compris, appelle `cancel_hit()`. `weapon_changed` et la mort du joueur appellent `reset()`.
  - Le coup lourd appelle `mark_next_hit_heavy()` si la cible l'a.
  - `_on_animation_finished()` reconnaît les trois animations. Le fondu d'attaque dure 0,05 s pour ne pas masquer l'élan.
  - Liste vide : un coup simple immédiat, sans erreur.
- [ ] Tous les tests verts. Capturer les trois coups image par image : l'épée est sur l'ennemi à l'image où la vie baisse.
- [ ] Commit `feat(lot6): enchainement automatique de trois coups`.

### Tâche 4 : esquive animée et dégâts reçus en rouge

**Fichiers :** `entities/player/player.tscn`, `entities/player/player.gd`, `tools/test_combat.gd`

- [ ] Tests, puis échec constaté :

```gdscript
# test_dodge_animation : après _start_dodge(), anim_player.current_animation == "Dodge_Forward",
#   et visual_root.rotation.x inchangé (plus d'inclinaison de secours)
# test_player_damage_is_red : take_damage(10) sur le joueur -> FloatingDamage.modulate == Color("#ff5a4d")
```

- [ ] `anim_dodge = &"Dodge_Forward"`, jouée à la vitesse `durée de l'animation / dodge_duration`. L'inclinaison de secours reste si l'animation manque.
- [ ] `_spawn_floating_damage()` passe la couleur `#ff5a4d` à `FloatingDamage.setup()`.
- [ ] Tests verts, capture d'une esquive, commit `feat(lot6): esquive animee et degats recus en rouge`.

### Tâche 5 : attaque des squelettes

**Fichiers :** `entities/enemies/enemy_skeleton.tscn`, `entities/bosses/boss_skeleton_lord.tscn`, `entities/bosses/boss_skeleton_lord.gd`, `tools/test_combat.gd`

- [ ] Tests, puis échec constaté : `HeldSword` présent dans les deux scènes ; aucune des deux ne dépend de `Throw.res` ; `attack_hit_delay == 0.22`, `attack_cooldown == 1.0` et `melee_windup` inchangés.
- [ ] Squelette : `Melee_1H_Attack_Slice_Diagonal`, `anim_attack_speed = 1.82` (0,40 / 0,22). Ajouter `HeldSword` après `VisualRoot`.
- [ ] Boss : la clé `1H_Melee_Attack_Chop` pointe vers `Melee_1H_Attack_Chop.res`. Vitesse du coup : `0.60 / melee_windup`, par un nouvel export `anim_melee_hit_time: float = 0.60` ; la vitesse de l'incantation ne change pas. Ajouter `HeldSword`.
- [ ] Vérifier par capture que l'impact tombe à la fin de la zone d'alerte, et que l'épée suit le squelette quand il meurt.
- [ ] Commit `feat(lot6): attaque a l'epee des squelettes`.

### Tâche 6 : vérification finale et documentation

**Fichiers :** `CHANGELOG.md`, `AGENTS.md`

- [ ] Charger une copie de la sauvegarde existante : même état qu'avant dans le village et aux deux étages.
- [ ] Jouer un combat complet dans une fenêtre, aux deux étages, sans `SCRIPT ERROR`.
- [ ] `CHANGELOG.md` : nouveautés visibles. `AGENTS.md` : retirer les points ouverts sur `Throw` et `anim_dodge`, ajouter `test_combat.gd` aux commandes, `blade_color` à « Ajouter du contenu ».
- [ ] `check_project` et `test_combat` à `0 échec(s)`, commit `docs: enchainement de melee`.
- [ ] Simon joue et valide la sensation. Ensuite seulement : pull request vers `master`.
