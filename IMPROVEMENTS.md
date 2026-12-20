# Améliorations possibles

Pistes pour aller au-delà des 7 étapes d'[ETAPES.md](ETAPES.md). Elles sont classées par thème ; l'ordre au sein d'un thème va du plus utile au plus accessoire. La numérotation est continue d'un thème à l'autre, pour pouvoir désigner une piste par son numéro. Les estimations (petit, moyen, gros) sont indicatives.

## Réalisé

1. ~~**Rendus Blender des fiches**~~ : fait. Les 33 images de l'article Hackaday sont remplacées par des rendus Blender du modèle FreeCAD, avec les arêtes tracées (`tools/build_renders.sh`). Les exports ne contiennent plus de contenu tiers ; `--sans-images` sert seulement à alléger un export.

## Fidélité historique et chiffrement

2. ~~**Machine M4 à 4 rotors**~~ : fait. 4e rotor Beta ou Gamma et réflecteurs B mince et C mince, sans modèle 3D ; vérifié sur un message réel de l'U-264 (1942).
3. ~~**Rotors VI, VII et VIII**~~ : fait, avec un test du double pas sur les deux encoches (Z et M).
4. ~~**Messages historiques à déchiffrer**~~ : fait. `scripts/enigma/historical_messages.gd` : Barbarossa 1941, manuel de 1930 (réflecteur A), U-264 1942 (M4) et Luftwaffe 1945 (réflecteur D), chargeables et tapés automatiquement depuis l'onglet « Messages » du panneau F1.
5. ~~**Vecteur de référence pour le réflecteur D**~~ : fait. Message de la Luftwaffe du 11 mars 1945 (2e partie), clé retrouvée par Ostwald et Weierud, « History and Modern Cryptanalysis of Enigma's Pluggable Reflector », Cryptologia, 2016. Il a révélé une erreur de notation : la paire fixe est B–O dans l'alphabet du courant, et les feuilles de clés notent les 12 autres paires sans J ni Y, dans un ordre inversé. Le câblage se saisit maintenant dans cette notation allemande.
6. ~~**Uhr**~~ : fait, sans modèle 3D. Le câblage du disque est reconstitué et vérifié contre les faits publiés par Crypto Museum (connexions 00-06, 02-04, 03-29, 17-27, réciprocité toutes les 4 positions, exemple de la position 03), mais pas contre un message chiffré réel avec l'Uhr.
7. ~~**Carnet de clés**~~ : fait. `scripts/enigma/key_sheet.gd`, onglet « Carnet de clés » du panneau F1.

## Interaction dans la 3D

8. ~~**Bagues réglées sur le rotor lui-même**~~ : fait. Double-clic sur un rotor (couvercle ouvert) : il sort de la machine ; la molette tourne sa bague à lettres, qui porte l'encoche, sur le corps du rotor. Double-clic ou Échap pour le remettre.
9. ~~**Échanger les rotors en 3D**~~ : fait. Glisser un rotor le long de l'axe : le couvercle se relève, l'arbre sort, et le rotor lâché sur un autre emplacement échange sa place (il garde sa bague et sa lettre).
10. ~~**Câbles par glisser-déposer**~~ : fait, en plus des deux clics. Une fiche branchée se déplace de la même façon ; lâchée dans le vide, elle est retirée.
11. ~~**Câblage du réflecteur D en 3D**~~ : fait. Double-clic sur le réflecteur : il sort, face aux 24 douilles (cercle de 31,3 mm mesuré sur la CAO), repérées en notation allemande ; les cavaliers se posent d'un clic sur deux douilles. Le sens et l'origine de la numérotation sont un choix : la CAO ne grave pas de lettres face aux douilles.
12. ~~**Interrupteur d'alimentation fonctionnel**~~ : fait. La manette du couvercle (clic, molette ou F11) passe par hell, dkl., aus et Sammler 4V, aux angles des repères de sa plaque. La lampe d'essai de droite allume toutes les lampes tant qu'on la tient, celle de gauche teste chaque câble à son tour.
13. ~~**Porte avant et couvercle du coffret animés**~~ : fait (F10). Le coffret s'ouvre de lui-même au lancement interactif ; les compas du couvercle suivent le mouvement.
14. ~~**Lampe plus réaliste**~~ : fait. Allumage et extinction progressifs, lumière plus portée sous le couvercle fermé, halo de la fenêtre proportionnel à l'éclat.

## Rendu et contenu 3D

15. **Vue éclatée de chaque sous-ensemble en ses pièces** (moyen) : étendre `--explode` à la construction (rotors, réflecteur, couvercle, interrupteur) et ajouter un second niveau d'éclatement à la vue F6. C'était annoncé à l'étape 6 et n'est fait que pour le clavier, le tableau des lampes et le tableau de connexions.
16. **Couleurs CAO à corriger** (petit) : certaines pièces gardent la couleur par défaut de FreeCAD (molettes des rotors blanches au lieu de noires, par exemple). Il faut des exceptions par nom dans `materials.gd`, ou des couleurs corrigées à la conversion.
17. **Coordonnées de texture à la conversion** (moyen) : générer des UV dans `fcstd2glb.py` pour remplacer la projection triplanaire (veinage du bois orienté selon chaque planche, décalcomanies, gravures).
18. **Notice du coffret lisible** (petit) : appliquer une texture de la notice et de l'insigne Enigma sur les pièces correspondantes du couvercle du coffret.
19. **Niveaux de détail** (moyen) : alléger les pièces éloignées ou cachées (visserie intérieure, circuits). Cela profiterait surtout à la version web.

## Version web

20. **Taille du téléchargement** (moyen) : 87 Mo aujourd'hui. On peut compresser les maillages à l'import, retirer les pièces jamais visibles et précompresser le site (Brotli, gzip), ce qui ramènerait sans doute le tout autour de 30 à 40 Mo.
21. **Écrans tactiles** (moyen) : touches et rotors au doigt, pincement pour zoomer, et boutons à l'écran pour remplacer F1 à F8, absentes des tablettes.
22. **Réglages dans l'adresse** (petit) : par exemple `#rotors=II-IV-V&rings=BUL&plugs=AV-BS`, pour partager une configuration par lien. Cela remplacerait les options de ligne de commande, qui n'existent pas sur le web.
23. **Page d'accueil** (petit) : un écran de chargement aux couleurs du projet, avec les crédits et les liens vers l'article et GrabCAD. Le site de `website/` peut en fournir le style.

## Ergonomie

24. **Réglages et ruban conservés** (petit) : les enregistrer dans `user://` pour les retrouver au lancement suivant.
25. **Saisie et copie de texte** (petit) : coller un texte pour le chiffrer d'un coup, copier le ruban chiffré, et exporter les deux en `.txt`.
26. **Interface en anglais** (moyen) : traduire l'interface et les fiches avec le système de traduction de Godot, en anglais d'abord.
27. **Accessibilité** (petit) : taille du texte réglable, contraste du ruban, et sons désactivables séparément (touches, rotors).
28. **Mode pédagogique** (moyen) : afficher le trajet du courant à travers le tableau de connexions, les rotors et le réflecteur pour la lettre tapée, avec l'état de chaque étage.

## Outillage et qualité

29. **Tests d'interaction sans écran** (petit) : les lancer sous `xvfb-run`, pour pouvoir les automatiser.
30. **Intégration continue** (moyen) : tests de chiffrement, tests d'interaction et exports, à chaque commit. Les sources CAO et le modèle n'étant pas dans le dépôt, il faudrait un modèle réduit de test ou un cache des `.glb`.
31. **Mesure de performance automatique** (petit) : un script qui relève les FPS sur quelques vues fixes, pour repérer une régression comme celles de l'étape 2.
32. **Conversion plus rapide** (moyen) : paralléliser `fcstd2glb.py` par sous-ensemble, et ne régénérer que ce qui a changé.
33. **Exports Windows et macOS** (petit à moyen) : ajouter des préréglages. Il faudra des modèles d'export et, pour macOS, la signature.

## Site web

34. **Mise en ligne** (petit) : publier `website/` sur GitHub Pages par une action GitHub qui exporte la version navigateur et rend les images. Elles ne sont pas dans le dépôt ; les 87 Mo de la version navigateur dépassent ce qu'il est raisonnable d'y versionner.
35. **Démo du site plus complète** (petit) : réflecteur D, rotors VI à VIII, et trajet du courant affiché pour la lettre tapée (voir la piste 28).
36. **Version anglaise du site** (petit) : à faire avec la piste 26.
