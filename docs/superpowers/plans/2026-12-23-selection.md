# Sélection de l'ennemi : plan

**But :** un ennemi cliqué reste sélectionné, et l'attaque de base ne demande plus de viser.

**Conception :** [2026-12-23-selection-design.md](../specs/2026-12-23-selection-design.md)

**Branche :** `feat/selection`, posée sur `feat/guerrier-sp1` tant que la SP 1 n'est pas fusionnée.

## Fichiers

| Fichier | Rôle |
|---|---|
| `entities/player/target_selection.gd` | Ennemi sélectionné, signal `changed`, anneau |
| `combat/ground_ring.gd` | Base des anneaux au sol, tirée de `mark_indicator.gd` |
| `entities/player/player.gd` | Clics, touche A, attaque automatique à l'arrêt |
| `entities/player/player_skills.gd` | Visée des compétences |
| `combat/skills/*.gd` | Riposte, Exécution et Coup de bouclier respectent la sélection |
| `entities/enemies/base_enemy.gd` | `display_name`, `is_preparing_attack()`, `is_in_combat()` |
| `ui/target_panel.gd`, `ui/hud.gd`, `ui/hud.tscn` | Barre de l'ennemi, croix, barre du boss |
| `tools/test_selection.gd` | Tests |

## Paliers

- [x] Sélection : clic, clic au sol, touche A, pertes de sélection, anneau
- [x] Attaque automatique à l'arrêt : portée, pas, zone rouge, recul de l'ennemi
- [x] Compétences et Riposte
- [x] Barres du HUD et croix
- [x] Vérifications à l'écran et combats simulés
- [x] Documentation, vérification GitHub, tous les scripts

## À surveiller

- Un clic au sol juste après un clic sur un ennemi : l'attaque retenue ne doit pas ramener le joueur.
- La croix pendant une Exécution : l'ennemi ne doit pas être sélectionné à nouveau à la fin.
- Un clic sur la croix ne doit pas déplacer le joueur, et Espace ne doit pas l'actionner.
- Un ennemi supprimé sans mourir, ou un changement de scène.
- Un boss sélectionné avant le combat, puis désélectionné : sa barre disparaît.
