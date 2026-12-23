# Sélection de l'ennemi

Approuvée par Simon le 23 décembre 2026, avec l'option A. Après y avoir joué, il a demandé que le premier clic n'attaque pas. Les choix marqués † sont ceux de l'implémentation, à juger en jouant.

## Pourquoi

Cliquer sur un ennemi pour lui donner un simple coup d'épée est désagréable : un clic au sol pour éviter une attaque fait perdre la cible, et il faut re-cliquer sur un ennemi qui bouge.

## Règles

- **Un premier clic sur un ennemi** le sélectionne sans l'attaquer. Sa barre s'affiche en haut de l'écran, avec un anneau blanc à ses pieds.
- **Un deuxième clic** sur cet ennemi lance l'attaque : le joueur le poursuit.
- **Un clic au sol** déplace le joueur sans perdre la sélection.
- **À l'arrêt**, le joueur reprend tout seul l'attaque de l'ennemi sélectionné s'il est à portée. Il ne le poursuit pas.
- **La touche A** fait comme le deuxième clic, sans viser.
- **La sélection s'arrête** à la mort de l'ennemi, au changement de scène, quand on choisit un autre ennemi, ou avec la croix à côté de sa barre. La croix arrête aussi l'attaque.
- **Les compétences ciblées** (Exécution, Coup de bouclier, Pas de l'ombre, Marque) visent l'ennemi sélectionné. S'il est hors de portée, elles visent celui sous le curseur, ou le plus proche du curseur à moins de 1,5 m.
- **La Riposte** frappe celui qui attaque, sans changer la sélection.
- **Un boss** garde sa grande barre, qui reçoit la croix.

### Choix d'implémentation

- **L'attaque automatique attend un ordre †** : elle ne part qu'après un deuxième clic, la touche A ou une compétence qui attaque. Sinon, un premier clic sur un ennemi tout proche ferait quand même frapper.
- **Sélectionner un autre ennemi †** arrête l'attaque en cours, mais pas la marche.
- **Un pas vers l'ennemi †** : le joueur frappe à 1,5 m, mais les ennemis s'arrêtent entre 1,8 et 2 m. Attendre qu'ils soient à portée le laisserait se faire frapper sans répondre. À l'arrêt, il fait donc un pas vers un ennemi sélectionné à moins de 2,5 m, sauf si cet ennemi prépare une attaque annoncée, ou si un mur les sépare : il ne rentre pas de lui-même dans une zone rouge. Les boss et les mages restent plus loin, il faut la touche A.
- **Riposte sans sélection †** : l'ennemi riposté est sélectionné, et le joueur continue de l'attaquer, comme avant.
- **Compétence sur un autre ennemi †** : Exécution, Coup de bouclier et Pas de l'ombre le sélectionnent, puisque le joueur continue de l'attaquer. La Marque ne change pas la sélection.
- **Boss et ennemi sélectionné en même temps †** : les deux barres s'empilent, celle du boss en haut.
- **Nom de zone †** : il s'affiche sous les barres, sinon il les recouvre.

## Approches

- **Un nœud à part pour la sélection, à côté de la cible attaquée** (choisie). L'attaque en cours et la sélection ont des vies différentes : un clic au sol arrête la première et garde la seconde.
- Garder l'attaque en cours pendant les déplacements : une seule variable, mais tous les états du joueur supposent que cible veut dire poursuite.
- Sélection dans un autoload : elle survivrait au changement de scène, ce qui est l'inverse de la règle.

## Hors du lot

Sélection au clavier de l'ennemi le plus proche, passage d'un ennemi au suivant, ordre d'attaque sans clic.
