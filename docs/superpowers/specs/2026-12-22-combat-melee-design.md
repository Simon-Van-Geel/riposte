# Conception : enchaînement de mêlée

Statut : à valider. Option B choisie par Simon le 22 décembre 2026.

## But

Rendre les coups satisfaisants et lisibles. Aujourd'hui, le chevalier frappe à mains nues avec l'animation provisoire `Throw`, toujours le même geste, et l'ennemi est touché avant que le geste arrive.

## Ce que le joueur verra

1. Le chevalier tient une épée, dont la couleur dépend de l'arme équipée.
2. Un clic sur un ennemi lance trois coups différents à la suite, puis l'enchaînement recommence. Les contrôles ne changent pas.
3. Le troisième coup est plus fort : plus de dégâts, de recul et de secousse, suivi d'une courte pause.
4. L'ennemi réagit au moment où l'épée l'atteint.
5. L'esquive a une vraie animation.
6. Les dégâts reçus s'affichent en rouge, les dégâts infligés gardent leurs couleurs.
7. Les squelettes de mêlée et le Seigneur Squelette ont une vraie attaque à l'épée.

## Approches envisagées

| Approche | Avantage | Limite |
| --- | --- | --- |
| A. Coup propre | Le plus rapide à faire | Toujours un seul geste répété |
| **B. Enchaînement automatique (choisie)** | Du rythme, sans changer les contrôles | Trois animations à régler |
| C. Combat manuel | Contrôle total du rythme | Contrôles et équilibrage à refaire |

## Règles de l'enchaînement

Valeurs de départ, réglables dans l'Inspecteur :

| | Coup 1 | Coup 2 | Coup 3 |
| --- | --- | --- | --- |
| Dégâts | × 0,9 | × 0,9 | × 1,2 |
| Délai avant le coup suivant, pour une arme à 1 coup/s | 0,8 s | 0,8 s | 1,4 s |
| Recul | × 1 | × 1 | × 1,6 |
| Pause à l'impact | 0,04 s | 0,04 s | 0,08 s |

- Sur un enchaînement complet, les dégâts par seconde restent ceux d'aujourd'hui, à l'arrondi près : pas de rééquilibrage dans ce lot.
- Une arme plus rapide accélère à la fois les délais, les animations et le moment de l'impact.
- L'enchaînement passe d'un ennemi à l'autre. Il revient au premier coup si le joueur ne frappe pas pendant 0,6 s une fois le délai écoulé, s'il change d'arme, s'il meurt ou s'il change de scène.
- Une esquive annule le coup en cours. Un coup annulé avant l'impact ne fait pas avancer l'enchaînement.
- Chaque coup touche uniquement l'ennemi ciblé, comme aujourd'hui.

## Réalisation

- **Description d'un coup** : une ressource `AttackStep` contient le nom de l'animation, l'instant de l'impact dans l'animation et les valeurs du tableau. Le joueur a une liste de trois `AttackStep`. La vitesse de l'animation est calculée pour que le geste et l'impact coïncident.
- **Suivi de l'enchaînement** : une petite classe sans dépendance à la scène, pour pouvoir la tester seule. `player.gd` l'utilise sans être réorganisé.
- **Épée** : `sword_1handed` du pack KayKit Adventurers, fixée à l'os `handslot.r`, présent sur le chevalier et sur les squelettes. Un champ de couleur est ajouté à `WeaponData`. La couleur est posée sur la surface du modèle, pour que le flash d'impact et la teinte de spécialisation continuent de fonctionner par-dessus.
- **Squelettes** : même épée, nouvelle animation. Leurs délais d'impact, zones d'alerte et dégâts ne changent pas.
- **Dégâts reçus** : `FloatingDamage` accepte déjà une couleur ; le joueur lui passe du rouge.
- **Sauvegardes** : aucun changement de format.

## Assets

- [KayKit Character Animations](https://kaylousberg.itch.io/kaykit-character-animations), version gratuite 1.1, 14 Mo. Page consultée le 22 décembre 2026 : licence CC0, « No generative AI was used », attaques à une main et esquives annoncées. Conçu pour le même squelette `Rig_Medium` que nos personnages.
- KayKit Adventurers 2.0, déjà présent sur le PC et déjà vérifié CC0.
- Seuls les fichiers utilisés entrent dans le dépôt, avec leur source dans `CREDITS.md`.

La liste exacte des animations n'est connue qu'après le téléchargement. S'il manque trois attaques à une main ou une esquive utilisables, le travail s'arrête et on choisit une autre source CC0 ensemble.

## Paliers

Un commit par palier, sur la branche `feat/combat-melee` :

1. Animations et épée importées, crédits à jour.
2. Épée en main, teintée selon l'arme.
3. Enchaînement de trois coups et impact synchronisé.
4. Esquive animée et dégâts reçus en rouge.
5. Attaque des squelettes et du Seigneur Squelette.
6. Réglage en jeu, `CHANGELOG.md` et `AGENTS.md`.

## Vérification

- Un test automatique couvre l'ordre des coups, le retour au premier coup, l'annulation et le total des dégâts. Il s'ajoute à la CI.
- `check_project` finit par `0 échec(s)`.
- Captures image par image : l'épée touche l'ennemi à l'image où la vie baisse, pour chacun des trois coups.
- Une copie de la sauvegarde existante se charge avec le même état qu'avant.
- Simon joue un combat et valide la sensation avant la fusion.

## Hors du lot

Étage 3, nouvelles compétences, équilibrage général, coups de zone, traînée derrière l'épée, bouclier, sons nouveaux, animations de mort et de blessure du joueur, animation de sort du mage (qui utilise aussi `Throw`).
