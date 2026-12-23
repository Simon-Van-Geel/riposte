# SP 1 du Guerrier : plan

**But :** Riposte qui met à terre, Exécution et Coup de bouclier, sur la carte Guerrier.

**Architecture :** « à terre » est un état de `BaseEnemy`, commun à tous les ennemis et boss. Chaque compétence est une `SkillAction`. L'Exécution ajoute un état `CASTING` au joueur, que seule la défense interrompt. Une SP peut remplacer la défense (`SPData.defense_skill`).

**Conception :** [2026-12-23-guerrier-sp1-design.md](../specs/2026-12-23-guerrier-sp1-design.md). Exécution : dans la session, sur `feat/guerrier-sp1`.

## Découpage

| Fichier | Rôle |
|---|---|
| `entities/enemies/base_enemy.gd` | État `DOWN`, `knock_down(duration)`, `is_down()`, `knockdown_resistance` |
| `entities/enemies/enemy.gd` | Une frappe lancée avant la chute ne blesse pas |
| `entities/bosses/*.tscn` | `knockdown_resistance = 0.4` |
| `resources/skill_data.gd` | Types `EXECUTION`, `SHIELD_BASH` ; `knockdown_duration`, `grounded_multiplier` |
| `resources/sp_data.gd` | `defense_skill` |
| `combat/skills/riposte_skill.gd`, `combat/skill_projectile.gd` | Chute au contre-coup, de près et de loin |
| `combat/skills/execution_skill.gd`, `blade_glow.gd`, `shield_bash_skill.gd` | Les deux nouvelles compétences, et l'éclat de la lame |
| `entities/player/player.gd` | `begin_cast()`, bond qui traverse les ennemis, touche retenue pour tous les emplacements |
| `entities/player/player_skills.gd` | Défense de la SP, gestes, ce qui peut interrompre quoi |
| `data/skills/`, `data/attacks/`, `data/sps/sp_guerrier.tres` | Valeurs |
| `tools/test_warrior_sp.gd` | Nouveau test, ajouté à la vérification GitHub |

## Points à surveiller

- Mourir à terre, pendant la chute ou en se relevant : pas de deuxième chute, disparition normale.
- Joueur mort, changement de SP ou pause pendant que l'ennemi est à terre ou pendant l'élan.
- Attaque annoncée au sol, incantation ou frappe déjà lancée au moment de la chute : rien ne doit rester ni blesser.
- Cible libérée ou partie pendant l'élan ou le bond : pas d'erreur, retour au repos.
- Bond bloqué par un mur, ou lancé alors qu'on est déjà collé à l'ennemi.

## Paliers

- [x] À terre : tests sur les six ennemis, puis l'état `DOWN`.
- [x] Riposte renforcée, recharge partagée, tir renvoyé.
- [x] Exécution : élan, impact, interruption.
- [x] Coup de bouclier : bond, fragilisation, obstacles.
- [x] Carte Guerrier, tests de la Charge et du Tourbillon passés sur la classe de base.
- [x] Vu à l'écran sur un shroom, un mage et les deux boss ; combats simulés.
- [x] GDD, ETAT, CHANGELOG, README, AGENTS, vérification GitHub. Les neuf scripts : 0 échec.
