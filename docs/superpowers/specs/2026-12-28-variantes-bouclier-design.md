# Conception : Percée et Rappel, variantes de bouclier du Guerrier (lot 7.2)

Statut : les deux idées sont choisies par Simon le 28 décembre 2026, à juger en jouant. Les points marqués † sont des choix faits en écrivant, à corriger s'ils déplaisent.

## But

Donner une variante à chaque compétence de la SP 1, après [Onde de choc et Sentence](2026-12-28-variantes-guerrier-design.md). Ces deux-là parlent de placement : passer à travers un groupe, ou se placer pour que le bouclier le traverse.

## Règles

**Percée, variante du Coup de bouclier**
- Même visée : l'ennemi sélectionné ou sous le curseur, à 6 m au plus, avec un chemin direct.
- Le bond part en ligne droite vers lui et ne tourne plus †. Il touche tous les ennemis à moins de 1,2 m de cette ligne, une fois chacun, quand le joueur passe à leur hauteur : dégâts × 1, puis fragilisés (+ 20 % reçus, 5 s).
- Un mur ou un poteau entre le joueur et l'ennemi visé l'empêche de partir, sans perdre la recharge †.
- Il s'arrête derrière le dernier, juste à portée d'épée, à 9 m au plus du départ †.
- Le joueur ne finit jamais dans un ennemi, dans un mur ou hors du sol. Sans place derrière le dernier, il s'arrête plus tôt ; s'il n'y en a nulle part, il s'arrête devant l'ennemi visé, comme le Coup de bouclier.
- À l'arrivée, il se retourne et attaque l'ennemi visé s'il est à portée d'épée, sinon l'ennemi touché le plus proche, qui devient sélectionné †. Revenir vers l'ennemi visé échouait souvent : les autres lui barraient la route.
- Aucun recul † : les ennemis restent en ligne pour la suite. Personne ne tombe : seule la Riposte met à terre.
- Recharge 10 s au lieu de 8 †.

**Rappel, variante du Lancer de bouclier**
- Le bouclier part vers l'ennemi visé, le touche (× 1), puis attend là où il l'a touché, sans rebondir †. C'est le joueur qui choisit d'où il reviendra.
- Une deuxième pression le ramène en ligne droite vers le joueur. Il touche chaque ennemi à moins de 1 m de lui, une fois au retour (× 1), y compris l'ennemi visé.
- Tant qu'il attend, il ne blesse personne. Il revient seul au bout de 5 s †, avec les mêmes dégâts.
- Pressée pendant l'aller, la touche est retenue : il revient dès qu'il a touché †.
- Si l'ennemi visé disparaît pendant l'aller, il finit son vol à sa dernière place et attend †.
- Le rappel marche à tout moment tant que le joueur est vivant, même pendant une garde ou un bond †.
- Au retour, il traverse les murs et blesse aussi derrière †.
- Changer de SP ou de variante le fait revenir aussitôt, même à l'aller †. La mort du joueur l'arrête, comme aujourd'hui.
- Au retour, les ennemis touchés sont légèrement poussés dans le sens du vol, donc vers le joueur †.
- Recharge 10 s au lieu de 8, comptée dès le lancer †. La barre de compétences montre quand le rappel est possible.
- Les autres compétences restent utilisables sans le bouclier en main †, comme pendant le vol aujourd'hui.

## Approches

| Approche | Pour ou contre |
|---|---|
| **Rappel : le même bouclier volant, avec une attente réglée dans la compétence** (choisie) | Une seule classe à suivre. Remettre des rebonds ne demande que de changer une valeur |
| Rappel : un deuxième type de bouclier | Vol, reprise en main et mort du joueur seraient écrits deux fois |
| **Percée : un nouvel effet qui part du Coup de bouclier** (choisie) | Le bond de départ ne change pas |
| Percée : une condition dans le Coup de bouclier | Moins de fichiers, mais deux déplacements mêlés dans un seul |

## Découpage

| Lot | Fichiers |
|---|---|
| Base commune | `resources/skill_data.gd`, `data/`, l'entrée de Percée dans `entities/player/player_skills.gd`, règles |
| Percée | `combat/skills/shield_pierce_skill.gd`, `combat/skills/shield_bash_skill.gd`, `tools/test_warrior_sp.gd` |
| Rappel | `combat/thrown_shield.gd`, `combat/skills/shield_throw_skill.gd`, `entities/player/player_skills.gd`, `entities/player/player.gd`, `ui/hud.gd`, `ui/skill_slot.*`, `tools/test_shield_recall.gd` (nouveau) |
| Intégration | documentation, vérification GitHub, essai des deux ensemble |

## Pas dans ce lot

Garde obstinée, Coup chargé, Va-et-vient et Bouclier planté, puis les niveaux d'amélioration.

## À vérifier en jouant

- Percée : voit-on où l'on va s'arrêter ? Finir derrière le groupe est-il utile ou dangereux ?
- Rappel : pense-t-on à rappuyer ? Cinq secondes, est-ce trop long ou trop court ?
- Sans rebonds, Rappel paraît-il plus faible que la version de départ ?
