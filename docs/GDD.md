# JeuTest : document de conception (GDD)

**Ce document est la référence pour les règles du jeu.** Il ne contient que ce qui est validé ou déjà en jeu. Une idée pas encore tranchée va dans [À décider](#9-à-décider), pas dans les règles.

Les valeurs marquées *(à régler)* sont des points de départ. En cas d'écart de chiffre, c'est le fichier du jeu qui a raison ; corrige alors ce document.

Le jeu terminé tel qu'il est visé est décrit dans [VISION.md](VISION.md). L'avancement et la carte du code sont dans [ETAT.md](ETAT.md).

## 1. Le jeu actuel

La version actuelle est un test technique des mécaniques de base.

> **Décidé le 23/12/2026, pas encore en jeu** : les SP du Guerrier changent et arrivent autrement. Voir [VISION.md](VISION.md#3-les-guildes-et-les-voies). Les règles ci-dessous restent celles du jeu actuel ; chaque section est mise à jour quand le changement est construit.

- Action-RPG 3D solo, vu du dessus, sur PC.
- Un village principal hors du donjon. Chaque étage du donjon est un petit monde avec sa ville, ses PNJ, ses quêtes et son boss.
- Priorités, dans l'ordre : sensations de jeu, fluidité, clarté visuelle.
- Une publication sur Steam reste possible. Tous les assets sont donc créés par des humains, sous une licence qui permet un jeu commercial : voir [AGENTS.md](../AGENTS.md#assets).

## 2. Boucle de jeu

1. Prendre une quête au village ou dans la ville de l'étage.
2. Combattre dans l'étage, gagner de l'or et du minerai.
3. Rendre la quête, améliorer son équipement chez le forgeron, se soigner à la fontaine.
4. Vaincre le boss de l'étage, ce qui débloque l'étage suivant.

## 3. Combat

### 3.1 Contrôles

- Tout se joue à la souris : un clic au sol déplace, un clic sur un ennemi le [sélectionne](#sélection), un deuxième l'attaque. Le personnage s'approche seul, puis frappe tant que la cible est vivante.
- Le clavier sert aux compétences, à la potion et aux interactions. La liste des touches est dans le [README](../README.md#commandes).

#### Sélection

- L'ennemi sélectionné a un anneau blanc à ses pieds et sa barre de vie en haut de l'écran.
- **Le premier clic sélectionne sans attaquer.** Le joueur continue de marcher s'il marchait, mais arrête d'attaquer l'ennemi d'avant.
- **Un deuxième clic ou la touche A** attaque l'ennemi sélectionné, où qu'il soit. La touche A évite de viser.
- Un clic au sol déplace le joueur sans perdre la sélection.
- **À l'arrêt**, une fois l'attaque lancée, il la reprend tout seul si l'ennemi sélectionné est à moins de 2,5 m *(à régler)*, au besoin en faisant un pas. Il ne le poursuit pas, et ne fait pas ce pas vers un ennemi qui prépare une attaque annoncée.
- La sélection s'arrête à la mort de l'ennemi, au changement de scène, quand on choisit un autre ennemi, ou avec la croix à côté de sa barre.
- La Riposte frappe celui qui attaque sans changer la sélection. S'il n'y en a pas, elle le sélectionne.
- L'Exécution, le Coup de bouclier, le Lancer de bouclier et le Pas de l'ombre sélectionnent l'ennemi qu'ils touchent.

### 3.2 Attaque de base

Un enchaînement automatique de trois coups d'épée, qui recommence ensuite *(à régler)* :

| | Coup 1 | Coup 2 | Coup 3 |
|---|---|---|---|
| Dégâts | × 0,9 | × 0,9 | × 1,2 |
| Délai avant le coup suivant, pour une arme à 1 coup/s | 0,8 s | 0,8 s | 1,4 s |
| Recul | × 1 | × 1 | × 1,6 |

- Les dégâts tombent au moment où l'épée touche l'ennemi.
- Un coup touche un seul ennemi : celui visé au départ, s'il est encore à portée.
- L'enchaînement passe d'un ennemi à l'autre. Il revient au premier coup après 0,6 s sans frapper, un changement d'arme, une mort ou un changement de scène.
- Une arme plus rapide accélère les délais, les gestes et l'impact.

### 3.3 Riposte

La défense du joueur, sur Espace, avec ou sans spécialisation. Il s'arrête et lève sa garde.

| | Valeur *(à régler)* |
|---|---|
| Durée de la garde | 1 s au plus |
| Recharge | 6 s, comptée depuis le début de la garde |
| Dégâts rendus | Les dégâts bloqués, plus × 1,5 les dégâts de l'arme |
| Protection après un blocage | 0,3 s, le temps du contre-coup |

- **Elle bloque tout**, d'où que ça vienne : coups rapides, zones au sol, projectiles et attaques des boss.
- **Un seul coup** : la garde finit dès qu'elle a bloqué. Si rien ne vient, la recharge est perdue.
- Près de l'attaquant, le joueur le frappe avec un fort recul. À plus de 4 m, la riposte part vers lui comme un projectile. Si l'attaquant est mort, le coup est bloqué sans être rendu.
- Pendant la garde, le joueur ne bouge pas. Un clic au sol ou un ordre d'attaque est retenu et exécuté à la fin. Sans ordre, il continue d'attaquer l'ennemi qu'il vient de riposter, sauf s'il en a sélectionné un autre.
- Lever la garde annule le coup d'épée en cours. Un coup annulé avant l'impact ne fait pas de dégâts et ne fait pas avancer l'enchaînement.
- Elle ne part pas pendant une Charge, mais une touche pressée 0,15 s trop tôt est retenue. Pour les autres compétences, c'est 0,3 s.
- L'Esprit et les spécialisations n'augmentent que la part de l'arme, pas celle du coup bloqué.
- Il n'y a pas d'esquive : on sort en marchant des attaques annoncées. Collé à l'ennemi, il doit rester au moins 0,3 s pour réagir.

### 3.4 À terre

Avec la SP Guerrier, une Riposte réussie fait tomber l'ennemi, boss compris. Rien d'autre ne fait tomber.

- Il reste au sol 2,5 s, ou 1,5 s pour un boss *(à régler)*. Il ne fait rien, et son attaque en cours est annulée.
- Le frapper ne le relève pas. Il compte comme à terre jusqu'à ce qu'il soit debout, 0,4 s plus tard, puis attend encore 0,5 s avant d'attaquer.
- Un coup renvoyé de loin fait aussi tomber celui qu'il touche.
- Un ennemi qui rentre à son point de départ ne tombe pas.

### 3.5 Lisibilité

- Les attaques fortes des ennemis sont annoncées au sol avant de tomber : le joueur doit pouvoir les éviter.
- Les dégâts reçus s'affichent en rouge. Le geste de blessure ne coupe ni une attaque, ni une course, ni une garde.
- Une lueur entoure le joueur pendant la garde et baisse jusqu'à sa fin. Un coup bloqué affiche « Bloqué ! » à la place des dégâts.
- Un anneau au sol montre l'ennemi qui reçoit plus de dégâts : violet pour la Marque de l'Assassin, doré pour le Coup de bouclier.
- La lame s'illumine pendant l'élan de la Sentence. Une onde dorée montre un ennemi exécuté à terre.
- Sans spécialisation active, la couleur de la lame indique l'arme équipée.
- **Compétence à réactiver** (Acharnement, Otage, Harpon) : tant que la même touche attend une deuxième pression, la case de la compétence reste allumée et dit ce que la touche fera. Une ligne fait le tour du cadre et se vide avec le temps qui reste, dorée, puis rouge quand il va manquer.

## 4. Personnage

- **Points de vie** : 100, plus 25 par niveau d'armure et 5 par point de Vitalité *(à régler)*.
- **Potions** : 3 au maximum, 40 PV chacune, recharge de 2 s *(à régler)*. Elles se remplissent à la fontaine.
- **Fontaine** : rend tous les PV et toutes les potions, et sauvegarde la partie.
- **Mort** : retour au village après 1,5 s, PV et potions pleins, spécialisation désactivée. Le joueur ne perd ni or, ni minerai, ni équipement, ni expérience.

### 4.1 Niveaux

- L'expérience vient des ennemis vaincus et des quêtes rendues. Le joueur commence au niveau 1.
- Passer du niveau N au suivant demande 100 × N points d'expérience. Le surplus compte pour la suite *(à régler)*.
- Le niveau maximum est 20 *(à régler)*.
- Monter de niveau rend tous les PV, mais pas les potions, avec un éclat doré, un son et un message.

### 4.2 Statistiques

Chaque niveau gagné donne 3 points à répartir dans la fiche personnage (touche **C**), sans limite par statistique :

| Statistique | Effet d'un point |
|---|---|
| Force | +2 % de dégâts des coups d'épée |
| Vitalité | +5 PV |
| Esprit | +2 % de dégâts des compétences |
| Agilité | +1 % de vitesse d'attaque et de recharge des compétences |

Ces valeurs sont *(à régler)*.

- Les bonus se multiplient avec ceux de l'arme et de la spécialisation.
- Les points se reprennent gratuitement, partout et sans limite.
- Changer la Vitalité garde la proportion de PV : cela ne soigne pas.
- La fiche met le jeu en pause.
- Une partie d'avant les niveaux reçoit l'expérience de ses quêtes déjà rendues.

## 5. Compétences et spécialisations (SP)

- **Classe de base** : le Guerrier. Il a quatre compétences dès le début : la [Riposte](#33-riposte) sur Espace, la **Charge** sur 1, le **Tourbillon** sur 2 et le **Coup de bouclier** sur 3. Elles sont à part de celles des SP, et il n'y a rien à y choisir.

- Une spécialisation se débloque en récompense de quête. On l'active et la désactive librement ; une seule est active à la fois.
- Active, elle change la couleur du personnage, augmente ses dégâts et sa vitesse, et remplace toutes les compétences numérotées : trois pour le Guerrier, deux pour le Mage et l'Assassin. La Riposte reste sur Espace ; celle du Guerrier est renforcée. Les deux partagent la même recharge.
- Les dégâts des compétences partent de ceux de l'arme.

| Spécialisation | Dégâts | Vitesse | Compétence 1 | Compétence 2 | Compétence 3 |
|---|---|---|---|---|---|
| Aucune | × 1 | × 1 | **Charge** : ruée de 5 m, × 1,5, recharge 4 s | **Tourbillon** : tourne 2 s, 5 coups à × 0,6 à moins de 2,5 m, recharge 6 s | **Coup de bouclier** : bond sur l'ennemi visé, × 1, puis + 20 % de dégâts reçus pendant 5 s, portée 6 m, recharge 8 s |
| Guerrier | × 1,5 | × 1,2 | **Exécution** : [deux versions au choix](#51-les-choix-de-la-sp-guerrier) | **Palet ou Otage** : [au choix](#51-les-choix-de-la-sp-guerrier) | **Lancer de bouclier** : [deux versions au choix](#51-les-choix-de-la-sp-guerrier) |
| Mage | × 1,7 | × 1,15 | **Boule d'Arcane** : projectile, × 1,8, recharge 2,5 s | **Transfert** : téléportation de 6 m, × 1 autour de l'arrivée, recharge 4,5 s | |
| Assassin | × 1,4 | × 1,35 | **Pas de l'ombre** : apparaît derrière l'ennemi visé et le frappe, × 1,6, portée 8 m, recharge 4 s | **Marque** : l'ennemi visé reçoit + 30 % de dégâts pendant 5 s, portée 8 m, recharge 8 s | |

Toutes ces valeurs sont *(à régler)*.

- **Ennemi visé** : celui qui est [sélectionné](#sélection). S'il est hors de portée, ou s'il n'y en a pas, celui sous le curseur, sinon le plus proche du curseur à moins de 1,5 m. Sans ennemi visé à portée, la compétence ne part pas et ne se recharge pas.
- **Tourbillon** : le joueur tourne avec son épée et frappe tout autour de lui toutes les 0,4 s. On le dirige au clic, à vitesse normale, et les ennemis ne lui barrent pas la route. Le recul est léger, puis fort au dernier coup.
- **Pendant le Tourbillon** : ni coup d'épée normal, ni autre compétence, et aucune protection. Seule la Riposte part, et elle l'arrête. À la fin, le joueur reprend l'attaque de l'ennemi visé. La recharge compte depuis le début.
- **Sentence** : si un ennemi est sélectionné, elle ne vise que lui, même s'il est trop loin. L'épée se lève 0,6 s, puis le joueur fait un pas et l'abat. Il ne bouge pas pendant l'élan ; un clic est retenu pour la fin. Seule la Riposte peut l'interrompre, et la recharge est alors perdue. Le × 4 se décide à l'impact. Une cible partie à plus de 3,5 m n'est pas touchée.
- **Coup de bouclier** : le joueur passe entre les autres ennemis sans les blesser. Il ne part pas si un mur le sépare de sa cible.
- **Pas de l'ombre** : le joueur arrive du côté opposé, ou sur un côté libre si un mur gêne, puis continue d'attaquer. Un ennemi inatteignable à pied ne peut pas être visé.
- **Marque** : elle augmente tous les dégâts reçus, même après un changement de spécialisation. La relancer remet la durée à 5 s, sans cumul. Le bonus du Coup de bouclier la remplace, et inversement.
- L'Assassin tient une dague à la place de l'épée. Le Mage et l'Assassin n'ont pas de bouclier : seule la lueur montre leur garde.
- La spécialisation active est conservée au chargement de la partie.

### 5.1 Les choix de la SP Guerrier

Chaque compétence de la SP se joue dans l'une de ses **deux versions**, au choix. La Riposte renforcée n'en a qu'une : c'est la mécanique principale de la SP. La classe de base n'a rien à choisir.

| Touche | Compétence | Premier choix, par défaut | Deuxième choix |
|---|---|---|---|
| Espace | Riposte renforcée | Pas de choix | |
| 1 | Exécution | **Sentence** : coup lent sur l'ennemi visé, × 2, ou × 4 s'il est [à terre](#34-à-terre), portée 3 m. Tuer un ennemi à terre la recharge aussitôt, sinon 10 s | **Acharnement** *(à l'essai)* : monter sur un ennemi à terre, portée 4 m, et le frapper à × 0,4 toutes les 0,3 s. Rappuyer pour sauter avec un coup final à × 0,6 par coup déjà donné. Recharge 10 s |
| 2 | Palet ou Otage | **Palet** *(à l'essai)* : l'ennemi à terre glisse vers la souris, environ 7 m, et percute les autres à × 1,5. Portée 6 m, recharge 8 s | **Otage** *(à l'essai)* : relever un ennemi à terre et le tenir devant soi, sur place, 4 s au plus. Il prend les coups venus de devant. Rappuyer le repousse, × 1 et × 0,5 de plus par coup pris, jusqu'à × 5, et le refait tomber 1,5 s. Portée 6 m, recharge 10 s |
| 3 | Lancer de bouclier | **Harpon** *(à l'essai)* : le bouclier s'accroche à un ennemi à terre, × 1, et le cloue au sol 3 s. Rappuyer le tire jusqu'au joueur : × 1 à l'arrivée et à chaque ennemi percuté. Portée 10 m, recharge 10 s | **Enclume** *(à l'essai)* : le bouclier part en l'air et retombe 3 s plus tard, × 5 si l'ennemi est à terre, × 1 sinon. Portée 8 m, recharge 12 s |

Ces valeurs sont *(à régler)*. Leurs raisons sont dans la [direction de la SP 1](superpowers/specs/2026-12-28-sp1-cible-a-terre-design.md).

- Le choix se fait dans le **menu de la SP** (touche **P**), à part de la fiche personnage. Il montre la SP équipée, même inactive.
- Pour l'instant, les choix sont offerts et se changent à tout moment. Leur déblocage reste [à décider](VISION.md#8-à-décider).
- Les deux versions d'une compétence partagent leur recharge : en changer ne la rend pas plus tôt.
- Le choix est sauvegardé ; une nouvelle partie l'oublie.
- **Acharnement, Palet, Otage, Harpon et Enclume** cherchent l'ennemi à terre : celui qui est sélectionné, sinon le plus proche. Celui qui tombe est celui qui a attaqué, pas forcément celui qui est sélectionné.
- **Acharnement** : il ne part que sur un ennemi à terre. Un cercle rétrécit jusqu'au moment où l'ennemi se relève, et rougit à la fin. S'il se relève avant le saut, il rejette le joueur et le blesse d'un coup normal, et le coup final est perdu. On ne peut sauter qu'après le premier coup. Rien ne protège le joueur des autres ennemis, mais la Riposte peut l'interrompre.
- **Palet** : l'ennemi reste à terre pendant qu'il glisse. À l'arrêt, il prend × 1, plus × 0,5 par ennemi percuté ou contre un mur. Un ennemi percuté est repoussé sans tomber ; s'il était déjà à terre, il glisse à son tour. Sur un ennemi debout ou sur un boss, trop lourd, il fait l'effet du Coup de bouclier. Les deux partagent la même recharge.
- **Otage** : le joueur ne bouge plus et tourne l'ennemi avec la souris. L'ennemi protège une zone de 150° devant lui, montrée au sol, contre tous les coups, projectiles et attaques de boss compris. Les coups venus de derrière touchent le joueur.
- **Force de la poussée** : l'ennemi tenu n'est pas blessé par les coups qu'il prend, ils renforcent la poussée. Elle ne blesse que lui. Sa force s'affiche au-dessus du joueur et dans la case de la compétence, qui montre « MAX » à × 5.
- **Pendant la prise** : ni marche, ni épée, ni autre compétence. Un clic attend la fin. Seule la Riposte part, et elle fait lâcher l'ennemi.
- **Fin de la prise** : le cœur de la zone rétrécit avec le temps restant, puis devient rouge et l'ennemi tremble pendant la dernière seconde. Au bout des 4 s, il se libère debout, et la force gagnée est perdue. Changer de SP ou de version le libère aussi.
- **Otage, ennemi debout ou boss** : comme Palet, il fait l'effet du Coup de bouclier, avec la même recharge partagée.
- **Harpon** : le joueur reste libre pendant que l'ennemi est cloué au sol, et une corde les relie. En marchant, il choisit d'où il tire et qui se trouve sur le chemin. S'il attend trop, l'ennemi se relève et le bouclier revient seul.
- **Ennemi tiré** : il s'arrête à 1,5 m du joueur et reste à terre 1,5 s, assez pour enchaîner Sentence ou Acharnement. Il prend × 0,5 de plus par ennemi percuté, ou s'il s'écrase contre un mur, qui l'arrête. Un ennemi percuté s'écarte sur le côté sans tomber ; s'il était déjà à terre, il glisse à son tour.
- **Harpon, ennemi debout ou boss** : le bouclier touche, × 1, et revient en main. Il lâche aussi si l'ennemi est pris en Otage ou tué, ou si le joueur change de SP ou de version.
- **Enclume** : un cercle au sol suit l'ennemi et se remplit jusqu'à l'impact ; il est vert si l'ennemi est à terre. Si un autre ennemi tombe pendant ce temps, le bouclier le suit. Il ne touche qu'un ennemi.
- **Sans le bouclier en main**, les autres compétences restent utilisables.
- **En réserve**, codées mais plus proposées : l'Exécution simple, le Lancer de bouclier à rebonds, [Rappel](superpowers/specs/2026-12-28-variantes-bouclier-design.md), [Onde de choc](superpowers/specs/2026-12-28-variantes-guerrier-design.md) et [Percée](superpowers/specs/2026-12-28-variantes-bouclier-design.md), prévue pour la SP 2.

## 6. Équipement et économie

- **Or** : gagné sur les ennemis et par les quêtes. Il sert à acheter les armes.
- **Minerai** : ramassé sur les ennemis vaincus. Il sert à améliorer l'arme et l'armure.
- **Forgeron** : il vend l'arme suivante, dans l'ordre du tableau, si l'étage demandé est débloqué.
- **Amélioration d'arme** : +5 dégâts par niveau. Le niveau est conservé en changeant d'arme.
- **Amélioration d'armure** : +25 PV par niveau.
- Passer du niveau N au suivant coûte N + 1 minerais, pour l'arme comme pour l'armure. Il n'y a pas de niveau maximum.

| Arme (nom en jeu) | Dégâts | Coups/s | Prix | Étage demandé |
|---|---|---|---|---|
| Epee | 15 | 1 | départ | 1 |
| Epée débutante | 22,5 | 1,05 | 150 or | 1 |
| Epée décente | 32 | 1,1 | 400 or | 1 |
| Epee tranchante | 45 | 1,15 | 750 or | 2 |
| Epée de chevalier | 58 | 1,2 | 1 200 or | 2 |

Prix, dégâts et coûts sont *(à régler)*.

## 7. Monde

### 7.1 Règles communes

- Le **village** relie tout : maître des quêtes, forgeron, fontaine et portail avec choix de l'étage.
- Si le joueur est à portée de deux PNJ, seul le plus proche répond.
- Chaque **étage** a son refuge (portail, fontaine, maître des quêtes, forgeron), des zones de combat, puis l'arène du boss.
- Vaincre le boss débloque l'étage suivant pour de bon.
- Un ennemi trop éloigné de sa zone abandonne la poursuite, rentre et se soigne.

### 7.2 Étage 1, la Clairière

Avant-poste, clairière, camp, puis arène. Niveau conseillé : 1.

| Ennemi | PV | Dégâts | Comportement |
|---|---|---|---|
| Shroom | 45 | 15 | Corps à corps |
| Orc | 105 | 30 | Lent, frappe au sol annoncée |
| **Boss** : Gardien de l'Étage 1 | 1080 | 38 | Frappe en cercle et frappe en ligne, annoncées |

### 7.3 Étage 2, les Ruines

Ville des Ruines, Cour des Sentinelles, Nef des Mages, puis Sanctuaire. Niveau conseillé : 4.

| Ennemi | PV | Dégâts | Comportement |
|---|---|---|---|
| Squelette guerrier | 130 | 20 | Rapide, corps à corps à l'épée |
| Squelette mage | 100 | 24 | Garde ses distances et tire des projectiles |
| **Boss** : Seigneur Squelette | 2160 | 38 au corps à corps, 24 à distance | Alterne frappe annoncée et salve de 5 projectiles ; attaque plus vite sous 50 % de PV |

## 8. Quêtes

- Une quête demande de vaincre un nombre d'ennemis d'un type. On la prend et on la rend auprès d'un maître des quêtes.
- Une seule chaîne par étage, dans l'ordre : ennemi de base, ennemi plus fort, boss.

| Étage | Objectif | Récompense |
|---|---|---|
| 1 | 5 shrooms | 50 or |
| 1 | 3 orcs | 80 or, spécialisation Guerrier |
| 1 | Le boss | 140 or, spécialisation Mage |
| 2 | 5 squelettes guerriers | 110 or |
| 2 | 4 squelettes mages | 160 or, spécialisation Assassin |
| 2 | Le boss | 300 or |

## 9. À décider

Une réponse se reporte dans la section concernée, puis la question disparaît d'ici. Les questions sur le jeu terminé (histoire, voies, SP, nombre d'étages, coût de la mort, nom) sont dans [VISION.md](VISION.md#8-à-décider).

1. **Étage 3** : le biome, le boss, la ville et le nouveau type d'ennemi (bouclier, invocateur ou pièges au sol).
2. **Améliorations d'arme et d'armure** : faut-il une limite ?
3. **Quête des shrooms** : la description en annonce 7, le jeu en demande 5. Quel est le bon nombre ?
4. **Potions et Vitalité** : réinitialiser ses points, boire une potion, puis les replacer soigne plus que la potion. Faut-il soigner en pourcentage des PV, interdire la réinitialisation en combat, ou l'accepter ?
