# Lancer de bouclier : plan

**But :** une quatrième compétence qui touche un groupe, sur la touche 3.

**Conception :** [2026-12-24-lancer-bouclier-design.md](../specs/2026-12-24-lancer-bouclier-design.md)

**Branche :** `feat/bouclier-rebond`

## Fichiers

| Fichier | Rôle |
|---|---|
| `combat/thrown_shield.gd` | `ThrownShield` : vol, coups, rebonds, retour en main |
| `combat/skills/shield_throw_skill.gd` | Choix de la première cible et lancer |
| `combat/held_shield.gd` | `set_thrown(bool)` et `get_mesh()` : la main vide pendant le vol |
| `resources/skill_data.gd` | Type `SHIELD_THROW` en dernier, `bounce_count` |
| `data/skills/skill_lancer_bouclier.tres`, `data/sps/sp_guerrier.tres` | Valeurs, ajout à la SP |
| `entities/player/player_skills.gd` | `ACTIONS`, `has_line_of_sight(from, to)` |
| `entities/player/player.gd`, `ui/hud.gd`, `ui/hud.tscn` | Touche 3, potion sur 4 |
| `combat/skills/execution_skill.gd` | Seulement l'ennemi sélectionné |
| `tools/test_warrior_sp.gd` | Tests |

## Paliers

- [ ] Exécution : seulement l'ennemi sélectionné
- [ ] Lancer de bouclier et touches, tests écrits d'abord
- [ ] Vérification à l'écran
- [ ] Documentation, tous les scripts

## À surveiller

- Une cible supprimée pendant le vol, ou plus personne à toucher.
- Un changement de SP pendant le vol : le Mage ne doit pas récupérer un bouclier en main.
- La mort du joueur ou un changement de scène pendant le vol.
- Un mur entre deux ennemis.
