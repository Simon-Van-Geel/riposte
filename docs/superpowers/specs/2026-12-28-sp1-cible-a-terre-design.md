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

**Le Coup de bouclier est une compétence de la classe de base**, sur la touche 3 †, et n'est plus proposé en SP. La touche 2 propose Palet ou Otage. La touche 3 propose Harpon ou Enclume.

## Idées écartées

- Garde obstinée, Coup chargé, Secousse, Brise-armure et Bouclier planté : de l'optimisation.
- Rancune, une variante de la Riposte où le joueur choisit qui tombe : la Riposte n'aurait plus de variantes. L'idée reste disponible.
- Rappel, le bouclier qui attend et revient à travers les ennemis : remplacé par Harpon, gardé en réserve.
- Percée et Va-et-vient : des déplacements, gardés pour la SP 2. Percée est déjà codée.

## À décider

1. **Onde de choc** : cette variante de la Riposte est en jeu et Simon l'a trouvée amusante. Que devient-elle si la Riposte n'en a plus ?
2. **Boss** : trop lourds pour Palet, Otage et Harpon †. Quel effet à la place ?
3. **Lancer de bouclier à rebonds** : il n'est plus proposé, faute de place parmi les deux choix. Le garder pour la SP 3, celle des dégâts de zone ?

## Premier essai

Acharnement, Palet et Enclume, d'abord en version jetable, puis reprises au propre dans le jeu, pour juger si elles se jouent vraiment autrement. Otage a suivi, sans nouvelle animation : le joueur garde sa pose de garde.

Première partie : les variantes ne partaient presque jamais. Elles visaient l'ennemi sélectionné, alors que celui qui tombe est celui qui a attaqué. À garder pour la version définitive :

- Acharnement et Palet visent l'ennemi à terre : celui qui est sélectionné, sinon le plus proche †. Enclume suit l'ennemi qui tombe pendant qu'elle est en l'air †.
- La deuxième pression d'Acharnement ne compte qu'après le premier coup : marteler la touche ne fait pas descendre †.
- Les contrôles se font avec un groupe, pas avec un seul ennemi.

## Otage

Les règles complètes sont dans le [GDD](../../GDD.md#51-les-choix-de-la-sp-guerrier).

**Première version, à retravailler selon Simon après essai.** La souris orientait l'ennemi et les clics déplaçaient le joueur. Or on clique là où pointe la souris : l'otage était toujours tourné vers l'endroit où on marchait. Mesuré sur 10 prises au milieu de trois squelettes : en avançant, le joueur était arrêté 74 % du temps contre les ennemis ; en reculant, l'otage prenait 4 coups et le joueur 22.

**Version plantée, choisie par Simon.** Le joueur ne bouge plus, la souris ne sert qu'à tourner l'otage, et chaque coup pris renforce la poussée. Il choisit entre repousser tôt, sans risque, et tenir pour frapper plus fort, le dos exposé. Une autre piste, l'otage tourné tout seul vers les ennemis pendant que le joueur recule, laissait moins à décider.

Réglages de départ †, à juger en jouant :

- **× 0,5 par coup pris, × 5 au plus** : en tenant jusqu'au bout, un seul squelette donne × 3, et deux ou plus donnent × 5.
- **L'otage n'est blessé qu'à la poussée** : il sort d'une Riposte déjà affaibli et mourrait souvent dans les mains du joueur.
- **La poussée ne blesse que lui** : toucher un groupe, c'est la SP 3.
- **Il retombe à terre** : Sentence ou Acharnement peuvent suivre.
- **Trop attendre fait tout perdre** : il se libère debout, sans blesser le joueur.
- **La Riposte reste possible**, mais fait lâcher l'ennemi.

Simon garde cette version après l'avoir jouée, et demande que la réactivation des compétences se voie mieux. Règle retenue pour toutes, dans le [GDD](../../GDD.md#35-lisibilité) : comme dans League of Legends, la case reste allumée et une ligne fait le tour du cadre pour le décompte. Un rappel affiché sous le joueur a été essayé, puis écarté par Simon.

## Harpon

Il prend la place de Rappel sur la touche 3. Les règles complètes sont dans le [GDD](../../GDD.md#51-les-choix-de-la-sp-guerrier).

**Ce que le joueur fait de différent** : Otage le fige sur place et Palet éloigne l'ennemi. Harpon le laisse libre pendant 3 s : il se place, puis tire. Le chemin entre lui et l'ennemi décide qui est percuté.

Réglages de départ †, à juger en jouant :

- **Portée de 10 m** : un mage squelette tire à 9,5 m. Son tir renvoyé le fait tomber loin du joueur, et Harpon est la seule compétence qui va le chercher.
- **Cloué au sol 3 s** : 2,5 s de chute ne laissaient pas le temps de se placer.
- **À terre 1,5 s à l'arrivée** : Sentence ou Acharnement peuvent suivre.
- **Dégâts modestes** : × 1 à l'accroche, à l'arrivée et par ennemi percuté. Palet fait plus mal, Enclume bien plus.
- **La deuxième pression ne compte qu'une fois l'ennemi accroché** : marteler la touche ne le tire pas trop tôt.
- **Les percutés s'écartent sur les côtés** : poussés dans le sens de la traction, ils finissaient sur le joueur et le faisaient reculer de plus d'un mètre.
- **Ennemi debout ou boss** : le bouclier touche et revient. L'effet sur un boss reste à décider.
