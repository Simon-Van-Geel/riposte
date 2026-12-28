# JeuTest

Petit action-RPG 3D en vue du dessus, fait avec Godot 4.7. On part du village, on enchaîne les quêtes, on améliore son équipement chez le forgeron et on affronte le boss de chaque étage pour débloquer le suivant.

![Étage 1, la Clairière](docs/screenshots/etage-1.png)

| Village | Étage 2, les Ruines |
| --- | --- |
| ![Village](docs/screenshots/village.png) | ![Étage 2](docs/screenshots/etage-2.png) |

## Jouer

Télécharge la dernière version Windows dans les [releases](https://github.com/Simon-Van-Geel/jeu-test/releases), décompresse l'archive et lance `JeuTest.exe`.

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
| `docs/` | [Vision du jeu terminé](docs/VISION.md), [règles du jeu](docs/GDD.md), [état du projet](docs/ETAT.md) et conceptions |

## Publier une version

1. Mets à jour `CHANGELOG.md`.
2. Crée et pousse un tag : `git tag v0.2`, puis `git push origin v0.2`.
3. GitHub Actions exporte le jeu et publie la release.

## Crédits

Les auteurs des modèles, musiques et sons sont listés dans [CREDITS.md](CREDITS.md).
