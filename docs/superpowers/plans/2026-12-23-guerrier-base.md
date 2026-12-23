# Plan : Guerrier de base (lot 7.1)

**But :** trois compétences dès le début du jeu, sans SP, dont la Riposte sur Espace à la place de la roulade.

**Conception :** [2026-12-23-guerrier-base-design.md](../specs/2026-12-23-guerrier-base-design.md). Les valeurs du jeu y sont ; ce plan dit seulement où et comment.

**Architecture :** la Riposte est une `SkillAction` comme les autres, qui dure comme la Charge. `HealthComponent` sait bloquer un coup et le signaler : tout ce qui blesse le joueur passe par lui, donc rien ne traverse la garde.

## Découpage

| Fichier | Rôle |
|---|---|
| `combat/health_component.gd` | `is_blocking` et le signal `damage_blocked(amount, attacker)` |
| `resources/skill_data.gd`, `data/skills/skill_riposte.tres` | Type `RIPOSTE`, `guard_duration`, `guard_protection`. `radius` : distance au-delà de laquelle la riposte part comme un projectile |
| `combat/skills/riposte_skill.gd` | Garde, blocage, contre-coup |
| `combat/skills/skill_action.gd` | `finish()` et `cancel()` pour les compétences qui durent |
| `combat/skills/guard_glow.gd`, `.gdshader` | Lueur qui baisse avec la garde |
| `combat/held_shield.gd` | Bouclier à la main gauche |
| `data/attacks/player_riposte.tres` | Geste, impact, recul et secousse du contre-coup (`AttackStep`) |
| `entities/player/player_skills.gd` | `defense_skill` et `base_skills` ; emplacement 0 sur Espace, puis le numéro de la touche |
| `entities/player/player.gd` | Roulade retirée, état `GUARDING`, clic retenu, touche retenue 0,15 s |
| `ui/skill_slot.tscn`, `skill_slot.gd` | Une case de la barre : touche, nom, recharge |
| `ui/hud.gd`, `hud.tscn` | Une case par compétence, indicateur d'esquive retiré |
| `resources/sp_data.gd` | `has_shield`, faux pour le Mage et l'Assassin |
| `tools/test_riposte.gd` | Nouveau test, ajouté à la vérification automatique |

## Contraintes

- Aucun reste de la roulade : code, touches, textes, animation, son.
- Sauvegardes : format inchangé.
- Assets : seulement les fichiers utilisés, sources dans `CREDITS.md` dans le même commit.
- Mage et Assassin : mêmes compétences et mêmes dégâts qu'avant.

## Points à surveiller

Cas que la conception ne détaille pas, chacun avec son test :

- Mourir, changer de SP ou être arrêté pendant la garde : le joueur ne reste pas protégé.
- Volée de cinq projectiles à bout portant : un seul contre-coup, aucun dégât.
- Riposte mortelle : le joueur revient au repos, sans erreur.
- Clic sur un ennemi qui bouge ou meurt avant la fin de la garde.
- Pause pendant la garde : elle reprend où elle en était.

## Paliers

- [x] **Compétences de base** : emplacements, Charge et Tourbillon sans SP, ordre de la SP Guerrier, recharge accélérée par l'Agilité, barre unique. Tests : `test_skills`, `test_assassin`, `test_progression`.
- [x] **Riposte** : blocage, contre-coup, renvoi, clic et touche retenus, roulade retirée. Tests : `test_riposte`, contre chaque type d'attaque.
- [x] **Sensations** : bouclier, animations, lueur, sons, « Bloqué ! ». Captures d'écran vues de la caméra du jeu.
- [x] **Sortie à pied** des quatre attaques annoncées avec 0,3 s de réaction, et ancienne sauvegarde.
- [x] **Documentation** : GDD, ETAT, README, AGENTS, CHANGELOG, CREDITS.

## Vérification

- [x] Les huit scripts : 0 échec, sans `SCRIPT ERROR`.
- [x] Étage 1 et étage 2 lancés avec le vrai jeu, Riposte jouée contre un shroom, un orc et le Gardien.
