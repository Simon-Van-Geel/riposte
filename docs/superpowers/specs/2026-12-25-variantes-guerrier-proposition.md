# Proposition : variantes et amélioration de la SP 1 du Guerrier (lot 7.2)

Statut : **à valider par Simon**. Écrit en son absence. Rien ici n'est une règle, et aucun code n'a été écrit. Les chiffres sont des points de départ, sans mesure.

## Ce qui est déjà décidé

- Deux variantes au choix par compétence, débloquées en améliorant la SP. Elles changent la façon de jouer, pas seulement un chiffre ([VISION](../../VISION.md#42-compétences-dune-sp)).
- Chaque SP s'améliore séparément. Les premiers niveaux coûtent peu, les derniers très cher.
- Seule la Riposte fait tomber un ennemi ([conception de la SP 1](2026-12-23-guerrier-sp1-design.md)). Toutes les variantes ci-dessous le respectent.

## Variantes proposées

La version A aide plutôt contre un groupe, la version B plutôt contre une cible seule ou un boss. Le joueur peut mélanger.

| Compétence | Variante A | Variante B |
|---|---|---|
| **Riposte renforcée** | **Onde de choc** : les ennemis à moins de 3 m de celui qui a frappé tombent aussi, 1 s. Recharge 8 s au lieu de 6 | **Garde obstinée** : bloque jusqu'à trois coups pendant la garde, puis rend tout au dernier attaquant, qui tombe. Mais le contre-coup n'arrive qu'à la fin de la garde |
| **Exécution** | **Sentence** : tuer un ennemi à terre la recharge aussitôt. Sinon, recharge 10 s au lieu de 8 | **Coup chargé** : garder la touche enfoncée jusqu'à 1,2 s, de × 4 à × 6 sur un ennemi à terre. Trop attendre, c'est le laisser se relever |
| **Coup de bouclier** | **Percée** : le bond traverse tous les ennemis en ligne, les blesse et les fragilise, et s'arrête derrière le dernier | **Va-et-vient** : une deuxième pression dans les 3 s ramène au point de départ, pour frapper puis sortir d'une zone de danger |
| **Lancer de bouclier** | **Bouclier planté** : il s'arrête sur l'ennemi visé et tourne 3 s sur place, en blessant ceux qui l'entourent, au lieu de rebondir | **Rappel** : il reste au bout de son vol. Une deuxième pression le fait revenir en ligne droite, à travers tous les ennemis |

Combinaisons à surveiller :

- **Onde de choc + Sentence** : faire tomber un groupe, puis le finir ennemi par ennemi. C'est sans doute le plus amusant, et le premier risque de déséquilibre.
- **Garde obstinée + Coup chargé** : un boss ne reste que 1,5 s à terre. L'élan de 0,6 s et la charge de 1,2 s n'y tiennent pas ensemble : il faut choisir jusqu'où charger.

## Ce que chaque variante demande

| Travail | Variantes |
|---|---|
| Petit : réutilise ce qui existe | Onde de choc, Sentence, Percée |
| Moyen : un nouvel état à gérer | Garde obstinée, Va-et-vient, Bouclier planté, Rappel |
| Plus gros : une touche maintenue, que le jeu ne gère pas encore | Coup chargé |

Conseil : commencer par **Onde de choc et Sentence**. Elles se construisent vite et montrent tout de suite si les variantes changent la façon de jouer.

## Amélioration de la SP

Proposition : **cinq niveaux**.

| Niveau | Apport | Coût |
|---|---|---|
| 1 | Variantes de la Riposte | faible |
| 2 | Variantes du Lancer de bouclier | faible |
| 3 | Variantes du Coup de bouclier | moyen |
| 4 | Variantes de l'Exécution | élevé |
| 5 | Un bonus de maîtrise, à inventer | très élevé |

Les niveaux n'ajoutent pas de dégâts : l'arme, la SP et les statistiques se multiplient déjà entre elles, et l'équilibrage global reste à faire.

## Questions pour Simon

1. Quelles variantes gardes-tu ? Une réponse par compétence suffit : « A et B », ou « à changer ».
2. Peut-on changer de variante librement ? *Conseil : oui, gratuitement, hors combat, comme pour changer de SP.*
3. Avec quoi paie-t-on ? *Conseil : une ressource nouvelle, donnée par les boss et les quêtes. Le minerai sert déjà à l'arme et à l'armure, et devrait alors être partagé en trois.*
4. Cinq niveaux, est-ce la bonne taille ?
5. Où améliore-t-on la SP : chez le forgeron, ou auprès d'un nouveau personnage ?
6. La version de départ reste-t-elle un troisième choix une fois les variantes débloquées ? *Conseil : oui.*
