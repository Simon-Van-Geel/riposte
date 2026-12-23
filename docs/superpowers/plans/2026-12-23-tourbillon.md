# Tourbillon qui dure : plan

**But :** remplacer l'onde instantanée par une rotation de 2 s qui se déplace et frappe toutes les 0,4 s.

**Architecture :** la rotation n'est pas un état du joueur : elle s'ajoute au repos, à la course et à la poursuite, qui continuent de le diriger. `SpinSkill` compte les coups, `PlayerController` coupe l'épée et garde l'animation, `PlayerSkills` ne laisse partir que la défense.

**Conception :** [2026-12-23-tourbillon-design.md](../specs/2026-12-23-tourbillon-design.md). Exécution : dans la session, sur `feat/guerrier-base`.

## Découpage

| Fichier | Rôle |
|---|---|
| `resources/skill_data.gd` | `AOE` devient `SPIN` (même numéro), `spin_duration`, `spin_interval` |
| `combat/skills/spin_skill.gd` | Remplace `aoe_skill.gd`, que plus rien n'utilise |
| `combat/skills/spin_trail.gd`, `.gdshader` | Trace de la lame, à la taille de la zone |
| `entities/player/player.gd` | `begin_spin()`, `end_spin()`, `is_spinning()` |
| `entities/player/player_skills.gd` | Réglages du Tourbillon, compétences bloquées pendant la rotation |

## Points à surveiller

- Mourir, changer de SP ou mettre en pause pendant la rotation.
- Ennemi qui entre ou sort en cours de route : seulement les coups reçus dans la zone.
- Cible tuée par la rotation : pas d'erreur, retour au repos.
- Joueur bloqué contre un corps ennemi en traversant un groupe.
- Coup d'épée déjà lancé au départ : annulé, sans perdre la cible.

## Paliers

- [x] Tests du Tourbillon dans `test_skills` et `test_progression`, qui échouent.
- [x] Rotation, dégâts, recul, arrêt par la Riposte.
- [x] Animation, trace, sons, vus de la caméra du jeu contre un groupe et contre le Gardien.
- [x] GDD, ETAT, CHANGELOG, CREDITS. Les huit scripts : 0 échec.
