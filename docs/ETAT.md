# État du projet et carte du code

> **À lire en premier** pour reprendre le projet.
> **À mettre à jour dans chaque pull request ou commit direct** qui change l'avancement, l'architecture ou une façon de travailler.
> Les règles du jeu sont dans [GDD.md](GDD.md), le jeu terminé visé dans [VISION.md](VISION.md), la méthode de travail dans [AGENTS.md](../AGENTS.md).

**Dernière mise à jour : 23/12/2026** (base commune des ennemis et des boss).

## 1. Où en est le projet

La version actuelle est un test technique. Les lots « à choisir » et « prévus » ci-dessous datent d'avant la [vision](VISION.md) : ils sont à revoir d'après ses [étapes](VISION.md#7-étapes) avant d'en commencer un.

| Lot | État | Contenu |
|---|---|---|
| 1 à 5. Version 0.1 | ✅ fait | Village, étages 1 et 2, deux boss, quêtes, forgeron, spécialisations, sauvegarde, audio, menus |
| Mise en place | ✅ fait | Dossiers rangés par domaine, licences vérifiées, vérification et export automatiques, règles des agents |
| 6. Combat | ✅ fait | Enchaînement de trois coups, épée en main, esquive animée, attaque des squelettes, test automatique du combat |
| 6.1 Niveaux et fiche personnage | ✅ fait | Expérience, 20 niveaux, points à répartir entre quatre statistiques sur la touche C, reprise des anciennes parties, test automatique de la progression |
| 6.2 Assassin | ✅ fait | Troisième spécialisation, avec Pas de l'ombre, Marque et dague, animations de blessure et de mort, spécialisation active conservée au chargement, test automatique |
| 6.3 et suivants. Mécaniques | ⬜ à choisir | Inventaire et consommables variés, mini-carte ou boussole, ou Archer (aucune animation de tir dans les packs actuels) |
| Étage 3 | ⬜ prévu | Nouveau biome très contrasté, sa ville, ses quêtes et un nouveau type d'ennemi |
| Équilibrage global | ⬜ prévu | Or, PV des boss, cumul améliorations + spécialisation + statistiques. À faire une fois les mécaniques fixées. L'étage 1 fini avec ses quêtes mène déjà au niveau 6, pour un niveau conseillé de 4 à l'étage 2 |
| Habillage | ⬜ prévu | Remplacer les formes géométriques des donjons par des décors 3D cohérents avec KayKit |
| Sortie | ⬜ prévu | `.pck` séparé, icône et informations de l'exécutable, signature si la sortie est publique |

### Dernières étapes

Base de code préparée, sans rien changer en jeu : voir la [conception](superpowers/specs/2026-12-23-base-code-design.md).

1. ✅ **Compétences** : testées, puis sorties de `player.gd`.
2. ✅ **Ménage** : code copié regroupé, précautions inutiles retirées, une seule liste de quêtes.
3. ✅ **Ennemis et boss** : testés, puis réunis sur une base commune.

Ensuite : **construire une voie complète**, de préférence l'Assassin, qui a déjà sa dague, deux compétences et son test. Les rôles de ses 3 SP restent à définir par l'auteur du projet.

### Ce que la vision demande de retravailler

Analyse du code faite le 22/12/2026. Conclusion : garder cette base, ne pas repartir de zéro.

- **Barre de compétences** : deux emplacements seulement, et aucune compétence sans SP active. Il faudra aussi celles de la voie.
- **Effets sur les ennemis** : ralentir, étourdir ou empoisonner n'existe pas encore. À écrire une seule fois dans `base_enemy.gd`, quand une compétence validée en aura besoin.
- **Quêtes** : uniquement « vaincre X ennemis », avec une chaîne écrite à la main pour chaque étage. Il manque d'autres objectifs et les dialogues.
- **Sauvegardes** : conseil, à valider : repartir de zéro quand les voies arriveront, au lieu de convertir les parties du test technique. Il faudra alors adapter la règle d'[AGENTS.md](../AGENTS.md#sauvegardes).

### Petits travaux en attente

- Animation de sort du mage.
- Sons de pas et de mort.

### Défauts connus

- La description de la quête des shrooms annonce 7 ennemis, le jeu en demande 5.
- Au village, les zones du Maître des Quêtes et du forgeron se chevauchent. Entre les deux, E améliore l'arme au lieu de parler.
- Vaincre le Seigneur Squelette débloque l'étage 3, qui n'existe pas encore. Son portail ramène au village.

## 2. Carte du code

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
| Déplacement, attaque et esquive du joueur | `entities/player/player.gd` |
| Emplacements, recharges et visée des compétences | `entities/player/player_skills.gd` |
| Effet de chaque compétence | `combat/skills/`, un fichier par type |
| Enchaînement des coups et réglage de chaque coup | `combat/combo_tracker.gd`, `resources/attack_step.gd`, `data/attacks/` |
| Arme en main et sa couleur | `combat/held_sword.gd` |
| Dégâts, vitesse et amélioration de l'arme | `combat/weapon_manager.gd` |
| Niveaux, expérience et points des statistiques | `autoloads/player_state.gd`, `resources/progression_data.gd` |
| Fiche personnage | `ui/character_sheet.gd` |
| Points de vie et réception des dégâts | `combat/health_component.gd` |
| Marque de l'Assassin | `combat/health_component.gd` (dégâts), `combat/mark_indicator.gd` (anneau) |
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
| Barres, niveau, compétences et quêtes à l'écran | `ui/hud.gd` |
| Réglages de volume des deux menus | `ui/audio_settings_panel.gd` |
| Message « étage débloqué » | `ui/floor_unlock_banner.gd` |
| Sauvegarde et reprise des anciennes parties | `autoloads/save_manager.gd` |
| Sons et musiques | `autoloads/audio_manager.gd`, `data/audio_library.tres` |
| Tests | `tools/check_project.gd`, `tools/test_combat.gd`, `tools/test_progression.gd`, `tools/test_assassin.gd`, `tools/test_skills.gd`, `tools/test_world.gd`, `tools/test_enemies.gd` |

## 3. Recettes

Ajouter une arme, une quête, un ennemi ou un étage : voir [AGENTS.md](../AGENTS.md#ajouter-du-contenu).

| Je veux… | Je fais… |
|---|---|
| Régler un ennemi ou un boss | Ouvrir sa scène dans `entities/` et changer les valeurs du nœud racine dans l'Inspecteur |
| Régler une arme, un coup, une compétence ou une spécialisation | Ouvrir son `.tres` dans `data/` |
| Régler l'expérience, le niveau maximum ou une statistique | Ouvrir `data/progression.tres` |
| Régler les potions, l'armure ou la mort | Les valeurs en haut de `autoloads/player_state.gd` |
| Changer un son | Remplacer le fichier dans `data/audio_library.tres`, puis compléter `CREDITS.md`. Un nouvel identifiant s'ajoute aussi à `get_stream()` dans `resources/audio_library.gd`, sinon il reste muet |
| Vérifier le projet | Les commandes de la section [Vérifier](../AGENTS.md#vérifier) |
| Publier une version | La section [Publier une version](../README.md#publier-une-version) du README |

Après un changement de valeur qui figure dans le GDD, mets-le à jour en même temps.

## 4. Pièges connus

- **Une valeur a deux endroits** : celle de la scène l'emporte sur celle du script. Par exemple, le Seigneur Squelette a 720 PV dans sa scène, alors que `base_enemy.gd` en donne 45 par défaut.
- **`sp_cost` est un prix en or**, malgré son nom, qui fait penser aux spécialisations.
- **Constante `Array[PackedStringArray]`** : Godot 4.7.2 plante au démarrage. Utilise `Array[Array]`.
- **`uid` et `path`** : dans une scène, Godot suit l'`uid` avant le chemin. Après un remplacement de fichier à la main, l'ancien fichier peut continuer à se charger.
- **La vraie sauvegarde** : lancer le jeu ou un test utilise `%APPDATA%\Godot\app_userdata\JeuTest`. Pour tester, donne à Godot une variable `APPDATA` temporaire.
- **Ctrl + Suppr** supprime la sauvegarde en jeu, sans confirmation.
- **Anciennes quêtes** : `test_mannequin` et `quest_brutes` ne font plus partie des chaînes d'étage, mais restent chargées par `GameData` (`LEGACY_QUEST_PATHS`). Vérifie les sauvegardes avant de les retirer.
- **`enemy_spawner.tscn` n'est utilisé dans aucun étage** : les ennemis sont placés à la main et reviennent quand on recharge la scène.
- **Navigation dans les tests** : Godot prépare la carte de navigation en arrière-plan, et les images d'un test passent trop vite pour l'attendre. Ajoute un sol avec `_add_navigation()` de `tools/test_combat.gd`, sinon le test échoue au hasard.
- **Curseur dans les tests** : sans affichage, la souris ne bouge pas seule. Utilise `_aim()` de `tools/test_skills.gd`.
