# Journal des modifications

Format inspiré de [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/).

## [0.2] - 2026-12-31

### Modifié
- Le jeu s'appelle maintenant Riposte. Les parties existantes se chargent toujours.
- La liste des touches du menu pause est à jour, et le texte de la SP en bas à gauche ne passe plus sous les compétences.
- Le mage squelette et le Seigneur Squelette tendent la main pour lancer un sort, avec une vraie animation de sort.
- La potion passe de la touche 3 à la touche 4.
- Exécution : si l'ennemi sélectionné est trop loin, elle ne frappe plus celui sous le curseur à sa place.
- Les compétences ciblées visent d'abord l'ennemi sélectionné, puis celui sous le curseur.
- Le nom d'une zone s'affiche un peu plus bas, sous les barres de vie.
- Spécialisation Guerrier : elle a maintenant ses propres compétences. La Charge et le Tourbillon restent ceux de la classe de base. Une ancienne partie garde sa carte.
- Une compétence pressée un peu trop tôt part dès que possible.
- Les deux boss ont trois fois plus de PV : 1080 pour le Gardien, 2160 pour le Seigneur Squelette.
- Le personnage commence avec quatre compétences, sans spécialisation : Riposte sur Espace, Charge sur 1, Tourbillon sur 2, Coup de bouclier sur 3. Une ancienne partie les reçoit au chargement.
- Tourbillon : le personnage tourne pendant 2 s en se déplaçant, traverse les groupes et frappe cinq fois tout autour, au lieu d'une seule onde.
- Une spécialisation active remplace les compétences 1, 2 et 3 ; la Riposte reste sur Espace.
- L'Agilité accélère la recharge de toutes les compétences.
- Une seule barre montre la touche, le nom et la recharge de chaque compétence.
- L'attaque du joueur est un enchaînement automatique de trois coups d'épée ; le dernier est plus fort.
- L'impact des coups tombe au moment où l'épée touche l'ennemi.
- Les squelettes de mêlée et le Seigneur Squelette attaquent à l'épée.
- Les dégâts reçus s'affichent en rouge.
- Scènes et scripts rangés par domaine (`scenes`, `entities`, `world`, `ui`, `combat`).
- Fichiers `ennemy*` renommés en `enemy*`.
- `GameData` activé comme premier autoload ; le catalogue d'armes est dans `data/weapon_database.tres`.
- Origine et licence CC0 de tous les assets vérifiées.

### Ajouté
- Menu de la SP, sur la touche P : le principe de la SP équipée, ses compétences et leurs deux versions au choix. La fiche personnage (C) ne montre que les statistiques.
- Spécialisation Guerrier : deux versions au choix pour chaque compétence, sauf la Riposte. **Exécution** : Sentence, qui se recharge en tuant un ennemi à terre, ou Acharnement, qui monte sur lui et le frappe tant qu'on ose. **Lancer de bouclier** : Harpon, qui cloue un ennemi à terre puis le tire jusqu'au joueur à travers les autres, ou Enclume, qui retombe trois secondes plus tard.
- Palet ou Otage (Guerrier), au choix sur la touche 2. **Palet** : un ennemi à terre glisse vers la souris et percute les autres. **Otage** : relever un ennemi à terre et le tenir devant soi, sans bouger ; chaque coup qu'il prend à la place du joueur renforce la poussée qui le renvoie au sol.
- Compétences à réactiver (Acharnement, Otage, Harpon) : la case reste allumée et dit ce que la touche fera. Une ligne fait le tour du cadre et se vide avec le temps qui reste, puis rougit quand il va manquer.
- Test automatique des compétences contre un ennemi à terre (`tools/test_ground_skills.gd`).
- Test automatique du rappel du bouclier (`tools/test_shield_recall.gd`).
- Bruits de pas du joueur, calés sur ses pieds, et son à la mort des ennemis.
- Lancer de bouclier (Guerrier), sur la touche 3.
- Sélection : un premier clic sélectionne un ennemi sans l'attaquer, un deuxième l'attaque. Il reste sélectionné, même quand on s'éloigne. Sa barre de vie s'affiche en haut, avec une croix pour le désélectionner, et un anneau blanc l'entoure.
- Touche A : attaquer l'ennemi sélectionné, sans viser.
- À l'arrêt, le personnage reprend tout seul l'attaque de l'ennemi sélectionné s'il est tout près.
- Test automatique de la sélection (`tools/test_selection.gd`).
- Riposte renforcée (Guerrier) : l'ennemi riposté tombe à terre, boss compris.
- Exécution (Guerrier) : un coup lent et énorme, deux fois plus fort sur un ennemi à terre.
- Coup de bouclier, dès le début : un bond sur l'ennemi visé, qui reçoit ensuite 20 % de dégâts en plus.
- Test automatique de la SP Guerrier (`tools/test_warrior_sp.gd`).
- Riposte : une garde d'une seconde qui bloque le premier coup, boss compris, et le rend plus fort. Un tir est renvoyé.
- Petit bouclier rond en main, sauf avec le Mage et l'Assassin.
- Test automatique de la Riposte (`tools/test_riposte.gd`).
- Spécialisation Assassin, donnée par la quête des mages de l'étage 2 : Pas de l'ombre, Marque et dague en main. Une partie qui a déjà rendu la quête la reçoit au chargement.
- Message à l'écran quand une spécialisation est débloquée.
- Animations de blessure et de mort du joueur.
- Test automatique de l'Assassin (`tools/test_assassin.gd`).
- L'expérience fait monter de niveau, jusqu'au niveau 20 : soin complet, éclat doré, son et message.
- Fiche personnage sur la touche C : 3 points par niveau à répartir entre Force, Vitalité, Esprit et Agilité.
- Barre d'expérience sous les points de vie, avec un rappel des points à répartir.
- Une ancienne partie reçoit l'expérience de ses quêtes déjà rendues.
- Test automatique de la progression (`tools/test_progression.gd`).
- Épée visible en main, dont la couleur dépend de l'arme équipée.
- Test automatique du combat (`tools/test_combat.gd`).
- Reprise des sauvegardes v0.1 malgré le déplacement des scènes.
- Documentation, crédits, modèles GitHub, vérification et export automatiques.
- Règles communes aux agents dans `AGENTS.md`.
- Règles du jeu dans `docs/GDD.md` et carte du code dans `docs/CODE.md`.
- Licence MIT pour le code.

### Retiré
- La roulade d'esquive et son orientation aux flèches.

### Corrigé
- Un ennemi au repos renversé sans être blessé ne remarquait plus le joueur en se relevant.
- Au village, entre le Maître des Quêtes et le forgeron, seul le plus proche répond à la touche E.
- Le suivi de quête affiche le nom de l'ennemi, pas son identifiant (« Squelette mage » au lieu de `skeleton_mage`).
- Vaincre le Seigneur Squelette annonce la fin du donjon, au lieu d'un étage 3 qui n'existe pas.
- La quête des shrooms annonce le bon nombre d'ennemis : 5, et non 7.
- La spécialisation active est conservée au chargement de la partie.
- Le nom du Seigneur Squelette s'affiche sans crochet en trop.
- Une coupure pendant la sauvegarde ne fait plus perdre la partie : la sauvegarde précédente est gardée et reprise si la dernière est illisible.
- Un ennemi en train de frapper ne touche plus le joueur pendant la pause.
- Le projectile du Mage ne disparaît plus pendant la pause.
- L'erreur `Parameter "material" is null` ne remplit plus les journaux quand une épée est détruite pendant un flash ou avec une spécialisation active.

## [0.1] - 2026-12-19

### Ajouté
- Village, étage 1 (Clairière) et étage 2 (Ruines), reliés par un portail avec sélection d'étage.
- Combat avec esquive, compétences et potions ; ennemis au corps à corps et à distance ; deux boss.
- Quêtes, forgeron, améliorations d'arme et d'armure, butin.
- Menu principal, menu pause, sauvegarde, musiques et effets sonores.
