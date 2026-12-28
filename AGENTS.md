# Règles du projet

Règles communes à tous les agents (Claude Code, Antigravity). Le [README](README.md) décrit le jeu, les commandes et les dossiers ; ce fichier dit comment y travailler.

À lire avant de commencer :

- [docs/ETAT.md](docs/ETAT.md) : avancement, carte du code, recettes et pièges. À lire en premier.
- [docs/GDD.md](docs/GDD.md) : règles du jeu validées. À lire avant de toucher au jeu. Si le GDD ne répond pas à une question de règle, demande au lieu d'inventer.
- [docs/VISION.md](docs/VISION.md) : le jeu terminé tel qu'il est visé. À lire avant de concevoir du nouveau contenu. Ses propositions et ses questions ouvertes ne sont pas des règles.

## Vision

- Action-RPG 3D solo, vue du dessus, Godot 4.7.2 et GDScript.
- Une ville construite autour d'un donjon où les aventuriers passent pour des idiots. Chaque étage du donjon est un petit monde avec son refuge, ses PNJ, ses quêtes et son boss.
- Le joueur rejoint une guilde qui fixe sa voie pour toute la partie, puis débloque plusieurs SP propres à cette voie.
- La version actuelle est un test technique des mécaniques de base.
- Priorités, dans l'ordre : sensations de jeu, fluidité, clarté visuelle.
- Un projet fait d'abord pour le plaisir. Une publication sur Steam reste possible.

## Assets

- Licences acceptées, par ordre de préférence : CC0 ; CC-BY, en citant l'auteur ; licence gratuite ou payante qui autorise l'usage dans un jeu commercial (Mixamo, pack acheté).
- Licences refusées : usage non commercial (NC), sans modification (ND), assets tirés d'autres jeux, licence absente ou floue. Partage à l'identique (SA) et GPL : seulement avec l'accord de l'auteur du projet, au cas par cas.
- Uniquement des assets créés par des humains. Aucun visuel, son ou musique généré par IA ; seul le code peut l'être.
- Vérifie la licence sur la page de l'auteur ou dans le `License.txt` du pack, puis ajoute la source, l'auteur et la licence dans `CREDITS.md` dans le même commit. Pour un pack acheté, note aussi la date et la boutique.
- Le dépôt doit rester privé s'il contient des assets dont la licence interdit de partager les fichiers d'origine (Mixamo, la plupart des packs payants). Signale-les dans `CREDITS.md`. Avant de le rendre public, retire-les aussi de l'historique.
- Garde un style cohérent avec KayKit.
- N'ajoute que les fichiers utilisés, jamais un pack entier.

## Architecture

Autoloads, dans l'ordre de `project.godot` :

1. `GameData` : catalogue des armes, quêtes et étages. Toujours en premier.
2. `QuestManager`
3. `SPManager`
4. `InventoryManager`
5. `PlayerState`
6. `AudioManager`
7. `SaveManager` : toujours en dernier, il restaure l'état des autres dès son démarrage.

Conventions :

- Le modèle 3D d'une entité est placé sous `VisualRoot`. Le flash d'impact et la teinte de spécialisation s'y appliquent.
- Les animations se règlent dans l'Inspecteur (`anim_idle`, `anim_move`, `anim_hurt`…) ou dans une ressource (`AttackStep`), pas dans le script.
- Dans une scène, un `uid` l'emporte sur le `path`. Si tu remplaces un fichier à la main, retire ou mets à jour son `uid`.
- Les dégâts passent par `HealthComponent.take_damage()`.
- Les autoloads existent toujours : appelle-les par leur nom (`PlayerState.add_xp(10)`), sans `get_node_or_null` ni `has_method`.
- Les sons passent par `AudioManager.play_sfx("id")` et `play_music(&"id")`. Un nouvel identifiant s'ajoute dans `resources/audio_library.gd`, puis dans `data/audio_library.tres`.
- Code et noms en anglais, textes du jeu et documentation en français. Variables et fonctions typées.

## Ajouter du contenu

- **Arme** : créer le `.tres` dans `data/weapons/` avec sa couleur de lame (`blade_color`), l'ajouter à `data/weapon_database.tres`, puis à `WEAPON_TIER_PATHS` dans `entities/npcs/blacksmith.gd` si le forgeron la vend.
- **Coup du joueur** : créer un `AttackStep` dans `data/attacks/`, l'ajouter à `attack_steps` dans `player.tscn` et son animation à l'`AnimationPlayer`. `anim_hit_time` est l'instant de l'impact dans l'animation.
- **Compétence** : créer un `SkillData` dans `data/skills/` et l'ajouter à `skills` dans la SP, ou à `base_skills` du nœud `Skills` de `player.tscn` pour la classe de base. Une SP peut aussi remplacer la défense sur Espace (`defense_skill`). Pour un effet nouveau, créer aussi une `SkillAction` dans `combat/skills/`, puis ajouter son type à la fin de `SkillType` et à `ACTIONS` dans `entities/player/player_skills.gd`.
- **Version d'une compétence de SP** : chaque compétence d'une SP a deux versions au choix, ou aucune. Créer un `SkillData` complet avec le même `skill_id` que la compétence de la SP, un `variant_id` et une `description` (deux lignes dans sa carte, environ 80 caractères), puis l'ajouter à `variants` dans la SP. La première de la liste est celle par défaut. Le menu de la SP (P) et la sauvegarde la prennent en compte seuls.
- **Quête** : créer le `.tres` dans `data/quests/`, puis l'ajouter à la chaîne de son étage, dans `FLOOR_QUEST_CHAINS` de `autoloads/game_data.gd`. `target_id` doit être l'`enemy_id` de la cible, et `target_name` son nom montré au joueur.
- **Ennemi ou boss** : créer un script qui hérite de `BaseEnemy` ou de `BaseBoss`, avec seulement ses attaques (`_start_attack()`), puis sa scène dans `entities/`. Copie la scène d'un ennemi proche : les nœuds attendus sont listés en haut de `base_enemy.gd`. Règle ses valeurs dans la scène, dont `display_name`, le nom montré au joueur, et ajoute-le à `FOES` dans `tools/test_enemies.gd`.
- **Étage** : créer la scène dans `scenes/`, l'ajouter à `FLOOR_DEFINITIONS` dans `autoloads/game_data.gd`, avec sa musique dans la bibliothèque audio.

## Sauvegardes

- Une sauvegarde existante doit toujours se charger. Si une scène ou une ressource change de place, ajoute l'ancien chemin à `LEGACY_SCENE_PATHS` ou une reprise équivalente dans `save_manager.gd`.
- Les tests ne doivent pas toucher à la vraie sauvegarde (`%APPDATA%\Godot\app_userdata\JeuTest`). Lance Godot avec une variable `APPDATA` qui pointe vers un dossier temporaire.

## Méthode

- Petit changement : commit direct sur `master`. Cela couvre la documentation, un texte du jeu ou le réglage d'une valeur dans un `.tres` ou une scène. Si un fichier du jeu change, lance d'abord les commandes de [Vérifier](#vérifier).
- Tout le reste passe par une branche et une pull request vers `master` : code, nouvelle mécanique, sauvegardes, assets, nettoyage. Une branche par lot, un commit par palier. En cas de doute, fais une pull request.
- Fusion en squash uniquement : chaque pull request devient un seul commit sur `master`. Son titre suit donc le format des messages de commit.
- Messages de commit : `feat(lot6): …`, `fix(save): …`, `docs: …`.
- Si plusieurs agents travaillent en parallèle, chacun a sa liste de fichiers. Deux agents ne modifient jamais le même fichier, et une phase d'intégration suit.
- Mets `CHANGELOG.md` à jour pour tout changement visible.
- Mets à jour `docs/ETAT.md` si l'avancement, l'architecture ou une façon de travailler change, et `docs/GDD.md` si une règle ou une valeur du jeu change, dans la même pull request ou le même commit direct.
- Ne réorganise pas de code sans rapport avec la demande.

## Vérifier

```sh
godot --headless --path . --import
godot --headless --path . --script res://tools/check_project.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_combat.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_progression.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_assassin.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_skills.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_world.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_enemies.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_riposte.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_warrior_sp.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_selection.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_shield_recall.gd
godot --headless --fixed-fps 60 --path . --script res://tools/test_ground_skills.gd
```

`godot` désigne l'exécutable de Godot 4.7.2 ; sous Windows, utilise la version `_console.exe`. Les douze scripts doivent finir par `0 échec(s)`, sans `SCRIPT ERROR`. Les onze tests refusent de démarrer s'ils trouvent une sauvegarde : lance-les avec un `APPDATA` temporaire, un dossier différent pour chacun. Lance aussi les scènes modifiées.

## État actuel

La v0.1 contient le village, les étages 1 et 2, deux boss, les quêtes, le forgeron, la sauvegarde, l'audio et les menus. Voir `CHANGELOG.md`.

Points ouverts :

- La mort du joueur n'a pas encore de son : l'emplacement `player_death` de la bibliothèque audio est vide.
