# État du projet et carte du code

> **À lire en premier** pour reprendre le projet.
> **À mettre à jour dans chaque pull request** qui change l'avancement, l'architecture ou une façon de travailler.
> Les règles du jeu sont dans [GDD.md](GDD.md), la méthode de travail dans [AGENTS.md](../AGENTS.md).

**Dernière mise à jour : 22/12/2026** (création du document).

## 1. Où en est le projet

| Lot | État | Contenu |
|---|---|---|
| 1 à 5. Version 0.1 | ✅ fait | Village, étages 1 et 2, deux boss, quêtes, forgeron, spécialisations, sauvegarde, audio, menus |
| Mise en place | ✅ fait | Dossiers rangés par domaine, licences vérifiées, vérification et export automatiques, règles des agents |
| 6. Combat | 🟡 en relecture | [Pull request du combat](https://github.com/Simon-Van-Geel/jeu-test/pull/3) : enchaînement de trois coups, épée en main, esquive animée, attaque des squelettes. Reste : l'essai en jeu, puis la fusion |
| 7. Étage 3 | ⬜ à cadrer | Thème, ennemis, boss et ville à décider (GDD, section 9) |

### Pistes pour la suite

À valider avant de commencer :

- trancher l'expérience et les niveaux, avant d'équilibrer un troisième étage ;
- animations de blessure et de mort du joueur, animation de sort du mage ;
- sons de pas et de mort.

### Défauts connus

- Le nom du deuxième boss s'affiche « Seigneur Squelette] », avec un crochet en trop (`entities/bosses/boss_skeleton_lord.gd`, `boss_display_name`).
- La description de la quête des shrooms annonce 7 ennemis, le jeu en demande 5.
- L'expérience gagnée n'est enregistrée nulle part : `PlayerState` n'a ni `add_xp` ni `gain_xp`.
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

La pull request du combat ajoute l'enchaînement (`combat/combo_tracker.gd`, `resources/attack_step.gd`, `data/attacks/`), l'épée (`combat/held_sword.gd`) et le test du combat (`tools/test_combat.gd`).

## 3. Recettes

Ajouter une arme, une quête ou un étage : voir [AGENTS.md](../AGENTS.md#ajouter-du-contenu).

| Je veux… | Je fais… |
|---|---|
| Régler un ennemi ou un boss | Ouvrir sa scène dans `entities/` et changer les valeurs du nœud racine dans l'Inspecteur |
| Régler une arme, une compétence ou une spécialisation | Ouvrir son `.tres` dans `data/` |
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
