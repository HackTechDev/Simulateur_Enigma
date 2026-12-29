# Simulateur Enigma 3D

Simulateur 3D d'une machine Enigma, réalisé avec **Godot 4.7**. Il est basé sur l'article [« Simplified Enigma Replica »](https://hackaday.io/project/184288-simplified-enigma-replica) publié sur Hackaday.io par **wooddragon48**, concepteur d'une réplique imprimable en 3D. Les modèles 3D proviennent de ses fichiers CAO, publiés sur GrabCAD : [3D Printable Enigma Machine](https://grabcad.com/library/3d-printable-enigma-machine-1).

Le modèle représente une Enigma à 3 rotors, équipée du réflecteur programmable « D ».

L'avancement est détaillé dans [ETAPES.md](ETAPES.md), les fonctionnalités dans [FEATURES.md](FEATURES.md).

## Aperçu

![La machine dans son coffret en bois, câbles branchés](docs/captures/coffret.jpg)

| | |
|---|---|
| ![Couvercle fermé : la lampe de la lettre chiffrée s'allume derrière sa fenêtre](docs/captures/lampe.jpg) | ![Tableau de connexions : dix câbles branchés en cliquant sur les douilles](docs/captures/tableau-connexions.jpg) |
| Couvercle fermé (F5) : la lampe de la lettre chiffrée s'allume derrière sa fenêtre. | Tableau de connexions : un câble se branche en cliquant sur deux douilles. |
| ![Panneau de réglages et déchiffrement du message Barbarossa de 1941](docs/captures/reglages.jpg) | ![Vue éclatée des sous-ensembles](docs/captures/vue-eclatee.jpg) |
| Réglages (F1) : avec ceux de l'opération Barbarossa (1941), EDPUD NRGYS se déchiffre en AUFKL X ABTE… | Vue éclatée (F6) : un clic sur un sous-ensemble ouvre sa fiche d'information. |

## Prérequis

- Linux, Python 3.14.
- Godot 4.7 (exécutable autonome, par exemple `Godot_v4.7.2-stable_linux.x86_64`).
- Blender 5.2, seulement pour produire les images des fiches d'information.
- Les sources CAO de la réplique, téléchargées depuis [GrabCAD](https://grabcad.com/library/3d-printable-enigma-machine-1) et placées à la racine : `FreeCad Files/` et `STEPs/`. Elles ne sont **pas** dans le dépôt git, car elles sont trop lourdes.

FreeCAD n'est pas nécessaire : la conversion passe par OpenCascade (`cadquery-ocp`).

## Installation

```bash
# Environnement Python de conversion (~1,3 Go)
python3 -m venv tools/.venv
tools/.venv/bin/pip install -r tools/requirements.txt

# Génère godot/models/enigma_full.glb depuis l'assemblage FreeCAD (~1 min, ~1 Go de RAM)
tools/build_models.sh

# Rend avec Blender les 33 images des fiches d'information (facultatif, ~15 min)
# Blender : variable BLENDER=/chemin/vers/blender
tools/build_renders.sh

# Importe le modèle et les images dans le projet Godot
godot --headless --path godot --import
```

## Lancer le simulateur

```bash
godot --path godot
```

Depuis l'éditeur Godot, désactivez l'intégration du jeu : onglet **Jeu**, menu en haut à droite, décocher « Embed Game on Next Play ». Sinon l'éditeur intercepte les touches de fonction du simulateur (F5 lance le projet, F9 met en pause…) et F5 ou F9 semblent ne marcher qu'au deuxième appui.

| Commande | Action |
|---|---|
| Lettres A–Z (clavier) | Taper : la touche s'enfonce, les rotors avancent, la lampe s'allume |
| Clic gauche sur une touche | Taper avec la souris |
| Molette sur un rotor | Tourner ce rotor d'un cran |
| Clic sur deux douilles du tableau de connexions | Brancher un câble entre ces deux lettres |
| Clic sur une douille câblée | Retirer le câble |
| Glisser d'une douille à une autre | Brancher un câble ; glisser une fiche branchée la déplace, lâchée dans le vide elle est retirée |
| Glisser un rotor le long de l'axe | Échanger deux rotors (couvercle ouvert) |
| Double-clic sur un rotor | Le sortir ; la molette tourne sa bague ; double-clic ou Échap pour le remettre |
| Double-clic sur le réflecteur | Le sortir ; le D se câble avec 12 cavaliers, les autres sont fermés |
| Clic ou molette sur la manette du couvercle | Alimentation : hell, dkl., aus, Sammler 4V |
| Lampe d'essai de droite (tenue) / de gauche (clic) | Test des lampes / test des câbles |
| Clic gauche + glisser ailleurs | Tourner autour de la machine |
| Clic droit + glisser | Déplacer la vue |
| Molette (ailleurs) | Zoom |
| F1 | Panneau de réglages en cinq onglets. Machine : rotors I–VIII, 4e rotor de la M4 (Beta, Gamma), bagues, positions, réflecteurs A, B, C, D, B mince et C mince, câblage D, fiches, Uhr ; « Copier le lien » donne une adresse qui rouvre la même configuration (version web : `#rotors=II-IV-V&rings=BUL&plugs=AV-BS`). Messages : messages historiques à déchiffrer en un clic. Carnet de clés : un mois de clés d'époque, applicables d'un double-clic, ou un carnet commun tiré d'un mot de passe. Texte : chiffrer un texte collé d'un coup, copier ou enregistrer le ruban en `.txt`, ou le mettre sur un formulaire d'époque à imprimer (PNG), ou l'envoyer par un lien. Morse : écouter le texte chiffré, s'exercer à le recevoir |
| F2 | Afficher ou masquer le coffret en bois |
| F3 | Recentrer la vue |
| F4 | Remettre les rotors sur AAA et effacer le ruban |
| F5 | Fermer ou ouvrir le couvercle (fermé, la lampe s'allume derrière sa lettre) |
| F6 | Vue éclatée : survoler un sous-ensemble pour son nom, cliquer pour sa fiche et écarter ses pièces (second clic : les rassembler) |
| F7 | Fiches d'information (texte résumé de l'article Hackaday, images rendues avec Blender) |
| F8 | Couper ou rétablir le son |
| F9 | Fermer ou ouvrir le volet des rotors (sur le couvercle, au-dessus des molettes) |
| F10 | Fermer ou ouvrir le coffret (couvercle et porte avant) ; il s'ouvre seul au lancement, puis les câbles se branchent un par un (une touche ou un clic termine) |
| F11 | Tourner la manette d'alimentation |
| Échap | Remettre en place le rotor ou le réflecteur sorti |
| F12 | Trajet du courant de la dernière lettre, étage par étage, et fil lumineux dans la machine |
| Flèches droite et gauche | Trajet affiché : mener le signal à l'étage suivant ou précédent ; maintenues, le faire défiler |
| Ctrl+M | Vue en coupe du mécanisme : basculeur, cliquets et crantage vus de l'arrière, au ralenti (Ctrl+M ou Échap pour revenir) |
| Ctrl+E | Ralenti : la prochaine lettre est suivie de la touche à la lampe (Échap pour abréger) |
| Ctrl+P | Préférences : volume et sons, taille du texte, contraste du ruban, qualité graphique, fil du courant, ouverture au lancement |
| Ctrl+D | Didacticiel en six chapitres : chiffrer une phrase, déchiffrer un message, double pas, réflecteur D, Uhr, procédure d'avant mai 1940 |
| Ctrl+O | Mode opérateur : une journée de 1941, deux messages à déchiffrer et un à envoyer, en réglant tout soi-même |
| Ctrl+A | Afficher ou masquer l'aide des commandes (en haut à gauche, masquée au lancement) |
| Ctrl+V / Ctrl+C | Chiffrer d'un coup le texte copié, ou ouvrir le lien copié (réglages ou message) / copier le ruban (avec ses réglages de départ) |
| Croix de la fenêtre ou Ctrl+Q | Demande confirmation avant de quitter |

Faire une capture d'écran ou une vidéo de démonstration sans interaction :

```bash
godot --path godot -- --hide-box --view 20,-30,0.6 --screenshot capture.png
godot --path godot -- --hide-box --lid-closed --type BONJOUR --screenshot lampe.png
godot --path godot -- --settings "rotors=II IV V;rings=BUL;positions=BLA;plugboard=AV BS CG" --show-settings --screenshot reglages.png
godot --path godot --write-movie demo.avi --fixed-fps 25 -- --hide-box --type BONJOUR --quit-when-done
```

## Déchiffrer avec des réglages connus

Cliquez sur **Déchiffrer** en haut à droite. Les réglages actuels sont préremplis. Pour relire un message déjà tapé, choisissez **Charger le ruban et ses réglages de départ**. Pour un autre message, collez sa ligne de réglages ou son lien, puis saisissez le texte chiffré dans le champ dédié.

Par exemple, avec `rotors=I-II-III&rings=AAA&positions=AAA&reflector=B`, le message `BDZGO` donne `AAAAA`. Cliquez sur **Déchiffrer**, puis sur **Copier le résultat**. La machine 3D et son ruban restent inchangés.

## Musée Bombe

Depuis la scène principale, cliquez sur **Musée Bombe**, puis sur **Salle 1940**. Cette salle évoque Bletchley Park. La géométrie, les mouvements, les câbles et les documents sont des illustrations pédagogiques. Le musée utilise les réglages publiés des quatre messages du simulateur.

![Salle du musée avec la maquette de la Bombe, le fichier et le bureau](docs/captures/musee-bombe.jpg)

- **Visite filmée** lance un parcours de caméra de 24 secondes calculé en temps réel. Glissez pour reprendre la main, utilisez la molette pour zoomer et cliquez sur une pièce pour lire sa fiche. **Vue éclatée** sépare les trois ensembles.
- **Visite guidée** propose six chapitres avec des quiz. Les réponses sont conservées pendant la visite.
- **Archives** ouvre les dossiers, également accessibles en cliquant sur le meuble à gauche. Choisissez un dossier, puis **Rejouer la transmission**. Le téléimprimeur affiche le texte et indique à la fin si celui-ci correspond à la transcription.
- **Frise** ouvre neuf fiches illustrées de 1932 à 1945. Choisissez une année, puis **Source** pour consulter la référence historique.
- **Comparer** repère les pièces de la Bombe et d’Enigma I dans les deux vues. Le tableau indique les dimensions historiques et signale les valeurs arrondies par le signe ≈.
- **Côte à côte** affiche la machine Enigma de la scène principale. Dans un dossier, **Appliquer ces réglages à Enigma** remplace les réglages en conservant le ruban. La simple consultation ne change rien à Enigma.
- **Son** commande les bruitages locaux. **Échap** quitte le plein écran ou ferme le musée.

Les chapitres s’appuient sur les notices du National Museum of Computing consacrées à [la Bombe](https://www.tnmoc.org/bombe), aux [travaux polonais](https://www.tnmoc.org/news-releases/2018/9/24/job-up-bombe-finds-enigma-key-again) et aux [témoignages des opératrices](https://www.tnmoc.org/news-releases/2018/6/25/crowdfunded-bombe-gallery-opened). La disposition des tambours suit la [description du Rutherford Journal](https://museum.cs.auckland.ac.nz/rutherfordjournal/article030108.html). Pour le contexte naval, voir [Ultra and the Campaign Against U-boats](https://www.history.navy.mil/content/history/nhhc/research/library/online-reading-room/title-list-alphabetically/u/current-doctrine-submarines-usf-25-a.html).

### Visite libre et préférences

Cliquez sur **Marcher** pour entrer dans la salle. Utilisez **ZQSD** ou les **flèches** pour vous déplacer, puis maintenez le bouton gauche de la souris en glissant pour regarder autour de vous. **Échap** rend la main à la caméra orbitale. La maquette centrale reste interactive. Les deux répliques latérales sont fixes.

![La salle du musée de nuit, sous la pluie](docs/captures/musee-nuit.jpg)

- **Mobilier.** Chaque colonne de tiroirs ouvre un dossier différent. Cliquez à nouveau sur le tiroir pour le refermer. Au fond de la salle, derrière le point de départ, cliquez sur les portes de l’armoire.
- **Objets.** Cliquez sur le téléphone, la radio, le calendrier ou la carte, ou utilisez le bouton **Objets**. Choisissez une année entre 1940 et 1945 pour consulter le calendrier ou écouter le bulletin correspondant. Chaque bulletin est accompagné de sa transcription.
- **Préférences.** Réglez l’éclairage de nuit, la pluie, les ombres, les gravures et les mouvements. La réduction des mouvements désactive la visite filmée et les vibrations, rend les transitions de l’atelier instantanées et fige la pluie. Les curseurs de volume règlent séparément le moteur, les commandes, le téléimprimeur, la salle et la radio. Le son général du simulateur doit être actif à l’ouverture.
- **Reprise.** Le musée conserve ses réglages et sa progression dans `user://museum.cfg`. Dans **Préférences**, reprenez le dernier chapitre ou dossier, ou choisissez **Recommencer la visite** pour réinitialiser la progression sans effacer la session Enigma. La marche reprend au dernier emplacement en cliquant sur **Marcher**. L’option `--fresh` désactive le chargement et l’enregistrement du profil du musée.

Les six bulletins sont des reconstitutions originales lues par eSpeak NG en français. Leur chronologie s’appuie sur les [repères historiques de l’USHMM](https://encyclopedia.ushmm.org/content/en/article/world-war-ii-key-dates). Le littoral de la carte provient de [Natural Earth, données du domaine public](https://www.naturalearthdata.com/about/terms-of-use/). La carte ne représente pas les frontières de guerre.

### Atelier mécanique

Ouvrez **Musée Bombe → Mécanicien**. Les trois boutons **Volet** ouvrent les compartiments de droite. Lancez **Démonstration** pour observer les engrenages décoratifs, le démarrage et le freinage des tambours.

![Tambour 054 retiré, emplacement repéré et détail des gravures](docs/captures/atelier-bombe.jpg)

- En vue de face, glissez un tambour vers le bas. Une seule pièce se retire à la fois. Dans le volet d’examen, glissez pour voir le dos de la pièce et utilisez la molette pour agrandir les gravures.
- Ramenez la pièce sur le cercle doré ou cliquez sur **Replacer le tambour**.
- **Suivant** et **Retour** parcourent les quatre étapes du démontage. **Remonter** réassemble la maquette à tout moment.
- **Maintenance fictive** propose trois anomalies visuelles. Choisissez la pièce concernée pour lire l’explication, puis **Autre exercice** pour continuer.

Consultez les [fonctionnalités du musée](FEATURES_BOMB.md) et la [feuille de route des prochaines améliorations](IMPROVEMENTS_BOMB.md).

## Tests

```bash
godot --headless --path godot --script res://tests/test_enigma.gd     # chiffrement (88 tests)
godot --path godot --script res://tests/test_interaction.gd           # souris et clavier (227 tests, affichage requis)
godot --path godot --script res://tests/test_features.gd              # préférences, mode opérateur, déchiffrement (143 tests, affichage requis)
godot --headless --path godot --script res://tests/test_museum.gd    # maquette, commandes, visite, dossiers
godot --path godot --script res://tests/test_museum_ui.gd            # intégration du musée (affichage requis)
node tools/test_website.js                                              # démo du site (4 tests)
```

## Export

Les modèles d'export de Godot 4.7.2 doivent être installés : Éditeur → Gérer les modèles d'export. Les scripts trouvent Godot via la variable `GODOT`, sinon via `godot` dans le `PATH`.

```bash
tools/export_linux.sh            # build/linux/SimulateurEnigma.x86_64 (un seul fichier) + build/SimulateurEnigma-linux.tar.gz
tools/export_linux.sh --run      # … puis le lance
tools/export_web.sh              # build/web/ : à déposer sur n'importe quel serveur statique
tools/export_web.sh --serve      # … puis le sert sur http://localhost:8060/
tools/export_web.sh --sans-images   # sans les images des fiches (export plus léger)
```

La version web utilise WebGL 2 et ne s'ouvre pas en `file://`. Elle n'a pas besoin des en-têtes COOP/COEP, car elle est exportée sans threads. Les options de ligne de commande (`--type`, `--screenshot`…) n'existent que dans la version Linux.

Les images des fiches sont des rendus Blender du modèle CAO, produits par `tools/build_renders.sh` ; l'export les inclut si elles ont été générées. Les recettes de rendu (pièces, cadrage, vues éclatées, transparence, arêtes) sont dans `tools/renders/recipes.py`.

## Site web

`website/` contient une page de présentation du projet, en français : une Enigma I jouable directement dans la page, les captures, une galerie de rendus Blender, le principe du chiffrement et les crédits. Elle n'utilise aucune bibliothèque.

```bash
tools/build_website.sh      # tout : tests de la page, exports web et Linux, copie, SHA256SUMS (--sans-export, --sans-images, --serve)
website/build.sh            # copie les captures, les rendus et la version navigateur (build/web) dans website/
website/build.sh --serve    # … puis sert le site sur http://localhost:8070/
```

Le lien « Version 3D dans le navigateur » pointe vers `website/jouer/`, copié depuis `build/web/` : lancer `tools/export_web.sh` avant pour l'avoir. De même, « Version Linux » télécharge `website/telecharger/SimulateurEnigma-linux.tar.gz`, copié depuis `build/` après `tools/export_linux.sh`.

## Organisation

```
godot/            Projet Godot (scènes, scripts ; models/*.glb est généré)
tools/
  fcstd2glb.py    Conversion .FCStd → .glb (formes, couleurs, --explode)
  build_models.sh Génère le modèle utilisé par le simulateur
  build_renders.sh Rend avec Blender les images des fiches (recettes dans renders/)
  export_linux.sh Export Linux (exécutable unique et archive)
  export_web.sh   Export web (WebGL 2), avec un serveur local en option
  renders/        Recettes et script Blender des images des fiches
  step2glb.py     Conversion STEP → .glb (fonctionne, mais très lente)
  preview/        Mini-projet Godot qui rend un .glb en image
website/          Site de présentation (page, styles, démo Enigma en JavaScript)
ETAPES.md         Plan du projet et avancement
FEATURES.md       Liste des fonctionnalités
IMPROVEMENTS.md   Améliorations restant possibles, numérotées
CLAUDE.md         Notes techniques pour Claude Code
docs/captures/    Captures d'écran du README
```

Non suivis par git : les sources CAO, la page Hackaday sauvegardée, `tools/.venv/`, le cache `.godot/`, les `.glb` générés, les images rendues dans `godot/info/images/`, les exports dans `build/`, et ce que `website/build.sh` copie dans `website/`.

## Performances

Le projet est réglé pour un GPU intégré (Intel HD 630), avec lequel il tourne à environ 40 images par seconde. Réglages : moteur de rendu Mobile, ombres 2048, FXAA, maillage à 0,25 mm. Sur une carte plus puissante, on peut passer au moteur Forward+ et affiner le maillage avec `tools/build_models.sh --deflection 0.1 --angle 0.5`.

## Crédits

- Conception mécanique et fichiers CAO de la réplique : **wooddragon48**.
  - Article de référence : [Simplified Enigma Replica](https://hackaday.io/project/184288-simplified-enigma-replica) (Hackaday.io). Les fiches d'information du simulateur en résument le contenu.
  - Modèles 3D : [3D Printable Enigma Machine](https://grabcad.com/library/3d-printable-enigma-machine-1) (GrabCAD).
- La machine Enigma originale : Arthur Scherbius, Chiffriermaschinen AG (années 1920–1940).
