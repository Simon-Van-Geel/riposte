# Conception : deux premières variantes de la SP 1 du Guerrier (lot 7.2)

Statut : jouée et approuvée par Simon le 28 décembre 2026, avec une onde de 2 s. Les points marqués † sont des choix faits en écrivant, à corriger s'ils déplaisent.

## But

Savoir vite si une variante change vraiment la façon de jouer, avant de construire les six autres et le système d'amélioration. Ces deux-là se répondent : faire tomber un groupe, puis le finir ennemi par ennemi.

## Règles

**Onde de choc, variante de la Riposte renforcée**
- Le contre-coup fait aussi tomber les ennemis à moins de 3 m de celui qui le reçoit, pendant 2 s †. Un boss garde sa résistance : 1,2 s. La première idée était 1 s, mais le voisin se relevait avant une deuxième Exécution : voir les mesures.
- L'ennemi riposté tombe 2,5 s, comme avant. L'onde ne blesse et ne repousse personne †.
- Un coup renvoyé de loin crée l'onde là où il touche.
- L'onde part même si le contre-coup tue l'ennemi †. Elle ne traverse pas les murs †.
- Un ennemi déjà à terre garde son temps restant. Un ennemi qui rentre chez lui ne tombe pas.
- Recharge 8 s au lieu de 6.

**Sentence, variante de l'Exécution**
- Tuer un ennemi à terre avec elle la recharge aussitôt. Un ennemi tué debout ne compte pas.
- Sinon, recharge 10 s au lieu de 8. Dégâts, portée et élan ne changent pas.

**Choix de la variante**
- Dans la fiche personnage (C), si la SP sélectionnée a des variantes. La version de départ reste un choix.
- Gratuit et possible à tout moment pendant l'essai. Les deux variantes sont disponibles d'office.
- Changer de variante ne recharge rien : toutes les versions d'une compétence partagent leur recharge.
- Le choix est sauvegardé. Une ancienne partie garde la version de départ, une nouvelle partie l'oublie.
- La barre de compétences affiche le nom de la variante.

## Approches

| Approche | Pour ou contre |
|---|---|
| **Une variante est un `SkillData` complet**, rangé dans `variants` de la SP et relié par `skill_id` (choisie) | Tout se règle dans l'Inspecteur, et une variante future peut avoir son propre effet |
| Une variante ne garde que ce qui change | Moins de valeurs répétées, mais il faut fusionner deux ressources à chaque lecture |
| La même, rangée dans la compétence de départ | Godot ne libère pas un script qui se contient lui-même : erreur à chaque import |
| Une condition dans le code de chaque compétence | Plus court pour deux variantes, illisible pour huit |

## Découpage

La base commune est posée d'abord. Ensuite, chaque lot a ses fichiers, et personne ne touche à ceux d'un autre.

| Lot | Fichiers |
|---|---|
| Base commune | `resources/skill_data.gd`, `resources/sp_data.gd`, `autoloads/sp_manager.gd`, `entities/player/player_skills.gd`, `data/` |
| Onde de choc | `combat/skills/riposte_skill.gd`, `combat/skill_projectile.gd`, `combat/knockdown_wave.gd`, `tools/test_riposte.gd` |
| Sentence | `combat/skills/execution_skill.gd`, `tools/test_warrior_sp.gd` |
| Fiche et sauvegarde | `ui/character_sheet.*`, `ui/hud.gd`, `autoloads/save_manager.gd`, `tools/test_progression.gd` |
| Intégration | documentation, essai des deux ensemble |

## Pas dans ce lot

Les six autres [variantes proposées](https://github.com/Simon-Van-Geel/jeu-test/pull/22), les niveaux d'amélioration, leur coût et leur lieu.

## À vérifier en jouant

- Onde de choc et Sentence ensemble : amusant, ou trop fort ?
- Avec l'épée de départ, × 4 fait 92 dégâts : un squelette en pleine santé y survit, et Sentence ne se recharge pas. Est-ce frustrant ?
- Après une mise à mort, il faut placer le curseur sur l'ennemi suivant. Est-ce naturel ?

## Mesures

- Deux exécutions de suite : 0,85 s entre les impacts, en pressant la touche dès que possible.
- Riposte, Exécution de l'ennemi riposté, puis de son voisin, avec 0,25 à 0,3 s de réaction à chaque geste : avec une onde de 1 s, le voisin est debout 0,1 s trop tôt ; avec 2 s, il reste environ 0,6 s de marge.
