# Riposte

Petit action-RPG 3D en vue du dessus, fait avec Godot 4.7 et GDScript. On part du village, on enchaîne les quêtes, on améliore son équipement chez le forgeron et on affronte le boss de chacun des deux étages du donjon.

C'est un projet personnel, fait pour le plaisir. Il est jouable du début à la fin, sans suite prévue.

![Combat à l'étage 2 : le bouclier accroche un squelette à terre](docs/screenshots/combat.png)

| Étage 1, la Clairière | Boss de l'étage 2 | Choix des compétences |
| --- | --- | --- |
| ![Étage 1](docs/screenshots/etage-1.png) | ![Boss](docs/screenshots/boss.png) | ![Menu des compétences](docs/screenshots/menu-sp.png) |

## Ce que contient le projet

- **Combat** : enchaînement de trois coups calé sur les animations, attaques ennemies annoncées au sol, et une Riposte qui bloque un coup et le rend.
- **Trois spécialisations** : Guerrier, Mage et Assassin. Celle du Guerrier fait tomber les ennemis, puis propose deux façons de jouer pour chacune de ses trois compétences numérotées.
- **Progression** : niveaux, statistiques, quêtes, armes et améliorations.
- **Contenu réglable sans code** : armes, compétences, quêtes et spécialisations sont des ressources Godot (`data/`).
- **Sauvegarde** : copie de secours en cas de coupure, et reprise des parties des anciennes versions.
- **Tests automatiques** : onze scripts jouent des combats sans affichage et vérifient les règles, sur chaque pull request.

## Réalisation

J'ai conçu le jeu, fait les choix et testé les mécaniques en jouant. Le code a été écrit avec l'aide d'agents IA ; les règles que je leur donne sont dans [AGENTS.md](AGENTS.md).

Les modèles, musiques et sons sont créés par des humains : voir [CREDITS.md](CREDITS.md).

## Jouer

Télécharge la dernière version Windows dans les [releases](https://github.com/Simon-Van-Geel/riposte/releases), décompresse l'archive et lance `Riposte.exe`. L'exécutable n'est pas signé : Windows peut afficher un avertissement au premier lancement.

## Commandes

| Touche | Action |
| --- | --- |
| Clic gauche ou droit | Se déplacer, sélectionner un ennemi |
| A, ou un deuxième clic | Attaquer l'ennemi sélectionné |
| Espace | Riposte : bloquer le prochain coup et le rendre |
| 1, 2, 3 | Compétences : Charge, Tourbillon et Coup de bouclier, ou celles de la spécialisation active |
| 4 | Boire une potion |
| R | Changer de spécialisation (SP) |
| T | Activer ou désactiver la spécialisation |
| E | Interagir |
| C | Fiche personnage : répartir ses points (Maj + clic : 5 à la fois) |
| P | Menu de la SP : choisir la version de chaque compétence |
| F, G | Chez le forgeron : améliorer l'armure, acheter l'arme suivante |
| Échap | Pause |
| F9 | Sauvegarder |
| Ctrl + Suppr | Supprimer la sauvegarde, sans confirmation |

## Développer

1. Installe [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (version standard, sans .NET).
2. Clone le dépôt, puis importe `project.godot` dans Godot.
3. Lance le projet avec F5.

Pour vérifier que tous les scripts, scènes et ressources se chargent :

```sh
godot --headless --path . --import
godot --headless --path . --script res://tools/check_project.gd
```

La même vérification tourne sur chaque pull request et à chaque envoi sur `master`.

## Structure

| Dossier | Contenu |
| --- | --- |
| `scenes/` | Village, étages et décors (`props/`) |
| `entities/` | Joueur, ennemis, boss et PNJ |
| `combat/` | Armes, projectiles, points de vie, effets d'impact |
| `world/` | Portail, fontaine, butin, apparition des ennemis, zones |
| `ui/` | Menus, HUD et transitions |
| `autoloads/` | Gestionnaires globaux : sauvegarde, quêtes, inventaire, audio |
| `resources/` | Définition des types de données |
| `data/` | Armes, quêtes, compétences, spécialisations et niveaux |
| `assets/` | Modèles 3D et sons |
| `tools/` | Scripts de vérification et de CI |
| `docs/` | [Règles du jeu](docs/GDD.md) et [carte du code](docs/CODE.md) |

## Publier une version

1. Mets à jour `CHANGELOG.md`.
2. Crée et pousse un tag : `git tag vX.Y`, puis `git push origin vX.Y`.
3. GitHub Actions exporte le jeu et publie la release.

## Licence

Le code est sous licence [MIT](LICENSE). Les assets gardent la licence de leurs auteurs, indiquée dans [CREDITS.md](CREDITS.md).
