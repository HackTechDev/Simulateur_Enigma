# Améliorations possibles

Pistes pour aller au-delà des 7 étapes d'[ETAPES.md](ETAPES.md). Elles sont classées par thème ; l'ordre au sein d'un thème va du plus utile au plus accessoire. La numérotation est continue d'un thème à l'autre, pour pouvoir désigner une piste par son numéro. Les estimations (petit, moyen, gros) sont indicatives. Les pistes faites sont retirées et décrites dans [FEATURES.md](FEATURES.md) ; les autres gardent leur numéro, auquel renvoient les messages de commit.

## Version web

20. **Taille du téléchargement** (moyen) : 87 Mo avant la reconstruction du modèle pour les pistes 8 à 13, qui l'a découpé en plus de nœuds ; à remesurer. On peut compresser les maillages à l'import, retirer les pièces jamais visibles et précompresser le site (Brotli, gzip), ce qui ramènerait sans doute le tout autour de 30 à 40 Mo.
21. **Écrans tactiles** (moyen) : touches et rotors au doigt, pincement pour zoomer, et boutons à l'écran pour remplacer F1 à F11 et Échap, absentes des tablettes. Le double-clic (sortir un rotor, le réflecteur) et les glisser-déposer (câbles, rotors) devront avoir un équivalent tactile.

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
