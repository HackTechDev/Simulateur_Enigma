# Simulateur Enigma 3D

Simulateur 3D d'une machine Enigma, réalisé avec **Godot 4.7**. Il s'appuie sur les fichiers CAO de la réplique imprimable en 3D « Simplified Enigma Replica », conçue par **wooddragon48** et publiée sur GrabCAD et Hackaday.io.

Le modèle représente une Enigma à 3 rotors, équipée du réflecteur programmable « D ».

L'avancement est détaillé dans [ETAPES.md](ETAPES.md).

## Prérequis

- Linux, Python 3.14.
- Godot 4.7 (exécutable autonome, par exemple `Godot_v4.7.2-stable_linux.x86_64`).
- Les sources CAO de la réplique, téléchargées depuis GrabCAD et placées à la racine : `FreeCad Files/` et `STEPs/`. Elles ne sont **pas** dans le dépôt git, car elles sont trop lourdes.

FreeCAD n'est pas nécessaire : la conversion passe par OpenCascade (`cadquery-ocp`).

## Installation

```bash
# Environnement Python de conversion (~1,3 Go)
python3 -m venv tools/.venv
tools/.venv/bin/pip install -r tools/requirements.txt

# Génère godot/models/enigma_full.glb depuis l'assemblage FreeCAD (~1 min, ~1 Go de RAM)
tools/build_models.sh

# Copie les 33 images de la page Hackaday sauvegardée, pour les fiches d'information (facultatif)
tools/copy_info_images.sh

# Importe le modèle et les images dans le projet Godot
godot --headless --path godot --import
```

## Lancer le simulateur

```bash
godot --path godot
```

| Commande | Action |
|---|---|
| Lettres A–Z (clavier) | Taper : la touche s'enfonce, les rotors avancent, la lampe s'allume |
| Clic gauche sur une touche | Taper avec la souris |
| Molette sur un rotor | Tourner ce rotor d'un cran |
| Clic sur deux douilles du tableau de connexions | Brancher un câble entre ces deux lettres |
| Clic sur une douille câblée | Retirer le câble |
| Clic gauche + glisser ailleurs | Tourner autour de la machine |
| Clic droit + glisser | Déplacer la vue |
| Molette (ailleurs) | Zoom |
| F1 | Panneau de réglages : rotors, bagues, positions, réflecteur B/C/D, câblage D, fiches |
| F2 | Afficher ou masquer le coffret en bois |
| F3 | Recentrer la vue |
| F4 | Remettre les rotors sur AAA et effacer le ruban |
| F5 | Fermer ou ouvrir le couvercle (fermé, la lampe s'allume derrière sa lettre) |
| F6 | Vue éclatée : survoler un sous-ensemble pour son nom, cliquer pour sa fiche |
| F7 | Fiches d'information (texte et images de l'article Hackaday) |
| F8 | Couper ou rétablir le son |

Faire une capture d'écran ou une vidéo de démonstration sans interaction :

```bash
godot --path godot -- --hide-box --view 20,-30,0.6 --screenshot capture.png
godot --path godot -- --hide-box --lid-closed --type BONJOUR --screenshot lampe.png
godot --path godot -- --settings "rotors=II IV V;rings=BUL;positions=BLA;plugboard=AV BS CG" --show-settings --screenshot reglages.png
godot --path godot --write-movie demo.avi --fixed-fps 25 -- --hide-box --type BONJOUR --quit-when-done
```

## Tests

```bash
godot --headless --path godot --script res://tests/test_enigma.gd     # chiffrement (30 tests)
godot --path godot --script res://tests/test_interaction.gd           # souris et clavier (52 tests, affichage requis)
```

## Organisation

```
godot/            Projet Godot (scènes, scripts ; models/*.glb est généré)
tools/
  fcstd2glb.py    Conversion .FCStd → .glb (formes, couleurs, --explode)
  build_models.sh Génère le modèle utilisé par le simulateur
  copy_info_images.sh Copie les images de la page Hackaday pour les fiches
  step2glb.py     Conversion STEP → .glb (fonctionne, mais très lente)
  preview/        Mini-projet Godot qui rend un .glb en image
ETAPES.md         Plan du projet et avancement
CLAUDE.md         Notes techniques pour Claude Code
```

Non suivis par git : les sources CAO, la page Hackaday sauvegardée, `tools/.venv/`, le cache `.godot/`, les `.glb` générés et les images copiées dans `godot/info/images/`.

## Performances

Le projet est réglé pour un GPU intégré (Intel HD 630), avec lequel il tourne à environ 40 images par seconde. Réglages : moteur de rendu Mobile, ombres 2048, FXAA, maillage à 0,25 mm. Sur une carte plus puissante, on peut passer au moteur Forward+ et affiner le maillage avec `tools/build_models.sh --deflection 0.1 --angle 0.5`.

## Crédits

- Conception mécanique et fichiers CAO de la réplique : **wooddragon48**. Voir le projet « Simplified Enigma Replica » sur Hackaday.io et les fichiers sur GrabCAD.
- La machine Enigma originale : Arthur Scherbius, Chiffriermaschinen AG (années 1920–1940).
