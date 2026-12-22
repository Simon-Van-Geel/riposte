# Conception : niveaux et fiche personnage (jalon 6.1)

Statut : validée par Simon le 22 décembre 2026. Approche B (points à répartir) choisie le 22 décembre 2026.

## But

Donner un vrai effet à l'expérience : chaque combat fait avancer le personnage, et chaque niveau donne un choix au joueur.

## Ce que le joueur verra

1. Une fine barre d'expérience et son niveau, sous la barre de vie.
2. À chaque niveau gagné : tous les PV rendus, un éclat doré autour du chevalier, un son et le message « Niveau 6 ! 3 points à répartir ».
3. La touche **C** ouvre la fiche personnage et met le jeu en pause. C ou Échap la ferme.
4. Dans la fiche : niveau, expérience, points restants, et pour chaque statistique ses points, son effet actuel et un bouton **+**. Maj + clic place 5 points d'un coup.
5. Un bouton **Réinitialiser** rend tous les points, gratuitement, n'importe où et autant de fois qu'on veut.
6. Tant qu'il reste des points, l'écran de jeu affiche « [C] Points à répartir : 3 ».

```
┌─ Chevalier ─────────── Niveau 6 ─┐
│ Expérience  ████░░░░░  185 / 600 │
│ Points à répartir : 3            │
│                                  │
│ Force     5  [+]  coups   +10 %  │
│ Vitalité  4  [+]  PV      +20    │
│ Esprit    3  [+]  compét. +6 %   │
│ Agilité   0  [+]  vitesse +0 %   │
│                                  │
│ [Réinitialiser]       [C] Fermer │
└──────────────────────────────────┘
```

## Approches envisagées

| Approche | Avantage | Limite |
| --- | --- | --- |
| A. Hausse automatique | La plus simple | La fiche ne sert à rien décider |
| **B. Points à répartir (choisie)** | Chaque niveau est une décision | Équilibrage plus délicat |
| C. Mixte | Personne ne se retrouve trop fragile | Choix rares et moins marquants |

## Règles

Valeurs de départ, réglables dans l'Inspecteur.

### Expérience et niveaux

- Le personnage commence au niveau 1. Passer du niveau N au suivant demande 100 × N points d'expérience.
- L'expérience en trop compte pour le niveau d'après. Un gros gain peut donner plusieurs niveaux d'un coup, avec une seule célébration.
- Niveau maximum : 20. L'expérience s'arrête alors de monter et la barre affiche « Niveau max ».
- Les gains des ennemis et des quêtes ne changent pas. En nettoyant chaque étage une fois avec ses quêtes, on finit l'étage 1 au niveau 6 et l'étage 2 au niveau 10.
- La mort ne fait perdre ni expérience, ni niveau, ni points.
- Monter de niveau rend les PV, pas les potions.

### Statistiques

Chaque niveau gagné donne 3 points, soit 57 au niveau 20. Il n'y a pas de limite par statistique.

| Statistique | Effet d'un point |
| --- | --- |
| Force | +2 % de dégâts des coups d'épée |
| Vitalité | +5 PV maximum |
| Esprit | +2 % de dégâts des compétences |
| Agilité | +1 % de vitesse d'attaque ; temps de recharge de l'esquive divisé par (1 + 1 % par point) |

- Ces bonus se multiplient avec l'arme, ses améliorations et la spécialisation. Les PV de Vitalité s'ajoutent à ceux de l'armure.
- Changer la Vitalité garde la même proportion de PV. Un joueur à la moitié de sa vie y reste : la réinitialisation ne peut ni soigner ni tuer.
- Un point placé agit tout de suite. Un coup déjà lancé garde sa vitesse.

### Anciennes parties

- Une partie sauvegardée avant ce lot reçoit, une seule fois, l'expérience de toutes ses quêtes rendues. Avec les deux chaînes finies, elle démarre au niveau 8 avec 21 points à placer.
- Elle est ensuite sauvegardée comme les autres. Rien d'autre ne change : arme, or, quêtes et étages restent identiques.

## Réalisation

- **Réglages** : une ressource `ProgressionData` (`resources/progression_data.gd`, `data/progression.tres`) contient toutes les valeurs ci-dessus et les calculs, sans dépendre d'une scène.
- **État** : `PlayerState` garde `level`, `xp` et les points placés, et reçoit l'expérience par `add_xp()`, que les ennemis, les boss et les quêtes appellent déjà. Il prévient l'interface par signaux. L'ordre des autoloads ne change pas.
- **Points restants** : calculés à partir du niveau et des points placés, jamais sauvegardés.
- **Dégâts** : `WeaponManager` distingue les dégâts des coups (Force) et ceux des compétences (Esprit). L'Agilité passe par sa vitesse d'attaque, donc les animations et les impacts restent synchronisés.
- **Fiche** : une scène `ui/character_sheet.tscn`, dans le HUD comme le menu pause. Elle ne s'ouvre pas si le joueur est mort, si un autre menu est ouvert ou pendant un changement de scène. Échap ferme la fiche sans ouvrir le menu pause.
- **Éclat** : il réutilise `HitVFX`, sans nouvel asset.
- **Son** : nouvel identifiant `level_up`, avec un son d'un pack Kenney CC0 déjà présent sur le PC. Simon le valide à l'oreille ; sinon, on choisit un autre pack CC0 ensemble.
- **Sauvegarde** : `level` et `xp` sont déjà prévus par `save_manager.gd` ; les points placés s'ajoutent à côté. L'absence de `xp` identifie une ancienne partie. Fermer la fiche après un changement sauvegarde la partie.
- **Sauvegarde incohérente** : si les points placés dépassent ceux du niveau, par exemple après un réglage, ils sont tous rendus au joueur.
- **Nouvelle partie** : niveau 1, sans expérience ni points.

## Paliers

Un commit par palier, sur la branche `feat/niveaux` :

1. Réglages, expérience, niveaux et sauvegarde, avec la reprise des anciennes parties.
2. Effet des quatre statistiques en combat.
3. Barre d'expérience et célébration du niveau.
4. Fiche personnage sur la touche C.
5. Vérification en jeu et documentation (`CHANGELOG.md`, `README.md`, `docs/GDD.md`, `docs/ETAT.md`).

## Vérification

- Un nouveau test automatique, ajouté à la CI, couvre : le passage de niveau, plusieurs niveaux d'un coup, le niveau maximum, l'effet de chaque statistique, la réinitialisation, l'aller-retour de sauvegarde, une ancienne partie et une sauvegarde incohérente.
- `test_combat` et `check_project` finissent par `0 échec(s)`.
- Une copie de la sauvegarde actuelle de Simon se charge au niveau 8 avec 21 points et garde tout le reste. La vraie sauvegarde n'est pas touchée.
- Captures de la barre, de la célébration et de la fiche.
- Simon joue et valide la sensation avant la fusion.

## Hors du lot

Rééquilibrage des ennemis et des étages (prévu plus tard ; les étages 1 et 2 seront plus faciles en attendant), nouvelles compétences, arbre de talents, statistiques sur l'équipement, inventaire, étage 3, activation de la spécialisation au chargement.
