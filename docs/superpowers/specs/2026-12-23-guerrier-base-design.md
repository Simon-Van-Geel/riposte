# Conception : Guerrier de base (lot 7.1)

Statut : choix principaux validés par Simon le 23 décembre 2026 : bouclier rond, dégâts rendus selon le coup bloqué, tirs renvoyés, immobile pendant la garde. Codé le même jour. Les autres points marqués † sont des précisions ajoutées à l'écriture, à juger en jouant.

## But

Se sentir Guerrier dès la première minute : trois compétences sans aucune SP, et une défense qui demande de choisir son moment au lieu de rouler. C'est aussi un aperçu des trois SP à venir : voir la [vision](../../VISION.md#4-les-sp).

## Ce que le joueur verra

1. Une nouvelle partie commence avec une épée, un petit bouclier rond † et trois compétences à l'écran.
2. **Espace, Riposte** : il s'arrête et lève son bouclier, entouré d'une lueur. S'il est frappé, le coup est bloqué net et il contre-attaque aussitôt.
3. **1, Charge** et **2, Tourbillon** : comme aujourd'hui, mais sans SP. Le Tourbillon a changé ensuite : voir [sa conception](2026-12-23-tourbillon-design.md).
4. La roulade n'existe plus. On sort des zones au sol en marchant, ou on y reste pour riposter.

## La Riposte

Valeurs de départ, réglables dans la ressource de la compétence.

| | Valeur |
|---|---|
| Durée de la garde | 1 s au plus |
| Recharge | 6 s, comptée depuis le début de la garde † |
| Dégâts rendus † | Les dégâts bloqués, plus × 1,5 les dégâts de l'arme |
| Protection après un blocage † | 0,3 s, le temps du contre-coup |

- **Elle bloque tout** : coups rapides, zones au sol, projectiles et grosses attaques des boss, d'où qu'ils viennent †.
- **Un seul coup** : la garde prend fin dès qu'elle a bloqué. Si rien ne vient, elle s'arrête au bout d'une seconde et la recharge est perdue.
- **Plus le coup bloqué est fort, plus la riposte fait mal** †. Avec l'épée de départ : 38 contre un shroom, 53 contre un orc, 61 contre le Gardien. C'est ce qui donne envie d'attendre le gros coup.
- **Près**, il frappe l'attaquant. **À plus de 4 m**, la riposte part vers lui comme un projectile †. Un tir de mage est donc renvoyé.
- Pendant la garde, il ne bouge pas. Un clic est retenu et exécuté à la fin †, pour qu'un clic nerveux ne casse pas la garde.
- Après le contre-coup, il continue d'attaquer cet ennemi, sauf si le joueur a cliqué ailleurs †.
- Lancer la garde annule le coup d'épée en cours, comme la roulade aujourd'hui. Elle ne part pas pendant une Charge, mais une touche pressée 0,15 s trop tôt est retenue †.
- Si l'attaquant est déjà mort, le coup est bloqué sans contre-coup †.

**Pourquoi une seconde** : les coups rapides partent en 0,2 s, trop vite pour réagir, et la plus longue attaque annoncée dure 0,9 s. Lever la garde quand la zone apparaît marche donc toujours. Le geste est facile, le choix est difficile : un boss frappe environ toutes les 3 s, on ne peut en riposter qu'une sur deux ou trois.

## Sortir des attaques en marchant

Calcul pour un joueur sans SP (6 m/s), collé à l'ennemi, donc dans le pire cas :

| Attaque | Annonce | Temps pour sortir | Reste pour réagir |
|---|---|---|---|
| Orc, frappe au sol | 0,65 s | 0,23 s | 0,42 s |
| Gardien, cercle | 0,9 s | 0,4 s | 0,5 s |
| Gardien, ligne | 0,85 s | 0,18 s | 0,67 s |
| Seigneur Squelette, cercle | 0,85 s | 0,42 s | 0,43 s |

C'est suffisant sur le papier. Un test jouera chacune de ces attaques avec 0,3 s de réaction. Si une attaque semble injuste en jouant, on allonge son annonce plutôt que de remettre une esquive.

## Autres règles

- **Une SP active remplace les compétences 1 et 2**, comme aujourd'hui. **La Riposte reste sur Espace avec toutes les SP actuelles** †, sinon elles n'auraient plus de défense.
- **SP Guerrier actuelle** : gardée jusqu'au lot 7.2 †. Elle donne les mêmes deux compétences, en plus fort. Son ordre change pour garder les mêmes touches : Charge sur 1, Tourbillon sur 2.
- **Mage et Assassin** : inchangés, ce sont des outils de test. Ils lèvent la garde sans bouclier, avec seulement la lueur †.
- **Agilité** : +1 % de vitesse d'attaque et de recharge des compétences par point, à la place de l'esquive. Au niveau 20 avec tous ses points dedans, la Riposte revient en 3,8 s : il faut toujours choisir quel coup bloquer.
- **Barre de compétences** : une seule barre pour tout, avec la touche, le nom et la recharge de chacune. Elle s'adapte au nombre de compétences.
- **Sauvegardes** : rien à convertir. Une ancienne partie se charge et reçoit les compétences de base.

## Sensations

La priorité du projet : la Riposte doit être le geste le plus satisfaisant du jeu.

- Au blocage : son de métal, courte pause à l'impact, secousse, éclat devant le bouclier et « Bloqué ! » à la place des dégâts.
- Au contre-coup : grand chiffre de dégâts et fort recul.
- Vu de la caméra, le bouclier est petit : la lueur doit suffire à voir que la garde est levée, et sa baisse à voir qu'elle finit.

## Approches envisagées

| Question | Choix | Écarté |
|---|---|---|
| Style de riposte | **Garde d'une seconde** : lisible et juste | Parade au moment exact : injouable contre des coups de 0,2 s. Riposte automatique : aucun choix |
| Dégâts rendus † | **Dégâts bloqués + arme** : récompense les gros coups et reste utile avec une meilleure arme | Arme seule : bloquer un shroom ou un boss reviendrait au même. Coup bloqué seul : faible dès l'étage 2 |
| Geste † | **Bouclier rond** de KayKit, fait pour cette animation | Épée seule : vu de la caméra, on ne comprend pas qu'il se protège |
| Où ranger les compétences de base | **Une liste réglable sur le joueur** | Un système de voies complet : inutile tant qu'il n'y a que le Guerrier |

## Assets

- Animations de garde, de blocage et de contre-coup : KayKit Character Animations 1.1, déjà crédité, CC0. Présence vérifiée dans le pack.
- Bouclier rond : KayKit Adventurers 2.0, déjà crédité, CC0.
- Sons de métal : packs Kenney déjà crédités, CC0.
- L'animation et le son de la roulade quittent le projet.

## Hors du lot

Les nouvelles SP, leurs variantes et leur amélioration, le choix de la guilde, l'étage 3, l'équilibrage global et les réglages des ennemis.

À prévoir pour le lot 7.2 : avec quatre compétences, la touche 3 sera prise et la potion devra changer de touche.

## À éviter

- Une garde qui rate sans qu'on comprenne pourquoi : tout ce qui blesse le joueur doit être bloqué.
- Une riposte sans risque : si elle domine tout, on allonge sa recharge, on ne lui retire pas le blocage des boss.
- Casser une sauvegarde, ou laisser des restes de la roulade dans le code, les textes ou les touches.

## Réussi si

- Les tests couvrent la garde contre chaque type d'attaque, la garde ratée, deux coups en même temps, l'attaquant mort, la sortie à pied des quatre attaques annoncées, et une ancienne sauvegarde.
- Simon joue l'étage 1 sans SP, boss compris, et a envie de recommencer un combat pour mieux riposter.
