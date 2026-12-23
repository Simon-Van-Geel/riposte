# Conception : SP 1 du Guerrier, trois compétences (lot 7.2)

Statut : validé par Simon le 23 décembre 2026. Les points marqués † sont des choix faits en écrivant ou en construisant, à corriger s'ils déplaisent en jouant.

## But

Attendre le bon moment, faire tomber l'ennemi, puis le finir d'un coup énorme. Référence de Simon : le Gladiateur, SP 5 de l'Escrimeur dans NosTale (coup de bouclier, provocation, exécution). Le grand moment du combat est un boss qui s'écroule parce qu'on a bien lu son attaque.

## Ce que le joueur verra

| Touche | Compétence | Effet | Recharge |
|---|---|---|---|
| Espace | **Riposte renforcée** | La Riposte de base, mais l'ennemi tombe : 2,5 s, ou 1,5 s pour un boss | 6 s |
| 1 | **Exécution** | L'épée se lève 0,6 s puis s'abat sur l'ennemi visé, à moins de 3 m : × 2, ou × 4 s'il est à terre | 8 s |
| 2 | **Coup de bouclier** | Bond jusqu'à 6 m sur l'ennemi visé : × 1, puis + 20 % de dégâts reçus pendant 5 s | 8 s |

Un combat de boss : il annonce sa frappe, on la bloque, il tombe, on bondit sur lui, on l'exécute avant qu'il se relève.

## Règles

**À terre**
- Seule une Riposte réussie fait tomber. Un tir renvoyé fait aussi tomber l'ennemi qu'il touche.
- L'ennemi ne fait rien et son attaque en cours est annulée. Le frapper ne le relève pas.
- Après ce temps, il se relève en 0,4 s, puis attend 0,5 s avant d'attaquer †. Il compte comme à terre jusqu'à ce qu'il soit debout †.
- Un ennemi qui rentre à son point de départ ne tombe pas †.
- Tué à terre, il ne se relève pas pour mourir †.

**Exécution**
- Le joueur ne bouge pas pendant l'élan. Un clic est retenu pour la fin, comme pendant la garde †.
- La Riposte peut l'interrompre : la recharge de l'Exécution est alors perdue.
- Le × 4 se décide à l'impact, pas au départ. Si la cible est partie à plus de 3,5 m ou morte, le coup est dans le vide †.
- Sans ennemi visé à portée, elle ne part pas et ne se recharge pas.

**Coup de bouclier**
- Le joueur passe entre les autres ennemis †. Si un mur sépare les deux, il ne part pas †.
- Le bonus de dégâts utilise le mécanisme de la Marque de l'Assassin, avec un anneau d'une autre couleur †. Les deux ne s'additionnent pas.

**La carte**
- La carte Guerrier actuelle devient cette SP, avec le même identifiant : une ancienne sauvegarde la garde. Dégâts × 1,5 et vitesse × 1,2 ne changent pas.
- Charge et Tourbillon ne sont plus disponibles quand elle est active. Ils reviennent en la désactivant.
- Les deux Ripostes partagent la même recharge, sinon changer de SP en rendrait une deuxième aussitôt †.
- La Riposte renforcée repousse moins que celle de base : l'ennemi tombe à portée d'Exécution †.
- Une touche 1 ou 2 pressée jusqu'à 0,3 s trop tôt est retenue, pour toutes les SP † : sans cela, celle pressée pendant le contre-coup serait perdue.

## Mesures

Combats simulés, joueur qui bloque un quart de seconde après l'annonce, spécialisation active, durée et PV perdus :

| Combat | Arme | Épée seule | Ancienne carte (Charge, Tourbillon) | Nouvelle carte |
|---|---|---|---|---|
| Gardien | Epée débutante | 9,8 s, 152 PV | 7,7 s, 38 PV | 3,4 s, 0 PV |
| Seigneur Squelette | Epée décente | 13,0 s, 354 PV | 10,7 s, 240 PV | 6,6 s, 120 PV |
| Seigneur Squelette | Epee tranchante | 9,0 s, 316 PV | 7,1 s, 120 PV | 4,0 s, 0 PV |
| 3 orcs | Epée débutante | 10,7 s, 300 PV | 7,3 s, 90 PV | 7,3 s, 90 PV |
| 3 squelettes guerriers | Epée décente | 7,5 s, 300 PV | 2,9 s, 80 PV | 5,7 s, 160 PV |

- **Les boss avaient trop peu de PV pour cette SP** : dans ces combats, ils ne tombent qu'une fois. Sans la Riposte, le Seigneur prend 12,1 s et 354 PV : c'est bien elle qui fait la différence.
- **Contre un groupe rapide**, la SP est deux fois plus lente que le Tourbillon, comme prévu.
- Un joueur qui met un quart de seconde entre chaque touche exécute un boss 0,8 s avant qu'il soit debout.

**PV des boss triplés**, décision de Simon le 23 décembre 2026, après avoir vu ces mesures. Mêmes combats, le joueur ne s'écarte jamais des attaques :

| Combat | Arme | Classe de base | SP Guerrier |
|---|---|---|---|
| Gardien, 1080 PV | Epée débutante | 30,8 s, 228 PV | 17,3 s, 114 PV, 3 chutes |
| Seigneur Squelette, 2160 PV | Epée décente | 44,9 s, 910 PV | 25,9 s, 518 PV, 4 chutes |
| Seigneur Squelette, 2160 PV | Epee tranchante | 33,9 s, 752 PV | 17,6 s, 360 PV, 3 chutes |

## Approches

| Approche | Pour ou contre |
|---|---|
| **Seule la Riposte fait tomber** (choisie) | Tout repose sur le bon moment ; faire tomber un boss est une récompense |
| Le Coup de bouclier aussi, comme dans NosTale | Plus régulier, mais la Riposte compte moins |
| Provocation sur 3 | Écartée par Simon |

## Pas dans ce lot

- **La quatrième compétence** : choisie après avoir joué. Idée préférée de Simon : un bouclier lancé qui rebondit. À surveiller en jouant : la SP n'a rien contre un groupe.
- Variantes, amélioration de la SP, arrivée progressive des compétences, choix de la première SP, nom de la SP.

## À éviter

- Un ennemi qui se relève sans qu'on ait eu le temps d'agir, ou un boss qui ne joue plus.
- Un ennemi mort qui se redresse, ou qui glisse au lieu de tomber.
- Une touche ignorée au moment où tout s'enchaîne.

## Assets

Animation `Melee_2H_Attack_Chop` de KayKit Character Animations 1.1, pack déjà crédité, CC0. Les chutes utilisent l'animation de mort de chaque ennemi, rejouée à l'envers pour se relever.
