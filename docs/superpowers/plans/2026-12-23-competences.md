# Plan : sortir les compétences de `player.gd`

**But :** une compétence = un petit fichier, sans rien changer en jeu.

**Conception :** [2026-12-23-base-code-design.md](../specs/2026-12-23-base-code-design.md), étape 1.

**Architecture :** un nœud `Skills` sous le joueur gère les emplacements, les recharges et la visée. Chaque utilisation crée une `SkillAction`, dont une classe par `SkillType` contient l'effet. Le joueur garde ses états, ses déplacements et ses animations.

## Contraintes

- Aucune valeur de jeu ne change. Les `.tres` de `data/skills/` et `data/sps/` ne sont pas modifiés, l'ordre de `SkillType` non plus.
- Code en anglais et typé, textes et commentaires en français.
- Tests avec un `APPDATA` temporaire, un par script.

## À surveiller

1. Mourir pendant une Charge : elle s'arrête, sans dégâts ensuite.
2. Changer de SP pendant une recharge : la recharge continue et se retrouve au retour.
3. Lancer une compétence pendant une Charge ou une esquive : rien ne part, rien ne se recharge.
4. Un clic en attente au moment d'une Charge ou d'un Transfert est oublié.
5. Viser hors du sol avec Transfert : le joueur reste sur le sol navigable.

## Palier 1 : tests du Guerrier et du Mage, sur l'ancien code

**Fichiers :** créer `tools/test_skills.gd` (hérite de `test_assassin.gd`) ; modifier `.github/workflows/ci.yml`, `AGENTS.md`, `docs/ETAT.md`.

- [x] Ajouter dans `test_assassin.gd` l'outil `_cast(player: Node, slot: int) -> void` et l'utiliser partout à la place de l'appel direct : seul cet outil changera au palier 2.
- [x] Tourbillon : touche à 3 m et pas à 6 m, `58 × 1,5 × 2 = 174`, recul vers l'extérieur, recharge 5 s, signal `skill_used(0, 5.0)`.
- [x] Charge : 5 m vers le curseur en 0,15 s, chaque ennemi touché une seule fois, recharge 4 s, retour au repos.
- [x] Boule d'Arcane : un seul ennemi touché, le premier sur la trajectoire, recharge 2,5 s.
- [x] Transfert : 6 m au plus vers le curseur, plus court si le curseur est plus près, dégâts autour de l'arrivée, recharge 4,5 s.
- [x] Les cinq points « À surveiller », plus : sans SP active ou mort, rien ne part.
- [x] Les cinq scripts finissent par `0 échec(s)` sur l'ancien code. Commit `test: compétences du Guerrier et du Mage`.

## Palier 2 : déplacer les compétences

**Fichiers :** créer `entities/player/player_skills.gd` et `combat/skills/` ; modifier `player.gd`, `player.tscn`, `ui/hud.gd`, les outils des tests.

**Interfaces :**

- `PlayerSkills` (nœud `Skills`) : signal `skill_used(slot_index: int, cooldown: float)` ; `try_use(slot_index: int) -> void`, `get_cooldown_left(slot_index: int) -> float`, `update_active(delta: float) -> bool` (vrai quand l'action est finie), `cancel_active() -> void`, `find_target(max_range: float, screen_pos: Vector2) -> HealthComponent`. Il porte les réglages `aim_radius`, `knockback_force`, `hit_shake`, `hitstop_duration`, `shadow_step_attack` et `shadow_step_recovery`.
- `SkillAction` (`RefCounted`) : `get_blocker() -> String` (raison qui empêche de partir, vide sinon), `execute() -> void`, `update(delta: float) -> bool`.
- `AoeSkill`, `DashSkill`, `ProjectileSkill`, `TeleportSkill`, `ShadowStepSkill`, `MarkSkill` : une par `SkillType`, reliées dans `PlayerSkills.ACTIONS`.
- `PlayerController` rend publics les services dont les compétences ont besoin : `begin_dash()`, `set_target()`, `get_target_health()`, `interrupt()`, `face_now()`, `play_strike()`, `get_facing_direction()`, `is_dashing_or_dodging()`, `pick_enemy()`.

- [x] Écrire les classes, brancher le joueur et le HUD, retirer l'ancien code de `player.gd`.
- [x] Les cinq scripts finissent par `0 échec(s)` avec les mêmes valeurs attendues.
- [x] La comparaison image par image entre `master` et la branche ne montre aucun écart.
- [x] Commit `refactor: compétences sorties de player.gd`, avec `docs/ETAT.md` et la recette « Compétence » d'`AGENTS.md`.
