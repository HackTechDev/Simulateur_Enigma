# Améliorations possibles

Pistes pour aller au-delà des 7 étapes d'[ETAPES.md](ETAPES.md). Elles sont classées par thème ; l'ordre au sein d'un thème va du plus utile au plus accessoire. La numérotation est continue d'un thème à l'autre, pour pouvoir désigner une piste par son numéro. Les estimations (petit, moyen, gros) sont indicatives. Les pistes faites sont retirées et décrites dans [FEATURES.md](FEATURES.md) ; les autres gardent leur numéro, auquel renvoient les messages de commit.

## Version web

20. **Taille du téléchargement** (moyen) : la version navigateur pèse 106 Mo avec les images des fiches et 98 Mo sans elles (87 Mo avant que le modèle soit détaillé pièce par pièce) ; l'archive Linux, 94 Mo. `tools/build_website.sh` affiche ces tailles à chaque construction du site. On peut compresser les maillages à l'import, retirer les pièces jamais visibles et précompresser le site (Brotli, gzip), ce qui ramènerait sans doute le tout autour de 30 à 40 Mo.
21. **Écrans tactiles** (moyen) : touches et rotors au doigt, pincement pour zoomer, et boutons à l'écran pour remplacer F1 à F12, Échap et les raccourcis Ctrl (aide, didacticiel, texte, préférences, mode opérateur, ralenti, vue en coupe), absents des tablettes. Le double-clic (sortir un rotor, le réflecteur) et les glisser-déposer (câbles, rotors) devront avoir un équivalent tactile.

## Ergonomie

26. **Interface en anglais** (moyen) : traduire l'interface, les fiches et les textes du didacticiel (six chapitres), du mode opérateur, du Morse et du ralenti avec le système de traduction de Godot, en anglais d'abord. Le choix de la langue irait dans les préférences (Ctrl+P). Le formulaire de message resterait en allemand.

## Outillage et qualité

29. **Tests d'interaction sans écran** (petit) : les lancer sous `xvfb-run`, pour pouvoir les automatiser. Cela les rendrait aussi plus fiables : sur le bureau, la vraie souris ou le clavier, quand ils touchent la fenêtre de test, faussent parfois un clic ou ajoutent une lettre au ruban. La suite compte maintenant 227 vérifications qui s'enchaînent dans une seule scène, et dure plusieurs minutes quand l'éditeur ou le jeu tourne à côté ; un test qui guette une lampe a déjà échoué une fois dans ces conditions, sans se reproduire. La découper en parties indépendantes, comme l'est déjà `test_features.gd` (143 vérifications, une fonction par sujet, que `-- --only` permet de choisir), permettrait de les lancer en parallèle, ou d'en relancer une seule. Les attentes comptées en images sont aussi à remplacer par des conditions : deux tests du ralenti ont échoué pour cette raison quand les trois suites tournaient ensemble.
30. **Intégration continue** (moyen) : tests de chiffrement, tests d'interaction et exports, à chaque commit. Les sources CAO et le modèle n'étant pas dans le dépôt, il faudrait un modèle réduit de test ou un cache des `.glb`.
31. **Mesure de performance automatique** (petit) : un script qui relève les FPS sur quelques vues fixes, pour repérer une régression comme celles de l'étape 2. Les mesures de la piste 19 montrent un écart de 10 à 15 % d'un lancement à l'autre : un tel script devrait répéter chaque mesure.
32. **Conversion plus rapide** (moyen) : paralléliser `fcstd2glb.py` par sous-ensemble, et ne régénérer que ce qui a changé.
33. **Exports Windows et macOS** (petit à moyen) : ajouter des préréglages. Il faudra des modèles d'export et, pour macOS, la signature. `tools/build_website.sh` les produirait alors avec les autres, et la page en proposerait le téléchargement.

## Site web

34. **Mise en ligne** (petit) : `tools/build_website.sh` construit maintenant tout le site en local (tests de la page, exports, copie, sommes de contrôle), soit 201 Mo. Reste à le publier, par exemple sur GitHub Pages avec une action qui lance ce script. Les images rendues et le modèle ne sont pas dans le dépôt : il faudrait les fournir à l'action. GitHub refuse aussi, dans un dépôt, les fichiers de plus de 100 Mo, et l'archive Linux en fait 94 : elle serait mieux placée dans une « Release » GitHub, avec un nom portant sa version, la page n'y renvoyant que par un lien.
35. **Démo du site plus complète** (petit) : reprendre dans `website/enigma.js` ce que le simulateur sait faire depuis les pistes 2 à 6 (M4, rotors VI à VIII, réflecteurs A et D, Uhr), et afficher le trajet du courant pour la lettre tapée, comme le fait le simulateur (F12), par exemple sur un schéma des rotors en SVG.
36. **Version anglaise du site** (petit) : à faire avec la piste 26.

## Nouvelles pistes

37. **Lettres du réflecteur D à confirmer** (petit) : la CAO ne grave pas de lettres face aux 24 douilles. Leur ordre est maintenant déduit du sens des contacts des rotors et de la place de la paire fixe (B–O, là où il n'y a pas de douille), ce qui les fait se lire dans le sens inverse des aiguilles d'une montre, face aux douilles. À comparer avec des photos d'un UKW-D d'origine, puis à corriger au besoin dans `reflector_wiring.gd`.
38. **Câblage de l'Uhr à confirmer** (petit) : il est reconstitué et cohérent avec les faits publiés (piste 6), mais aucun message réel chiffré avec l'Uhr ne l'a validé. Un tel message, avec sa clé, servirait de test de référence.
39. **Uhr en 3D** (moyen) : modéliser le boîtier et ses 20 fiches, branchées sur le tableau de connexions à la place des câbles, avec le bouton des 40 positions à tourner à la souris. Le fil du trajet du courant (F12) pourrait alors passer par l'Uhr, au lieu de sauter d'une douille à l'autre devant le tableau, et le chapitre 5 du didacticiel la montrerait. Le branchement animé à l'ouverture du coffret poserait alors ses fiches au lieu des dix câbles.
40. **4e rotor de la M4 en 3D** (moyen) : la réplique n'a pas de 4e rotor ; la M4 n'apparaît que dans les réglages et l'affichage. On pourrait afficher, dans la 4e fenêtre, le rotor fin et sa lettre à la place de la lettre du réflecteur, dans un boîtier plus mince que celui du modèle (les réflecteurs B mince et C mince sont montrés dans le boîtier du D), et le fil du trajet du courant (F12) s'y arrêterait. Le ralenti d'une touche (Ctrl+E) nommerait alors ce rotor : aujourd'hui, avec la M4, il passe directement du rotor de gauche au réflecteur.
45. **Version web à vérifier dans un navigateur** (petit, à faire en premier) : la page de chargement (piste 23) et les réglages lus dans l'adresse (piste 22) n'ont été vérifiés que par l'export et sur ordinateur ; Firefox sans écran ne lance pas la page ici. Il faut les essayer dans un vrai navigateur, ainsi que le fil du trajet du courant : son shader n'a été vérifié qu'avec le même moteur de rendu (Compatibility) sur ordinateur. Sont aussi à regarder la lettre des réflecteurs A, B et C, qui utilise une police du système, et la liste des fiches affichée pendant le branchement. Les ajouts récents n'y ont pas été essayés non plus : l'ouverture d'un message par lien, le téléchargement du formulaire (une ou plusieurs images), le son du Morse, la conservation des préférences, et les raccourcis Ctrl+E, Ctrl+O, Ctrl+P, Ctrl+M et Ctrl+D, que certains navigateurs gardent pour eux. S'ils ne passent pas, il faudra des boutons à l'écran (piste 21) ou d'autres touches.
47. **Didacticiel au doigt et sur le web** (petit) : il s'ouvre par Ctrl+D, absent des tablettes, et demande de taper au clavier. Un bouton à l'écran (avec la piste 21) et un lien `#tutorial` dans l'adresse de la version web le rendraient accessible partout.
53. **Câbles repliés dans le coffret** (moyen) : coffret fermé, les câbles sont débranchés et cachés. On pourrait les laisser branchés, plaqués entre le tableau et la porte. Il faut d'abord mesurer si les fiches tiennent derrière la porte fermée.

66. **Carnet commun d'un autre mois** (petit) : le carnet tiré d'un mot de passe est toujours celui du mois en cours, lu sur l'horloge de chacun. Un message chiffré le 31 et lu le 1er ne trouve donc plus son carnet. Un choix du mois, à côté du mot de passe, suffirait.
67. **Lien de message sans la clé** (petit) : le lien actuel porte les réglages, donc tout le monde peut lire le message. Un second bouton copierait seulement l'en-tête et le texte chiffré ; le destinataire réglerait sa machine avec le carnet commun, comme en 1941.
68. **Vitesse du ralenti** (petit) : la séquence dure 25 à 30 secondes et ne s'arrête pas. On pourrait choisir sa vitesse dans les préférences, et la mettre en pause pour regarder un étage, utile en classe.

## Casser le code

56. **Attaque par mot probable** (moyen) : à partir d'un message chiffré et d'un mot supposé (WETTERBERICHT, par exemple), montrer où le mot peut se placer. Aucune lettre ne se chiffrant en elle-même, les positions où une lettre coïncide sont éliminées une à une à l'écran. C'est la base des pistes 57 et 58.
57. **Mini-bombe de Turing** (gros) : à partir d'un mot placé (piste 56), essayer les ordres et les positions des rotors jusqu'à trouver ceux qui conviennent, avec les tambours qui tournent à l'écran. Le temps de calcul en GDScript est à mesurer d'abord, surtout dans la version web.
58. **Défis** (petit à moyen) : des messages à déchiffrer, du plus facile (une bague inconnue) au plus difficile (deux câbles manquants), avec des indices et la progression conservée, comme pour le didacticiel.

## Comprendre

65. **Autres Enigma** (moyen) : la version commerciale, celle des chemins de fer et celle de l'Abwehr, pour comparer leurs faiblesses. Leurs câblages et leur mécanisme d'avance sont à vérifier sur des sources publiées ; la 3D resterait celle de l'Enigma I.
