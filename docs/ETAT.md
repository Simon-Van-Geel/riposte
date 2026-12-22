# État du projet et carte du code

> **À lire en premier** pour reprendre le projet.
> **À mettre à jour dans chaque pull request** qui change l'avancement, l'architecture ou une façon de travailler.
> Les règles du jeu sont dans [GDD.md](GDD.md), la méthode de travail dans [AGENTS.md](../AGENTS.md).

**Dernière mise à jour : 22/12/2026** (combat fusionné, feuille de route).

## 1. Où en est le projet

| Lot | État | Contenu |
|---|---|---|
| 1 à 5. Version 0.1 | ✅ fait | Village, étages 1 et 2, deux boss, quêtes, forgeron, spécialisations, sauvegarde, audio, menus |
| Mise en place | ✅ fait | Dossiers rangés par domaine, licences vérifiées, vérification et export automatiques, règles des agents |
| 6. Combat | ✅ fait | Enchaînement de trois coups, épée en main, esquive animée, attaque des squelettes, test automatique du combat |
| 6.1 Niveaux et fiche personnage | ⬜ prochain | L'expérience fait monter de niveau : soin complet, effet visuel et son. Fiche personnage sur la touche C (Force, Vitalité, Esprit, Agilité), sauvegardée sans casser les anciennes parties |
| 6.2 et suivants. Mécaniques | ⬜ à choisir | Inventaire et consommables variés, mini-carte ou boussole, ou troisième spécialisation (Assassin ou Archer, par exemple) |
| Étage 3 | ⬜ prévu | Nouveau biome très contrasté, sa ville, ses quêtes et un nouveau type d'ennemi |
| Équilibrage global | ⬜ prévu | Or, PV des boss, cumul améliorations + spécialisation + statistiques. À faire une fois les mécaniques fixées |
| Habillage | ⬜ prévu | Remplacer les formes géométriques des donjons par des décors 3D CC0 cohérents avec KayKit |
| Sortie | ⬜ prévu | `.pck` séparé, icône et informations de l'exécutable, signature si la sortie est publique |

### Petits travaux en attente

- Animations de blessure et de mort du joueur, animation de sort du mage.
- Sons de pas, de mort et de montée de niveau.

### Défauts connus

- Le nom du deuxième boss s'affiche « Seigneur Squelette] », avec un crochet en trop (`entities/bosses/boss_skeleton_lord.gd`, `boss_display_name`).
- La description de la quête des shrooms annonce 7 ennemis, le jeu en demande 5.
- L'expérience gagnée n'est enregistrée nulle part : `PlayerState` n'a ni `add_xp` ni `gain_xp`. Le jalon 6.1 règle ce point ; `save_manager.gd` prévoit déjà les champs `level` et `xp`.
- Vaincre le Seigneur Squelette débloque l'étage 3, qui n'existe pas encore. Son portail ramène au village.
- La spécialisation active n'est pas rétablie au chargement : `save_manager.gd` écrit `active_sp_id`, mais ne le relit pas. Le joueur doit appuyer de nouveau sur T.

## 2. Carte du code

```
data/*.tres ──► GameData (armes, quêtes, étages)
                   │
   ┌───────────────┼────────────────┬─────────────────┐
   ▼               ▼                ▼                 ▼
QuestManager ─► SPManager     InventoryManager    PlayerState
(progression)   (spécialisation) (or, minerai, arme) (PV, potions, étages)
   ▲               │                │                 │
   │               ▼                ▼                 ▼
ennemis vaincus   Player + WeaponManager ──► HealthComponent des ennemis
                                    │
                 HUD, menus, PNJ ◄──┴──► SaveManager (user://savegame.save)
```

Les gestionnaires communiquent par signaux. Leur ordre de chargement compte : voir [AGENTS.md](../AGENTS.md#architecture).

| Je cherche… | Fichier |
|---|---|
| Déplacement, attaque, esquive, compétences du joueur | `entities/player/player.gd` |
| Enchaînement des coups et réglage de chaque coup | `combat/combo_tracker.gd`, `resources/attack_step.gd`, `data/attacks/` |
| Épée en main et sa couleur | `combat/held_sword.gd` |
| Dégâts, vitesse et amélioration de l'arme | `combat/weapon_manager.gd` |
| Points de vie et réception des dégâts | `combat/health_component.gd` |
| Secousses et pauses à l'impact | `combat/combat_juice.gd` |
| Zones d'alerte au sol | `combat/attack_telegraph.gd` |
| Ennemis au corps à corps et à distance | `entities/enemies/enemy.gd`, `enemy_ranged.gd` |
| Boss | `entities/bosses/boss_guardian.gd`, `boss_skeleton_lord.gd` |
| Maître des quêtes et forgeron | `entities/npcs/npc.gd`, `blacksmith.gd` |
| Portail, fontaine, butin, zones | `world/` |
| Barres, compétences et quêtes à l'écran | `ui/hud.gd` |
| Sauvegarde et reprise des anciennes parties | `autoloads/save_manager.gd` |
| Sons et musiques | `autoloads/audio_manager.gd`, `data/audio_library.tres` |
| Tests | `tools/check_project.gd`, `tools/test_combat.gd` |

## 3. Recettes

Ajouter une arme, une quête ou un étage : voir [AGENTS.md](../AGENTS.md#ajouter-du-contenu).

| Je veux… | Je fais… |
|---|---|
| Régler un ennemi ou un boss | Ouvrir sa scène dans `entities/` et changer les valeurs du nœud racine dans l'Inspecteur |
| Régler une arme, un coup, une compétence ou une spécialisation | Ouvrir son `.tres` dans `data/` |
| Régler les potions, l'armure ou la mort | Les valeurs en haut de `autoloads/player_state.gd` |
| Changer un son | Remplacer le fichier dans `data/audio_library.tres`, puis compléter `CREDITS.md` |
| Vérifier le projet | Les commandes de la section [Vérifier](../AGENTS.md#vérifier) |
| Publier une version | La section [Publier une version](../README.md#publier-une-version) du README |

Après un changement de valeur qui figure dans le GDD, mets-le à jour dans la même pull request.

## 4. Pièges connus

- **Une valeur a deux endroits** : celle de la scène l'emporte sur celle du script. Par exemple, le Seigneur Squelette a 720 PV dans sa scène et 360 par défaut dans son script.
- **`sp_cost` est un prix en or**, malgré son nom, qui fait penser aux spécialisations.
- **`uid` et `path`** : dans une scène, Godot suit l'`uid` avant le chemin. Après un remplacement de fichier à la main, l'ancien fichier peut continuer à se charger.
- **La vraie sauvegarde** : lancer le jeu ou un test utilise `%APPDATA%\Godot\app_userdata\JeuTest`. Pour tester, donne à Godot une variable `APPDATA` temporaire.
- **Ctrl + Suppr** supprime la sauvegarde en jeu, sans confirmation.
- **Anciennes quêtes** : `test_mannequin` et `quest_brutes` ne font plus partie des chaînes d'étage, mais restent chargées par `GameData`. Vérifie les sauvegardes avant de les retirer.
- **`enemy_spawner.tscn` n'est utilisé dans aucun étage** : les ennemis sont placés à la main et reviennent quand on recharge la scène.
