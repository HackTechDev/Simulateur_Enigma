# Étapes du simulateur Enigma 3D

Chaque étape est validée par l'utilisateur avant de passer à la suivante.

Légende : ✅ validée · 🟡 terminée, en attente de validation · ⬜ à faire

| # | Étape | État |
|---|-------|------|
| 1 | Conversion CAO → glTF | ✅ validée |
| 2 | Projet Godot et machine statique | ✅ validée |
| 3 | Logique de chiffrement | ⬜ |
| 4 | Interaction : touches, rotors, lampes | ⬜ |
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

## 3. Logique de chiffrement — ⬜

En GDScript, indépendante de la 3D :

- rotors I à V avec leur câblage historique, bagues (Ringstellung) et positions de départ ;
- avancement des rotors, y compris le double pas du rotor du milieu ;
- tableau de connexions ;
- réflecteur UKW-D programmable, comme celui du modèle CAO, avec UKW-B en option.

Validation : des tests automatiques sur des messages de référence connus.

## 4. Interaction : touches, rotors, lampes — ⬜

- On tape au clavier physique ou on clique sur les touches 3D.
- La touche s'enfonce, les rotors tournent, et la lampe de la lettre chiffrée s'allume.

Validation : une courte démo.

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
