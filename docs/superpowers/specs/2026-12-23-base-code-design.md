# Conception : préparer la base de code

Statut : les trois étapes et leur ordre ont été validés par Simon le 23 décembre 2026. Les points marqués † sont des choix techniques de l'agent.

## But

Pouvoir ajouter des voies, des SP et des ennemis sans recopier de code. **Le jeu reste identique** pendant les trois étapes : mêmes dégâts, délais, déplacements, sons et effets.

## Les étapes

Une pull request par étape. L'agent la fusionne lui-même si toutes les vérifications passent.

1. **Compétences** : tester les quatre du Guerrier et du Mage, puis sortir toutes les compétences de `player.gd`.
2. **Ménage** : regrouper le code copié (réglages audio des deux menus, animation des deux PNJ, bannière des deux boss), retirer les précautions inutiles sur les autoloads, n'avoir qu'une liste de quêtes.
3. **Ennemis et boss** : tester leur comportement, puis leur donner une base commune. Un effet comme ralentir ou étourdir s'écrira alors une seule fois.

## Hors du lot

- Toute nouvelle compétence, SP, voie ou règle : Simon y réfléchit.
- L'équilibrage et les défauts connus de `docs/ETAT.md`. Un défaut découvert en route est signalé, pas corrigé en silence.
- Le format des sauvegardes.

## Approches envisagées pour les compétences †

| Approche | Avantage | Limite |
|---|---|---|
| **A. Un fichier par type de compétence, et un nœud qui les lance (choisie)** | Ajouter un type ne touche qu'un petit fichier et une ligne | Quelques fichiers de plus |
| B. Déplacer le tout dans un seul fichier | Le plus rapide | Le même gros fichier, ailleurs, dès 12 SP |
| C. Une scène par compétence | Réglable dans l'Inspecteur | Lourd pour des effets de quelques lignes, et les `.tres` règlent déjà les valeurs |

## Preuve que rien ne change †

- Les nouveaux tests passent d'abord sur l'ancien code, puis sur le nouveau, avec les mêmes valeurs attendues.
- Un scénario identique est joué par l'ancienne et la nouvelle version. Positions, PV, états, animations et effets sont comparés image par image.
- Limite : le rendu n'est pas contrôlé à l'œil.
