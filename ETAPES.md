# Étapes du simulateur Enigma 3D

Chaque étape est validée par l'utilisateur avant de passer à la suivante.

Légende : ✅ validée · 🟡 terminée, en attente de validation · ⬜ à faire

| # | Étape | État |
|---|-------|------|
| 1 | Conversion CAO → glTF | ✅ validée |
| 2 | Projet Godot et machine statique | ✅ validée |
| 3 | Logique de chiffrement | ✅ validée |
| 4 | Interaction : touches, rotors, lampes | ✅ validée |
| 5 | Réglages dans la 3D | ✅ validée |
| 6 | Finitions | ✅ validée |
| 7 | Export Linux et web | ✅ validée |

---

## 1. Conversion CAO → glTF — ✅ validée

Convertir les fichiers FreeCAD en un modèle 3D lisible par Godot, sans installer FreeCAD.

- Environnement Python `tools/.venv` avec `cadquery-ocp` (OpenCascade).
- `tools/fcstd2glb.py` lit directement l'assemblage `FreeCad Files/Assembly/Enigma Assembly.FCStd` : formes A2plus déjà positionnées et couleurs par face.
- Option `--explode` : détaille pièce par pièce les sous-ensembles qu'A2plus avait fusionnés. Elle sert pour les 26 touches, nommées par lettre, et les 28 ampoules E10.
- Les lampes suivent la disposition du clavier (QWERTZUIO / ASDFGHJK / PYXCVBNML). Deux ampoules en plus servent de voyants de test.
- `tools/build_models.sh` produit `godot/models/enigma_full.glb` en une minute environ.
- Abandonné : la conversion des STEP (`tools/step2glb.py`), beaucoup trop lente (plus de 13 minutes pour le seul panneau de lampes).

## 2. Projet Godot et machine statique — ✅ validée

- Projet Godot 4.7 dans `godot/` : la machine posée sur une table, avec ciel d'ambiance, soleil avec ombres et brouillard de fond.
- Caméra orbitale : clic gauche pour tourner, clic droit pour déplacer, molette pour zoomer, F pour recentrer.
- La touche B affiche ou masque le coffret en bois.
- Mode capture en ligne de commande : `-- --screenshot fichier.png [--hide-box] [--view yaw,pitch,distance]`.
- Performances adaptées à l'Intel HD 630 : environ 40 images par seconde, au lieu de 6 au départ. Réglages retenus : moteur de rendu Mobile, ombres 2048, FXAA, matériaux simple face, maillage à 0,25 mm (1,5 million de triangles).

## 3. Logique de chiffrement — ✅ validée

`godot/scripts/enigma/enigma_machine.gd` (classe `EnigmaMachine`) contient la logique en GDScript, indépendante de la 3D :

- rotors I à V avec leur câblage historique, bagues (Ringstellung) et positions de départ ;
- avancement des rotors, avec le double pas du rotor du milieu ;
- tableau de connexions (jusqu'à 13 paires) ;
- réflecteurs B et C, et réflecteur D programmable : 12 paires au choix plus la paire fixe J–Y (notation de Bletchley). *Corrigé après l'étape 7 : la paire fixe est B–O en notation de Bletchley, et les 12 paires se saisissent en notation allemande, sans J ni Y.*
- Les saisies invalides (lettre en double, paire avec J ou Y pour le réflecteur D…) sont refusées avec un message en français, sans modifier le réglage en cours.
- Signaux `letter_encoded` et `positions_changed`, prévus pour piloter la 3D à l'étape 4.

Tests : `godot/tests/test_enigma.gd`, 30 vérifications, toutes réussies :

- vecteur classique AAAAA → BDZGO ;
- double pas ADU → ADV, AEW, BFX ;
- déchiffrement complet du message Barbarossa de 1941 ;
- réciprocité et absence d'auto-chiffrement, sur des réglages aléatoires, avec les réflecteurs B, C et D ;
- validation des saisies et signaux.

Contrôle : casser volontairement le double pas ou les bagues fait bien échouer les tests correspondants.

Limite (levée après l'étape 7, voir plus bas) : aucun message de référence publié avec le réflecteur D n'a été trouvé. Ce réflecteur est vérifié par ses propriétés (réciprocité, paire fixe J–Y, pas d'auto-chiffrement), pas par un message historique.

## 4. Interaction : touches, rotors, lampes — ✅ validée

`godot/scripts/machine_controller.gd` relie la logique de l'étape 3 au modèle 3D. `godot/scripts/hud.gd` gère l'affichage à l'écran.

- On tape au clavier physique (AZERTY compris : c'est la lettre produite qui compte, pas la position de la touche) ou on clique sur les touches 3D.
- La touche s'enfonce de 8 mm, les rotors avancent avec une petite animation, et la lampe de la lettre chiffrée s'allume tant que la touche est tenue.
- Une seule touche à la fois, comme le blocage mécanique de la vraie machine.
- Rotors calibrés sur le modèle : la lettre du haut de chaque rotor correspond à la fenêtre. Le rotor 3 est monté retourné dans la CAO, d'où un décalage de 13 lettres.
- Les lampes reçoivent leur lettre d'après la touche la plus proche dans la même rangée.
- À l'écran : les réglages, les fenêtres, la lettre allumée en grand, et un ruban du texte tapé et chiffré par groupes de 5.
- Nouvelles touches, puisque les lettres servent désormais à taper : F2 pour le coffret, F3 pour recentrer, F4 pour remettre les rotors sur AAA et effacer le ruban.
- Le clic gauche ne fait tourner la vue que s'il commence en dehors des touches.
- Options de démo : `--type TEXTE`, `--hide "Lid Assembly"`, `--target x,y,z`, `--quit-when-done`. Une vidéo s'obtient avec `--write-movie demo.avi`.

Tests : `godot/tests/test_interaction.gd` simule de vrais événements souris et clavier, 14 vérifications, toutes réussies. Les 30 tests de l'étape 3 passent toujours. Environ 38 images par seconde.

La lecture couvercle fermé, avec les lampes derrière les lettres, a été ajoutée à l'étape 5.

## 5. Réglages dans la 3D — ✅ validée

- **Panneau de réglages** (F1 ou bouton « Réglages ») : `godot/scripts/settings_panel.gd`.
  - Il règle les rotors I–V (chacun une seule fois), les bagues 01–26, les positions, le réflecteur B, C ou D, le câblage du réflecteur D et les fiches.
  - Rien n'est appliqué avant « Appliquer », et une saisie invalide est refusée avec un message en français.
  - Tant que le panneau est ouvert, les lettres vont dans les champs, pas à la machine.
- **Molettes** : la molette de la souris sur un rotor le fait tourner d'un cran, sans faire avancer les autres. Ailleurs, la molette zoome toujours.
- **Tableau de connexions en 3D** : `godot/scripts/plugboard_3d.gd`.
  - Un clic sur deux douilles les relie par un câble : la fiche vient de la CAO, le cordon pend sous le tableau. Un clic sur une douille câblée retire le câble.
  - Les douilles suivent la disposition de la vraie machine : QWERTZUIO / ASDFGHJK / PYXCVBNML.
  - Les câbles restent synchronisés avec le panneau. `tools/build_models.sh` sépare désormais les pièces du « Patch Panel Assembly ».
- **Couvercle** (F5) : il pivote de 45° autour de sa charnière. Couvercle fermé, la lettre allumée brille derrière sa fenêtre, comme sur la vraie machine.
- **Correction de l'étape 4** : couvercle fermé, les fenêtres montraient la lettre précédant le réglage. Le calibrage des rotors est décalé d'un cran : les fenêtres affichent maintenant exactement les positions.
- Options de démo : `--settings "rotors=II IV V;rings=BUL;positions=BLA;reflector=B;plugboard=AV BS"`, `--lid-closed`, `--show-settings`.

Tests : `test_interaction.gd` passe de 14 à 37 vérifications, toutes réussies. Elles couvrent la molette, les câbles, les réglages refusés, le déchiffrement Barbarossa depuis les réglages, F1 et F5. Les 30 tests de chiffrement passent toujours. Avec 10 câbles branchés, l'affichage tourne à environ 29 images par seconde, contre 31 sans câble.

## 6. Finitions — ✅ validée

- **Matériaux** (`godot/scripts/materials.gd`) : au chargement, chaque surface est classée d'après sa couleur FreeCAD et reçoit un matériau partagé.
  - Les pièces imprimées ou peintes deviennent du noir givré, avec une carte de normales en bruit.
  - Visserie, tiges de touches et axes : acier. Compas du coffret : aluminium. Laiton patiné.
  - Le coffret est en chêne foncé, avec une texture calculée qui se raccorde sur ses bords.
  - La plaque autour des lampes est noire, comme sur l'original.
  - Le modèle n'ayant pas de coordonnées de texture, les textures sont projetées en triplanaire.
- **Sons** (`godot/scripts/sound_fx.gd`, F8 pour couper) : 7 bruitages synthétisés au démarrage, sans fichier audio. Ils couvrent l'appui et le relâchement des touches, le cran des rotors (plus fort au double pas), la molette, les fiches et le couvercle.
- **Vue éclatée** (F6, `godot/scripts/exploded_view.gd`) : 18 groupes de sous-ensembles s'écartent les uns des autres, avec les câbles qui suivent le tableau. Au survol, le sous-ensemble s'éclaire et son nom s'affiche ; un clic ouvre sa fiche. La frappe est suspendue tant que la vue est éclatée.
- **Fiches d'information** (F7, `godot/scripts/info_sheets.gd` et `info_panel.gd`) : 13 fiches en français résumant l'article de wooddragon48, avec les 33 images de l'article, une légende et la source.
  - Les images, contenu tiers, ne sont pas versionnées : `tools/copy_info_images.sh` les copie de la page sauvegardée vers `godot/info/images/`. Depuis, elles sont remplacées par des rendus Blender (voir « Après l'étape 7 »).
- Options de démo : `--exploded`, `--info FICHE`, `--mute`.

Tests : `test_interaction.gd` passe à 52 vérifications, toutes réussies. Elles couvrent les matériaux, les sons, F8, la vue éclatée (survol, surbrillance, clic vers la fiche, frappe suspendue puis rétablie), F7, et le retour en place. Les 30 tests de chiffrement passent toujours. Environ 35 images par seconde, vue normale ou éclatée.

Pas encore fait : la vue éclatée d'un sous-ensemble en ses pièces. Seuls le clavier, le tableau des lampes et le tableau de connexions ont leurs pièces séparées dans le modèle ; pour les autres, il faudrait étendre `--explode` à la construction.

## 7. Export Linux et web — ✅ validée

Deux scripts, qui s'appuient sur `godot/export_presets.cfg` et sur les modèles d'export de Godot 4.7.2 (déjà installés ici). Les résultats vont dans `build/`, ignoré par git.

- **`tools/export_linux.sh`** produit un exécutable unique, données intégrées : `build/linux/SimulateurEnigma.x86_64` (119 Mo). Il produit aussi l'archive `build/SimulateurEnigma-linux.tar.gz` (75 Mo). Avec `--run`, il lance l'exécutable à la fin.
- **`tools/export_web.sh`** produit `build/web/` (87 Mo : 40 Mo de moteur, 50 Mo de données). Avec `--serve [port]`, il sert la page sur `http://localhost:8060/`.
  - Variante sans threads : n'importe quel serveur statique convient, sans en-têtes particuliers. La page ne s'ouvre pas en `file://`.
  - Le navigateur utilise le moteur de rendu Compatibility (WebGL 2). Pour ce moteur, `main.gd` ajuste les ombres, qui produisaient des moirés sur la table, et baisse un peu l'éclairage.
- **`--sans-images`** (pour les deux scripts) exporte sans les 33 images de l'article Hackaday, à utiliser avant toute publication, car ce sont des contenus tiers. Les fiches restent lisibles et indiquent alors que les images sont absentes. Depuis que les images sont des rendus Blender, l'option sert seulement à alléger l'export.
- Les flèches des fiches (◀ ▶) sont remplacées par < > : la police embarquée, seule disponible dans le navigateur, ne contient pas ces symboles.

Vérifications :
- L'exécutable Linux exporté tourne, avec le modèle, les fiches, les câbles et la frappe.
- La page web a été testée dans Firefox, piloté par Marionette. Elle se charge en 5 s en local, et la frappe d'ENIGMA donne FQGAH W, comme sur ordinateur. F5 ne recharge pas la page ; F1, F6 et F7 arrivent bien au simulateur.
- Les 52 tests d'interaction et les 30 tests de chiffrement passent.
- Le moteur Compatibility tourne à environ 40 images par seconde sur l'Intel HD 630.

## Après l'étape 7

Ajouts faits après la fin du plan, à la demande :

- **Images des fiches rendues avec Blender** : `tools/build_renders.sh` remplace les 33 images de l'article Hackaday par des rendus Blender 5.2 du modèle FreeCAD, un par vue de l'article (environ 16 minutes pour les 33). Les recettes sont dans `tools/renders/recipes.py` : pièces gardées ou masquées, cadrage, vue éclatée, transparence, couleurs imposées, angle de vue. Les arêtes des faces sont tracées comme dans FreeCAD (Freestyle, en seconde passe). `tools/copy_info_images.sh` est retiré.
- **Site de présentation** dans `website/` : une page en français avec une Enigma I jouable directement dans la page (`website/enigma.js`, testée sur le message Barbarossa), les captures, une galerie de rendus Blender, le principe du chiffrement, la chaîne technique et les crédits. `website/build.sh` y copie les images et la version navigateur (`website/jouer/`).
- **Confirmation de fermeture** : la croix de la fenêtre demande « Quitter le simulateur Enigma ? » avant de quitter.

- **Volet des rotors** (F9) : le volet du couvercle qui recouvre les molettes, avec ses trois fenêtres, est séparé du couvercle à la conversion. Il pivote sur sa propre charnière, côté arrière, et suit le couvercle quand F5 le ferme. Le modèle CAO l'enregistre relevé ; fermé, son bord avant vient sous les deux loquets à ressort. Option de démo : `--cover-closed`.

- **Chiffrement étendu** (améliorations 2 à 7) :
  - **M4** : 4e rotor fin Beta ou Gamma (réglable, il ne tourne pas) et réflecteurs B mince et C mince. Le 4e rotor n'a pas de modèle 3D : il apparaît dans les réglages et dans l'affichage en haut à droite.
  - **Rotors VI, VII et VIII**, à deux encoches (Z et M), et **réflecteur A** (1930).
  - **Réflecteur D corrigé** : les feuilles de clés allemandes notent ce réflecteur sans J ni Y, dans un autre ordre ; la paire fixe est B–O dans l'alphabet du courant. Le câblage se saisit désormais en notation allemande, et il est validé par un message réel de la Luftwaffe (11 mars 1945), déchiffré par Ostwald et Weierud (Cryptologia, 2016).
  - **Uhr** : 40 positions, 10 fiches (1re lettre en fiche rouge, 2e en noire). Câblage du disque cohérent avec les faits publiés par Crypto Museum : position 00 = fiches ordinaires, réciproque toutes les 4 positions, exemple de la position 03.
  - **Messages historiques** (onglet « Messages » du panneau F1) : Barbarossa 1941, manuel de 1930, U-264 1942 (M4) et Luftwaffe 1945 (réflecteur D). Un clic règle la machine, un autre tape le message chiffré sur la machine 3D ; le ruban affiche le texte clair.
  - **Carnet de clés** (onglet « Carnet de clés ») : un mois au format d'époque (Walzenlage, Ringstellung, Steckerverbindungen, Kenngruppen), reproductible (graine = année et mois), appliqué d'un double-clic, copiable dans le presse-papiers.
  - `--settings` accepte les clés `greek`, `greek_ring`, `greek_position`, `uhr`, `uhr_position` et les réflecteurs `A`, `B mince`, `C mince`.

- **Manipulations dans la 3D** (améliorations 8 à 14) : rotors sortis pour régler leur bague, rotors échangés par glisser-déposer, câbles par glisser-déposer, câblage du réflecteur D sur sa face, manette d'alimentation et lampes d'essai, coffret animé (F10, ouverture au lancement), lampes progressives. Le modèle est reconstruit avec plus de sous-ensembles détaillés : rotors (bague à lettres séparée), réflecteur, manette, coffret. Corrigé au passage : la touche K allumait aussi la lampe d'essai voisine.

Tests : 108 vérifications d'interaction et 70 de chiffrement, toutes réussies.
