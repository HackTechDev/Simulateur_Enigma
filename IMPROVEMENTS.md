# Améliorations possibles

Pistes pour aller au-delà des 7 étapes d'[ETAPES.md](ETAPES.md). Elles sont classées par thème ; l'ordre au sein d'un thème va du plus utile au plus accessoire. La numérotation est continue d'un thème à l'autre, pour pouvoir désigner une piste par son numéro. Les estimations (petit, moyen, gros) sont indicatives.

## Réalisé

1. ~~**Rendus Blender des fiches**~~ : fait. Les 33 images de l'article Hackaday sont remplacées par des rendus Blender du modèle FreeCAD, avec les arêtes tracées (`tools/build_renders.sh`). Les exports ne contiennent plus de contenu tiers ; `--sans-images` sert seulement à alléger un export.

## Fidélité historique et chiffrement

2. **Machine M4 à 4 rotors** (moyen) : ajouter le quatrième rotor fin (Beta, Gamma) et les réflecteurs minces B et C, pour déchiffrer les messages de la Kriegsmarine. La logique se prête bien à l'ajout ; il n'existe pas de modèle 3D, mais le réflecteur D en tient lieu sur la réplique.
3. **Rotors VI, VII et VIII** (petit) : ce sont les rotors navals à deux encoches, ce qui change le double pas. Il faudra un test dédié.
4. **Messages historiques à déchiffrer** (petit) : une bibliothèque de messages authentiques (Barbarossa 1941, messages navals du projet M4), avec leurs réglages, chargeables en un clic. Le test Barbarossa existe déjà.
5. **Vecteur de référence pour le réflecteur D** (petit) : il manque un message chiffré publié avec un câblage D connu pour valider cette partie, comme indiqué à l'étape 3. À chercher dans les archives de la Luftwaffe ou de la Reichsbahn.
6. **Uhr** (moyen) : le boîtier accessoire qui brouillait le tableau de connexions. On peut le simuler sans modèle 3D.
7. **Carnet de clés** (petit) : générer une feuille de clés du jour au format d'époque (Walzenlage, Ringstellung, Steckerverbindungen, Kenngruppen), puis l'appliquer d'un clic.

## Interaction dans la 3D

8. **Bagues réglées sur le rotor lui-même** (moyen) : sortir un rotor de la machine, tourner sa bague dans la vue, et voir l'encoche se déplacer. Les bagues ne se règlent aujourd'hui que dans le panneau F1.
9. **Échanger les rotors en 3D** (moyen) : soulever le couvercle intérieur, retirer l'arbre et réordonner les rotors par glisser-déposer.
10. **Câbles par glisser-déposer** (petit) : tirer une fiche d'une douille à l'autre, en plus des deux clics actuels, avec un câble qui suit la souris.
11. **Câblage du réflecteur D en 3D** (moyen) : brancher les paires sur la face du réflecteur, comme sur la réplique (douilles bananes de 3 mm).
12. **Interrupteur d'alimentation fonctionnel** (petit) : le sélecteur du couvercle éteint les lampes, et les deux lampes d'essai en plus servent au test des lampes et des câbles, comme sur la réplique.
13. **Porte avant et couvercle du coffret animés** (petit) : ouvrir le coffret au début, puis rabattre la porte pour dégager le tableau de connexions.
14. **Lampe plus réaliste** (petit) : un léger temps de chauffe et d'extinction, et une lueur qui éclaire la lettre et la plaque déflectrice.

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
