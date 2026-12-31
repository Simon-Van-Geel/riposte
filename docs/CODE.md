# Carte du code

> À lire en premier pour s'y retrouver dans le projet. Les règles du jeu sont dans [GDD.md](GDD.md), la méthode de travail dans [AGENTS.md](../AGENTS.md).

## 1. Où trouver quoi

```
data/*.tres ──► GameData (armes, quêtes, étages)
                   │
   ┌───────────────┼────────────────┬─────────────────┐
   ▼               ▼                ▼                 ▼
QuestManager ─► SPManager     InventoryManager    PlayerState
(progression)   (spécialisation) (or, minerai, arme) (PV, niveau, étages)
   ▲               │                │                 │
   │               ▼                ▼                 ▼
ennemis vaincus   Player + WeaponManager ──► HealthComponent des ennemis
                                    │
                 HUD, menus, PNJ ◄──┴──► SaveManager (user://savegame.save)
```

Les gestionnaires communiquent par signaux. Leur ordre de chargement compte : voir [AGENTS.md](../AGENTS.md#architecture).

| Je cherche… | Fichier |
|---|---|
| Déplacement, attaque et touches du joueur | `entities/player/player.gd` |
| Ennemi sélectionné et son anneau | `entities/player/target_selection.gd`, `combat/selection_ring.gd` |
| Attaque automatique à l'arrêt | `_update_idle()` et `auto_attack_range` dans `entities/player/player.gd` |
| Compétences de base, emplacements, recharges et visée | `entities/player/player_skills.gd` |
| Effet de chaque compétence | `combat/skills/`, un fichier par type |
| Riposte : garde, blocage et contre-coup | `combat/skills/riposte_skill.gd`, `guard_glow.gd` (lueur), `is_blocking` dans `combat/health_component.gd` |
| Tourbillon : coups, trace de la lame | `combat/skills/spin_skill.gd`, `spin_trail.gd`, `begin_spin()` dans `entities/player/player.gd` |
| Mise à terre d'un ennemi | `knock_down()` dans `entities/enemies/base_enemy.gd`, `knockdown_resistance` dans la scène de l'ennemi |
| Exécution : élan, impact, éclat de la lame | `combat/skills/execution_skill.gd`, `blade_glow.gd`, `begin_cast()` dans `entities/player/player.gd` |
| Coup de bouclier (classe de base) : bond et fragilisation | `combat/skills/shield_bash_skill.gd` |
| Percée (plus proposée dans le jeu) : bond à travers les ennemis en ligne | `combat/skills/shield_pierce_skill.gd` |
| Acharnement : monter sur un ennemi à terre, sauter ou être rejeté | `combat/skills/ground_frenzy_skill.gd` |
| Palet : ennemi à terre qui glisse et percute | `combat/skills/ground_slide_skill.gd`, `combat/ground_slide.gd` |
| Otage : prise sur place, coups pris à la place du joueur, force de la poussée | `combat/skills/hostage_skill.gd`, `hostage_arc.gd` (zone au sol). Base commune avec Palet : `ground_bash_skill.gd` |
| Ennemi tenu | `seize()`, `show_blow()` et `release()` dans `entities/enemies/base_enemy.gd` |
| Coup pris par quelqu'un d'autre | `interceptor` dans `combat/health_component.gd` |
| Harpon : accroche, corde et traction | `combat/skills/harpoon_skill.gd`, `combat/harpoon_shield.gd` (hérite du bouclier lancé), `combat/ground_slide.gd` (glissade commune avec Palet) |
| Enclume : bouclier qui retombe | `combat/skills/shield_anvil_skill.gd`, `combat/falling_shield.gd` |
| Viser un ennemi à terre | `find_grounded_target()` dans `entities/player/player_skills.gd` |
| Lancer de bouclier : vol, rebonds, attente et rappel (plus proposés), retour en main | `combat/thrown_shield.gd`, `combat/skills/shield_throw_skill.gd` |
| Les deux choix d'une compétence, version utilisée | `variants` dans `resources/sp_data.gd`, section « Variantes » de `autoloads/sp_manager.gd` |
| Onde de choc de la Riposte (plus proposée) | `combat/knockdown_wave.gd` |
| Défense propre à une spécialisation | `defense_skill` dans `resources/sp_data.gd` |
| Enchaînement des coups et réglage de chaque coup | `combat/combo_tracker.gd`, `resources/attack_step.gd`, `data/attacks/` |
| Arme en main et sa couleur, bouclier | `combat/held_sword.gd`, `combat/held_shield.gd` |
| Dégâts, vitesse et amélioration de l'arme | `combat/weapon_manager.gd` |
| Niveaux, expérience et points des statistiques | `autoloads/player_state.gd`, `resources/progression_data.gd` |
| Fiche personnage (C) | `ui/character_sheet.gd` |
| Menu de la SP (P) | `ui/sp_menu.gd`, `ui/skill_choice_row.gd` (une compétence) |
| Menu ouvert par une touche : pause, fermeture, sauvegarde | `ui/key_menu.gd`, base des deux précédents |
| Points de vie et réception des dégâts | `combat/health_component.gd` |
| Marque de l'Assassin, ennemi fragilisé | `combat/health_component.gd` (dégâts), `combat/mark_indicator.gd` (anneau). Base commune des anneaux : `combat/ground_ring.gd` |
| Secousses et pauses à l'impact | `combat/combat_juice.gd` |
| Zones d'alerte au sol | `combat/attack_telegraph.gd` |
| Ce que tous les ennemis ont en commun : détection, poursuite, retour, coups reçus, mort, butin | `entities/enemies/base_enemy.gd` |
| Attaques des ennemis au corps à corps et à distance | `entities/enemies/enemy.gd`, `enemy_ranged.gd` |
| Ce que les boss ont en plus : barre de vie, musique, étage débloqué | `entities/bosses/base_boss.gd` |
| Attaques de chaque boss | `entities/bosses/boss_guardian.gd`, `boss_skeleton_lord.gd` |
| Formes lumineuses des attaques ennemies | `combat/attack_vfx.gd` |
| Maître des quêtes et forgeron | `entities/npcs/npc.gd`, `blacksmith.gd`, et leur base commune `base_npc.gd` |
| Liste des armes, des quêtes et des étages | `autoloads/game_data.gd` |
| Portail, fontaine, butin, zones | `world/` |
| Barres, niveau, compétences et quêtes à l'écran | `ui/hud.gd`, `ui/skill_slot.gd` (une compétence) |
| Compétence à réactiver : mot et temps restant | `entities/player/second_press.gd` (état), `ui/skill_slot.gd` (case allumée, ligne du décompte) |
| Barre de l'ennemi sélectionné | `ui/target_panel.gd` |
| Réglages de volume des deux menus | `ui/audio_settings_panel.gd` |
| Message « étage débloqué » | `ui/floor_unlock_banner.gd` |
| Sauvegarde et reprise des anciennes parties | `autoloads/save_manager.gd` |
| Bruits de pas du joueur | `_update_footsteps()` et `footstep_moments` dans `entities/player/player.gd`, sons dans `data/footsteps.tres` |
| Sons et musiques | `autoloads/audio_manager.gd`, `data/audio_library.tres` |
| Tests | `tools/check_project.gd`, `tools/test_combat.gd`, `tools/test_progression.gd`, `tools/test_assassin.gd`, `tools/test_skills.gd`, `tools/test_world.gd`, `tools/test_enemies.gd`, `tools/test_riposte.gd`, `tools/test_warrior_sp.gd`, `tools/test_selection.gd`, `tools/test_shield_recall.gd`, `tools/test_ground_skills.gd` |

## 2. Recettes

Ajouter une arme, une quête, un ennemi ou un étage : voir [AGENTS.md](../AGENTS.md#ajouter-du-contenu).

| Je veux… | Je fais… |
|---|---|
| Régler un ennemi ou un boss | Ouvrir sa scène dans `entities/` et changer les valeurs du nœud racine dans l'Inspecteur |
| Régler une arme, un coup, une compétence ou une spécialisation | Ouvrir son `.tres` dans `data/` |
| Régler l'expérience, le niveau maximum ou une statistique | Ouvrir `data/progression.tres` |
| Régler les potions, l'armure ou la mort | Les valeurs en haut de `autoloads/player_state.gd` |
| Changer un son | Remplacer le fichier dans `data/audio_library.tres`, puis compléter `CREDITS.md`. Un nouvel identifiant s'ajoute aussi à `get_stream()` dans `resources/audio_library.gd`, sinon il reste muet |
| Donner une deuxième pression à une compétence | `skills.expect_second_press()` quand elle devient possible, `skills.show_second_press_time()` à chaque image pour le temps restant, `skills.forget_second_press()` à la fin. La case s'allume et fait le décompte seule |
| Vérifier le projet | Les commandes de la section [Vérifier](../AGENTS.md#vérifier) |
| Publier une version | La section [Publier une version](../README.md#publier-une-version) du README |

Après un changement de valeur qui figure dans le GDD, mets-le à jour en même temps.

## 3. Pièges connus

- **Une valeur a deux endroits** : celle de la scène l'emporte sur celle du script. Par exemple, le Seigneur Squelette a 2160 PV dans sa scène, alors que `base_enemy.gd` en donne 45 par défaut.
- **`sp_cost` est un prix en or**, malgré son nom, qui fait penser aux spécialisations.
- **Constante `Array[PackedStringArray]`** : Godot 4.7.2 plante au démarrage. Utilise `Array[Array]`.
- **Ressource qui se contient elle-même** : un script de ressource avec une liste de son propre type (`Array[SkillData]` dans `SkillData`) n'est jamais libéré. L'import finit par `resources still in use at exit`, et la vérification GitHub échoue.
- **`uid` et `path`** : dans une scène, Godot suit l'`uid` avant le chemin. Après un remplacement de fichier à la main, l'ancien fichier peut continuer à se charger.
- **Os oubliés par une animation** : `Running_A` et `Walking_A` n'indiquent pas l'os racine. Sans `deterministic` sur l'`AnimationPlayer`, il garde l'angle de l'animation d'avant, et le personnage court de travers après un geste qui tourne. Le réglage est actif sur le joueur, pas sur les ennemis.
- **La vraie sauvegarde** : lancer le jeu ou un test utilise `%APPDATA%\Godot\app_userdata\JeuTest`, l'ancien nom du jeu. `custom_user_dir_name` de `project.godot` le garde, pour ne pas perdre les parties. Pour tester, donne à Godot une variable `APPDATA` temporaire.
- **Effacer une partie à la main** : supprime `savegame.save` et `savegame.save.bak`, sinon la copie de secours est reprise.
- **Ctrl + Suppr** supprime la sauvegarde en jeu, sans confirmation.
- **Anciennes quêtes** : `test_mannequin` et `quest_brutes` ne font plus partie des chaînes d'étage, mais restent chargées par `GameData` (`LEGACY_QUEST_PATHS`). Vérifie les sauvegardes avant de les retirer.
- **`enemy_spawner.tscn` n'est utilisé dans aucun étage** : les ennemis sont placés à la main et reviennent quand on recharge la scène.
- **Navigation dans les tests** : Godot prépare la carte de navigation en arrière-plan, et les images d'un test passent trop vite pour l'attendre. Ajoute un sol avec `_add_navigation()` de `tools/test_combat.gd`, sinon le test échoue au hasard.
- **Pause à l'impact dans les tests** : elle suit l'horloge, pas le jeu, et fausse les durées comptées en images. Coupe-la avec `_calm()` de `tools/test_riposte.gd`.
- **Versions plus proposées dans les tests** : la SP Guerrier ne propose que deux choix. `_offer_every_version()` de `tools/test_riposte.gd` remet les autres, pour vérifier leur code.
- **Ennemi déplacé dans un test** : loin de son point de départ, il y retourne et ne peut pas tomber. Change aussi son `_spawn_position`.
- **Souris dans une vraie fenêtre** : le jeu lit la position réelle de la souris de l'ordinateur. `_aim()` ne marche que sans affichage.
- **Mort du joueur dans un test** : elle charge le village et fausse tout ce qui suit. Donne-lui assez de PV pour un combat entier.
- **Curseur dans les tests** : sans affichage, la souris ne bouge pas seule. Utilise `_aim()` de `tools/test_skills.gd`.

## 4. Défauts connus

- La mort du joueur n'a pas de son : l'emplacement `player_death` de la bibliothèque audio est vide.
- Réinitialiser ses points, boire une potion, puis remettre les points en Vitalité soigne plus que la potion seule.
- L'étage 1 fini avec ses quêtes mène au niveau 6, pour un niveau conseillé de 4 à l'étage 2 : le début de l'étage 2 est facile.
