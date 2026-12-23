# Conception : Tourbillon qui dure (lot 7.1)

Statut : validé par Simon le 23 décembre 2026, après avoir joué la première version du lot. Il remplace le Tourbillon instantané de la [conception du Guerrier de base](2026-12-23-guerrier-base-design.md).

## But

Foncer dans un groupe et sentir les coups s'enchaîner, un peu comme Garen dans League of Legends : le personnage tourne avec son épée et blesse tout ce qui l'entoure à intervalle régulier.

## Ce que le joueur verra

- **Touche 2** : il tourne pendant 2 s, à vitesse normale. On le dirige au clic comme d'habitude. Il passe entre les ennemis †.
- **5 coups**, un toutes les 0,4 s, sur tous les ennemis à moins de 2,5 m : × 0,6 chacun, soit × 3 en tout. Avec l'épée de départ : 9 par coup, 45 en tout.
- **Recul** léger à chaque coup, pour garder les ennemis dans le tourbillon, puis fort au dernier.
- **Pendant qu'il tourne** : ni coup d'épée normal, ni Charge, et aucune protection. Espace arrête le tourbillon et lève la garde.
- **À la fin** : il reprend l'attaque de l'ennemi visé.
- **Recharge** : 6 s, comptée depuis le début.
- **SP Guerrier** : même compétence, renforcée par le bonus de la SP.

Pendant 2 s, l'épée seule aurait fait × 2 sur un ennemi : le Tourbillon est fait pour les groupes. Toutes les valeurs se règlent dans la ressource de la compétence.

† Ajouté en construisant : sans cela, le premier ennemi d'un groupe l'arrêtait net.

## Mesures

Combats simulés avec l'épée de départ, joueur sans défense, durée et PV perdus :

| Combat | Épée seule | Ancien Tourbillon | Nouveau |
|---|---|---|---|
| 3 shrooms | 8,2 s, 195 PV | 4,5 s, 105 PV | 1,9 s, 90 PV |
| 3 orcs | 20,2 s, 570 PV | 10,2 s, 360 PV | 10,1 s, 390 PV |
| Gardien | 23,2 s, 304 PV | 15,6 s, 228 PV | 20,1 s, 266 PV |

## Approches

| Approche | Pour ou contre |
|---|---|
| **Tourner en se déplaçant** (choisie) | On traverse un groupe, on suit sa cible |
| Tourner sur place | Plus simple, mais on perd l'essentiel |
| Durée allongée par le nombre d'ennemis | Réservé à la SP 3 par la [vision](../../VISION.md#43-les-sp-du-guerrier) |

## À éviter

- Un personnage qui reste bloqué contre un ennemi, ou qui glisse sans tourner.
- Un écran qui saccade : la pause d'impact et la secousse restent très légères, sauf au dernier coup.
- Une compétence qui rend la Riposte impossible au moment où on en a besoin.

## Assets

Animation `Melee_2H_Attack_Spinning` de KayKit Character Animations 1.1, pack déjà crédité, CC0.
