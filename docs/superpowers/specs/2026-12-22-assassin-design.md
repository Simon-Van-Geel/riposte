# Conception : spécialisation Assassin (lot 6.2)

Statut : proposition validée par Simon le 22 décembre 2026. Les points marqués † sont des précisions ajoutées à l'écriture, à confirmer à la relecture.

## But

Donner une nouvelle façon de se battre : rapide, précise, centrée sur une seule cible.

## Ce que le joueur verra

1. En rendant la quête des mages de l'étage 2, il débloque l'Assassin, à temps pour le Seigneur Squelette.
2. Avec R puis T, il devient violet † et tient une dague à la place de l'épée.
3. **1, Pas de l'ombre** : il apparaît derrière l'ennemi visé, le frappe, puis continue de l'attaquer †.
4. **2, Marque** : un anneau violet † entoure l'ennemi, qui reçoit plus de dégâts.
5. Il a un geste quand il est blessé à l'arrêt †, et tombe quand il meurt.
6. Sa spécialisation reste active quand il recharge la partie.

## Règles

Valeurs de départ, réglables dans les ressources.

| | Dégâts | Vitesse | Compétence 1 | Compétence 2 |
|---|---|---|---|---|
| Assassin | × 1,4 | × 1,35 | Pas de l'ombre : × 1,6, recharge 4 s, portée 8 m † | Marque : + 30 % de dégâts reçus pendant 5 s, recharge 8 s, portée 8 m † |

- **Ennemi visé** † : celui sous le curseur, sinon le plus proche du curseur à moins de 1,5 m, sinon celui que le joueur attaque déjà.
- Sans ennemi visé à portée, la compétence ne part pas et ne se recharge pas †.
- « Derrière » veut dire du côté opposé au joueur †. Si un mur gêne, il arrive sur un côté libre. Un ennemi inatteignable à pied ne peut pas être visé par le Pas de l'ombre †.
- La Marque augmente tous les dégâts reçus par la cible, même après un changement de spécialisation †. La relancer remet la durée à 5 s, sans cumul †.
- Une partie qui a déjà rendu la quête des mages reçoit l'Assassin au chargement.
- La mort désactive toujours la spécialisation.
- Le geste de blessure ne coupe ni une attaque, ni une course, ni une esquive †.

## Approches envisagées

| Approche | Avantage | Limite |
|---|---|---|
| **A. Assassin (choisie)** | Change le combat, dague et animations disponibles | Deux nouveaux types de compétence à coder |
| B. Archer | Combat à distance | Aucune animation de tir trouvée, rôle proche du Mage |
| C. Inventaire ou mini-carte | Plus de choix ou de clarté | N'améliore pas les sensations de combat |

Pour la réalisation : les compétences existantes ne savent pas viser un ennemi précis. On ajoute donc deux types de compétence, plutôt que de détourner Transfert.

## Aussi dans ce lot

- Animations de blessure et de mort du joueur, déjà dans le projet.
- Spécialisation active rétablie au chargement.
- Nom « Seigneur Squelette » sans crochet.

## Hors du lot

Archer, amélioration des spécialisations, équilibrage global, étage 3, nombre de shrooms de la quête, nouveaux sons.

## À éviter

- Casser une sauvegarde, traverser un mur, ou perdre une recharge sans effet.
- Tout asset qui n'est pas CC0. La dague vient de KayKit Adventurers 2.0, déjà crédité.
