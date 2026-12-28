# Direction : la SP 1 autour de la cible à terre (lot 7.2)

Statut : direction choisie par Simon le 28 décembre 2026. Les points marqués † sont des propositions, à corriger s'ils déplaisent. Les règles définitives iront dans le [GDD](../../GDD.md) après essai.

## But

Chaque SP du Guerrier prend une seule mécanique : la cible à terre pour la SP 1, le dash et la mobilité pour la SP 2, les dégâts de zone pour la SP 3. La classe de base mélange un peu des trois. La SP 1 doit donc être une spécialisation, pas les trois sorts de base en plus fort.

**Une variante doit apporter une vraie diversité** : un autre geste, un autre moment ou un autre choix de cible. Si elle se décrit avec « plus » ou « aussi », c'est de l'optimisation, et elle ne convient pas.

## La SP 1

**Espace, la Riposte renforcée, est la mécanique principale** : elle seule fait tomber. Les trois autres compétences servent à profiter de la chute. Simon ne pense pas qu'elle ait besoin de variantes. Faire d'Espace le cœur de chaque SP est une piste, à confirmer avec la SP 2.

| Compétence | Rôle | Variante | Ce que le joueur fait de différent | Avis de Simon |
|---|---|---|---|---|
| Exécution | Achever | **Acharnement** | Il monte sur l'ennemi à terre et frappe tant qu'il ose. S'il descend trop tard, il est rejeté et blessé | « J'aime beaucoup » |
| | | **Sentence** (en jeu) | Il enchaîne les ennemis à terre | « Amusant, on garde » |
| Palet ou Otage | Se servir du corps | **Palet** | L'ennemi à terre devient un projectile, qui glisse et percute les autres | « A l'air fun » |
| | | **Otage** | Il relève l'ennemi et le tient devant lui : l'ennemi prend les coups à sa place | « A l'air fun » |
| Lancer de bouclier | Préparer ou ramener | **Harpon** | Le bouclier s'accroche à l'ennemi à terre ; une deuxième pression le ramène au joueur | « Fun aussi » |
| | | **Enclume** | Le bouclier part en l'air et retombe 3 s plus tard : il faut faire tomber l'ennemi juste avant | « Fun aussi » |

**En SP, chaque compétence a exactement deux choix**, sans version de départ en plus. Les compétences sans SP sont à part et n'ont rien à choisir. Le choix se fait dans un menu séparé des statistiques, sur la touche P pour l'instant.

**Le Coup de bouclier est une compétence de la classe de base**, sur la touche 3 †, et n'est plus proposé en SP. La touche 2 propose Palet ou Otage. Rappel tient la place de Harpon †.

## Idées écartées

- Garde obstinée, Coup chargé, Secousse, Brise-armure et Bouclier planté : de l'optimisation.
- Rancune, une variante de la Riposte où le joueur choisit qui tombe : la Riposte n'aurait plus de variantes. L'idée reste disponible.
- Percée et Va-et-vient : des déplacements, gardés pour la SP 2. Percée est déjà codée.

## À décider

1. **Onde de choc** : cette variante de la Riposte est en jeu et Simon l'a trouvée amusante. Que devient-elle si la Riposte n'en a plus ?
2. **Boss** : trop lourds pour Palet, Otage et Harpon †. Quel effet à la place ?
3. **Rappel** : Harpon le remplace-t-il, ou garde-t-il aussi le retour à travers un groupe ?
4. **Lancer de bouclier à rebonds** : il n'est plus proposé, faute de place parmi les deux choix. Le garder pour la SP 3, celle des dégâts de zone ?

## Premier essai

Acharnement, Palet et Enclume, d'abord en version jetable, puis reprises au propre dans le jeu, pour juger si elles se jouent vraiment autrement. Otage a suivi, sans nouvelle animation : le joueur garde les bras de sa pose de garde pendant que ses jambes courent.

Première partie : les variantes ne partaient presque jamais. Elles visaient l'ennemi sélectionné, alors que celui qui tombe est celui qui a attaqué. À garder pour la version définitive :

- Acharnement et Palet visent l'ennemi à terre : celui qui est sélectionné, sinon le plus proche †. Enclume suit l'ennemi qui tombe pendant qu'elle est en l'air †.
- La deuxième pression d'Acharnement ne compte qu'après le premier coup : marteler la touche ne fait pas descendre †.
- Les contrôles se font avec un groupe, pas avec un seul ennemi.

## Otage

Les règles complètes sont dans le [GDD](../../GDD.md#51-les-choix-de-la-sp-guerrier). Choix faits pour la première version †, à juger en jouant :

- **La souris oriente l'ennemi, les clics déplacent le joueur** : c'est le geste propre à cette version. Il faut garder les attaquants devant soi.
- **Les coups pris comptent triple** : laisser les ennemis s'entretuer doit valoir la peine.
- **Le repousser le refait tomber** : la chute gagnée avec la Riposte sert deux fois, et Sentence ou Acharnement peuvent suivre.
- **Trop attendre fait perdre la chute** : il se libère debout, sans blesser le joueur.
- **La Riposte reste possible**, mais fait lâcher l'ennemi.
