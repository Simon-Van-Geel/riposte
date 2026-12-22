# Journal des modifications

Format inspiré de [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/).

## [Non publié]

### Modifié
- Scènes et scripts rangés par domaine (`scenes`, `entities`, `world`, `ui`, `combat`).
- Fichiers `ennemy*` renommés en `enemy*`.
- `GameData` activé comme premier autoload ; le catalogue d'armes est dans `data/weapon_database.tres`.
- Origine et licence CC0 de tous les assets vérifiées.

### Ajouté
- Reprise des sauvegardes v0.1 malgré le déplacement des scènes.
- Documentation, crédits, modèles GitHub, vérification et export automatiques.
- Règles communes aux agents dans `AGENTS.md`.
- Règles du jeu dans `docs/GDD.md` et état du projet dans `docs/ETAT.md`.

## [0.1] - 2026-12-19

### Ajouté
- Village, étage 1 (Clairière) et étage 2 (Ruines), reliés par un portail avec sélection d'étage.
- Combat avec esquive, compétences et potions ; ennemis au corps à corps et à distance ; deux boss.
- Quêtes, forgeron, améliorations d'arme et d'armure, butin.
- Menu principal, menu pause, sauvegarde, musiques et effets sonores.
