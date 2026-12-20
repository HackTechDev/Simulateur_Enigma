# Étapes du simulateur Enigma 3D

Chaque étape est validée par l'utilisateur avant de passer à la suivante.

Légende : ✅ validée · 🟡 terminée, en attente de validation · ⬜ à faire

| # | Étape | État |
|---|-------|------|
| 1 | Conversion CAO → glTF | ✅ validée |
| 2 | Projet Godot et machine statique | ✅ validée |
| 3 | Logique de chiffrement | ✅ validée |
| 4 | Interaction : touches, rotors, lampes | ✅ validée |
| 5 | Réglages dans la 3D | ⬜ |
| 6 | Finitions | ⬜ |
| 7 | Export | ⬜ |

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
- réflecteurs B et C, et réflecteur D programmable : 12 paires au choix plus la paire fixe J–Y (notation de Bletchley).
- Les saisies invalides (lettre en double, paire avec J ou Y pour le réflecteur D…) sont refusées avec un message en français, sans modifier le réglage en cours.
- Signaux `letter_encoded` et `positions_changed`, prévus pour piloter la 3D à l'étape 4.

Tests : `godot/tests/test_enigma.gd`, 30 vérifications, toutes réussies :

- vecteur classique AAAAA → BDZGO ;
- double pas ADU → ADV, AEW, BFX ;
- déchiffrement complet du message Barbarossa de 1941 ;
- réciprocité et absence d'auto-chiffrement, sur des réglages aléatoires, avec les réflecteurs B, C et D ;
- validation des saisies et signaux.

Contrôle : casser volontairement le double pas ou les bagues fait bien échouer les tests correspondants.

Limite : aucun message de référence publié avec le réflecteur D n'a été trouvé. Ce réflecteur est vérifié par ses propriétés (réciprocité, paire fixe J–Y, pas d'auto-chiffrement), pas par un message historique.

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

Prévu pour l'étape 5 : la vraie machine se lit couvercle fermé, les lampes apparaissant derrière des lettres. Dans le modèle, ce couvercle est ouvert ; pour l'instant, la lettre allumée s'affiche aussi en grand à l'écran.

## 5. Réglages dans la 3D — ⬜

- Choisir et ordonner les rotors.
- Régler les bagues avec les molettes.
- Brancher les câbles du tableau de connexions.
- Câbler le réflecteur D.
- Ouvrir et fermer le couvercle.

## 6. Finitions — ⬜

- Matériaux : noir, laiton, aluminium, bois du coffret.
- Sons.
- Vue éclatée de chaque sous-ensemble.
- Fiches d'information tirées de la page Hackaday, avec ses 33 images.

## 7. Export — ⬜

Un exécutable Linux autonome.
