# Conception : Lancer de bouclier, quatrième compétence de la SP 1 (lot 7.2)

Statut : validé par Simon le 24 décembre 2026. Les points marqués † sont des choix faits en écrivant, à corriger s'ils déplaisent en jouant.

## But

Donner à la SP 1 de quoi gérer un groupe, son point faible, sans affaiblir son principe : attendre le bon moment, faire tomber, exécuter.

## Règles

**Lancer de bouclier, touche 3**
- Le bouclier part sur l'[ennemi visé](../../GDD.md#5-compétences-et-spécialisations-sp), à 6 m au plus, puis rebondit jusqu'à 3 fois : 4 ennemis touchés au maximum.
- Chaque rebond va vers l'ennemi le plus proche, à moins de 6 m de l'ennemi touché. Jamais deux fois le même.
- × 1 à chaque ennemi, sans perte. Recharge 8 s. Il ne fait pas tomber : c'est réservé à la Riposte.
- Il ne traverse pas les murs. Sans ennemi à portée, ou derrière un mur, il ne part pas et ne se recharge pas.
- Le bouclier quitte la main, puis y revient. Pendant ce temps, le joueur bouge, attaque et riposte normalement.
- Il sélectionne l'ennemi visé, sans lancer l'attaque : le joueur reste à distance s'il le veut †.
- Une cible morte pendant le vol ne coûte pas de rebond : il repart vers la plus proche †.
- La mort du joueur l'arrête †.

**Potion** : elle passe de 3 à 4, avec ou sans SP.

**Exécution** : si un ennemi est sélectionné, elle ne vise que lui. Trop loin, elle ne part pas, au lieu de frapper celui sous le curseur. Sans sélection, rien ne change. × 2 debout et × 4 à terre sont gardés.

**PV du Gardien** : gardés à 1080.

## Approches

| Approche | Pour ou contre |
|---|---|
| **Un objet qui suit sa cible** (choisie) | Touche toujours, même un ennemi qui bouge ; le joueur reste libre |
| Agrandir le projectile de la Boule d'Arcane | Il file tout droit et sert aussi à la Riposte : deux comportements dans un seul script |
| Tous les dégâts d'un coup, avec une simple traînée | Plus court à écrire, mais on ne voit plus le bouclier rebondir |

## Pas dans ce lot

Variantes, amélioration de la SP, groupes plus gros. Les groupes actuels comptent 2 ou 3 ennemis : les derniers rebonds servent rarement.
