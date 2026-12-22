# Mise en place du projet

Validé le 2026-12-22. Ce document tient lieu de conception et de plan.

## But

Partir d'une base claire avant le prochain lot : une description fidèle au dépôt, des règles lues automatiquement par les agents et des licences vérifiées.

## Étapes

- [x] Mettre `master` à jour et travailler sur `chore/mise-en-place`.
- [x] Activer `GameData` en premier autoload et créer `data/weapon_database.tres`.
- [x] Contrôler le catalogue dans `tools/check_project.gd`, donc aussi dans la CI.
- [x] Comparer une sauvegarde v0.1 avant et après, tester une nouvelle partie et un paquet exporté.
- [x] Vérifier l'origine et la licence de chaque asset, puis compléter `CREDITS.md`.
- [x] Écrire `AGENTS.md`, et un `CLAUDE.md` qui y renvoie.

## Approches

- **Règles des agents** : un `AGENTS.md` commun à Antigravity et Claude Code, plutôt que deux fichiers à tenir synchronisés.
- **GameData** : l'activer, plutôt que le supprimer. Le code le consulte déjà partout et ne fonctionnait que par ses solutions de secours.
- **Catalogue d'armes** : `weapon_database.tres` remplace la liste de chemins de `game_data.gd`, pour ne pas maintenir la même liste deux fois au même endroit.

## Hors périmètre

- Vraie animation de mêlée du joueur et amélioration du combat : prochain lot.
- Étage 3.
- Découpage des gros scripts (`player.gd`, boss).
