# Améliorations possibles

Pistes pour aller au-delà des 7 étapes d'[ETAPES.md](ETAPES.md). Elles sont classées par thème ; l'ordre au sein d'un thème va du plus utile au plus accessoire. La numérotation est continue d'un thème à l'autre, pour pouvoir désigner une piste par son numéro. Les estimations (petit, moyen, gros) sont indicatives. Les pistes faites restent à leur place, barrées, pour garder leur numéro ; les nouvelles pistes prennent la suite (37 et au-delà).

État : pistes 1 à 14 faites.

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

15. ~~**Vue éclatée de chaque sous-ensemble en ses pièces**~~ : fait. En vue éclatée (F6), un clic sur un sous-ensemble ouvre sa fiche et écarte ses pièces autour de son centre, davantage le long de ses dimensions courtes (les rotors, empilés sur leur axe) ; le survol nomme alors chaque pièce. Un second clic le referme. `build_models.sh` détaille en plus l'interrupteur, la boîte à piles, les contacts du clavier, le basculeur, le couvercle du clavier et le bâti des rotors : le modèle passe à 513 pièces et 2,07 millions de triangles (28 FPS au lieu de 30).
16. ~~**Couleurs CAO à corriger**~~ : fait. Exceptions par début de nom dans `materials.gd` : molettes des rotors noires, loquet de bague en acier, anneau du câblage des rotors et barrettes derrière le tableau en noir.
17. ~~**Coordonnées de texture à la conversion**~~ : fait. `fcstd2glb.py` écrit des UV en mètres : chaque face est projetée selon l'axe dominant de sa normale, le fil suivant la plus grande longueur de la pièce, avec un décalage propre à chaque pièce. Le veinage suit chaque planche du coffret ; la peinture givrée les utilise aussi. Les matériaux reviennent au triplanaire sur un maillage sans UV.
18. ~~**Notice du coffret lisible**~~ : fait. `scripts/box_notice.gd` repère la plaque blanche dans le maillage du couvercle et y pose une feuille « Zur Beachtung! » dessinée au lancement. Le texte est une reconstitution dans l'esprit des notices d'époque, pas une transcription : ni l'article ni la CAO ne donnent celui de la réplique. L'insigne reçoit un émail bleu brillant (imprimé et rempli d'émail bleu, selon l'article).
19. ~~**Niveaux de détail**~~ : fait. `scripts/detail_levels.gd` : les pièces de moins de 12 mm ne projettent plus d'ombre, celles de moins de 2 cm disparaissent au-delà de 120 fois leur taille, et les contacts et le basculeur, enfermés sous le clavier, au-delà de 45 cm (sauf en vue éclatée) ; le seuil des LOD d'import passe à 2 pixels. Vue par défaut : 1,29 million de triangles au lieu de 1,96, 675 appels de dessin au lieu de 1 126, sans différence visible ; 36 FPS au lieu de 29 à 34 (Mobile), 41 au lieu de 36 (Compatibility). Le rendu reste limité par le remplissage des pixels (61 FPS à demi-résolution) ; la lumière d'appoint omni en coûte environ 20 %, mais une directionnelle à sa place était plus lente encore. `--full-detail` désactive ces réglages pour comparer.

## Version web

20. **Taille du téléchargement** (moyen) : 87 Mo avant la reconstruction du modèle pour les pistes 8 à 13, qui l'a découpé en plus de nœuds ; à remesurer. On peut compresser les maillages à l'import, retirer les pièces jamais visibles et précompresser le site (Brotli, gzip), ce qui ramènerait sans doute le tout autour de 30 à 40 Mo.
21. **Écrans tactiles** (moyen) : touches et rotors au doigt, pincement pour zoomer, et boutons à l'écran pour remplacer F1 à F11 et Échap, absentes des tablettes. Le double-clic (sortir un rotor, le réflecteur) et les glisser-déposer (câbles, rotors) devront avoir un équivalent tactile.
22. ~~**Réglages dans l'adresse**~~ : fait. `scripts/settings_code.gd` lit et écrit une ligne comme `#rotors=II-IV-V&rings=BUL&positions=BLA&reflector=B&plugs=AV-BS` (aussi `greek`, `ukw`, `uhr`…). La version web l'applique au lancement et quand l'adresse change, et réécrit l'adresse à chaque changement de réglages ; le bouton « Copier le lien » du panneau F1 copie l'adresse (ou, hors navigateur, l'option `--settings` équivalente). `--settings` accepte la même syntaxe. Vérifié par les tests et sur ordinateur ; la lecture de l'adresse n'a pas pu être essayée dans un navigateur ici.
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
31. **Mesure de performance automatique** (petit) : un script qui relève les FPS sur quelques vues fixes, pour repérer une régression comme celles de l'étape 2. Les mesures de la piste 19 montrent un écart de 10 à 15 % d'un lancement à l'autre : un tel script devrait répéter chaque mesure.
32. **Conversion plus rapide** (moyen) : paralléliser `fcstd2glb.py` par sous-ensemble, et ne régénérer que ce qui a changé.
33. **Exports Windows et macOS** (petit à moyen) : ajouter des préréglages. Il faudra des modèles d'export et, pour macOS, la signature.

## Site web

34. **Mise en ligne** (petit) : publier `website/` sur GitHub Pages par une action GitHub qui exporte la version navigateur et rend les images. Elles ne sont pas dans le dépôt ; les 87 Mo de la version navigateur dépassent ce qu'il est raisonnable d'y versionner.
35. **Démo du site plus complète** (petit) : reprendre dans `website/enigma.js` ce que le simulateur sait faire depuis les pistes 2 à 6 (M4, rotors VI à VIII, réflecteurs A et D, Uhr), et afficher le trajet du courant pour la lettre tapée (voir la piste 28).
36. **Version anglaise du site** (petit) : à faire avec la piste 26.

## Nouvelles pistes

37. **Lettres du réflecteur D à confirmer** (petit) : la CAO ne grave pas de lettres face aux 24 douilles ; le sens et l'origine de la numérotation sont un choix (piste 11). À comparer avec des photos d'un UKW-D d'origine, puis à corriger dans `reflector_wiring.gd`.
38. **Câblage de l'Uhr à confirmer** (petit) : il est reconstitué et cohérent avec les faits publiés (piste 6), mais aucun message réel chiffré avec l'Uhr ne l'a validé. Un tel message, avec sa clé, servirait de test de référence.
39. **Uhr en 3D** (moyen) : modéliser le boîtier et ses 20 fiches, branchées sur le tableau de connexions à la place des câbles, avec le bouton des 40 positions à tourner à la souris.
40. **4e rotor de la M4 en 3D** (moyen) : la réplique n'a pas de 4e rotor ; la M4 n'apparaît que dans les réglages et l'affichage. On pourrait afficher, dans la 4e fenêtre, le rotor fin et sa lettre à la place du « D » du réflecteur.
41. **Deux encoches visibles pour les rotors VI à VIII** (petit) : la bague à lettres du modèle n'a qu'une encoche ; en sortant un de ces rotors (piste 8), une seconde encoche ajoutée sur la bague montrerait pourquoi le voisin avance deux fois par tour.
42. **Procédure d'indicateur** (petit) : dans l'onglet « Messages », guider le chiffrement de la clé de message avec une Grundstellung (à ajouter au carnet de la piste 7), puis le placement des Kenngruppen en tête du message, comme les opérateurs de l'époque.
