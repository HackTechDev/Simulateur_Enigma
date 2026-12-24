# Fonctionnalités

Ce que fait le simulateur aujourd'hui. Les commandes sont détaillées dans le [README](README.md), les pistes encore ouvertes dans [IMPROVEMENTS.md](IMPROVEMENTS.md).

## Chiffrement

- **Enigma I** : rotors I à VIII (VI, VII et VIII à deux encoches), réflecteurs A, B et C, bagues, positions de départ, double pas du rotor du milieu, tableau de connexions jusqu'à 13 câbles.
- **M4 de la Kriegsmarine** : 4e rotor fin Beta ou Gamma, fixe pendant la frappe, avec les réflecteurs B mince et C mince. La réplique n'ayant pas de 4e rotor, il n'apparaît que dans les réglages et l'affichage.
- **Réflecteur D programmable** : 12 paires saisies en notation allemande (sans J ni Y), paire fixe B–O. Vérifié sur un message de la Luftwaffe du 11 mars 1945.
- **Uhr** : 40 positions, 10 fiches dans l'ordre rouge/noire. Câblage reconstitué d'après les faits publiés par Crypto Museum.
- **Messages historiques** : Barbarossa 1941, manuel de 1930, U-264 1942 (M4), Luftwaffe 1945 (réflecteur D). Un clic règle la machine, un autre tape le message chiffré.
- **Panneau de réglages** (F1) en cinq onglets : Machine (rotors, bagues, positions, réflecteur, fiches), Messages, Carnet de clés, Texte, Morse. Une configuration incohérente est refusée avec un message, sans rien changer. Une section repliable « Accessoires et variantes » regroupe l'Uhr, le 4e rotor de la M4 et le câblage du réflecteur D ; repliée, elle nomme ceux qui sont actifs.
- **Carnet de clés** : un mois de clés d'époque, reproductible, avec les Kenngruppen ; un jour s'applique d'un double-clic, le carnet se copie. Un **carnet commun**, tiré d'un mot de passe, donne les mêmes clés à deux correspondants, avec un nouveau carnet chaque mois.

## Comprendre et utiliser

- **Didacticiel** (Ctrl+D) : un menu de six chapitres, faits d'étapes expliquées ; la caméra montre chaque pièce, une mauvaise frappe est annulée. À la fermeture, vos réglages, votre ruban et votre vue reviennent. Le menu marque les chapitres terminés et propose de reprendre un chapitre à l'étape où on l'a quitté, ou depuis le début, même après avoir relancé l'application.
  1. **Chiffrer une phrase** : réglage pas à pas avec la clé d'un vrai message de 1941, procédure d'indicateur de 1940–1945 (position de base WXC, clé de message BLA chiffrée en KCH, l'en-tête du vrai message), phrase au choix (« GUTEN TAG » par défaut), message transmis avec son Kenngruppe, puis vérification.
  2. **Déchiffrer un message reçu** : trouver la clé dans la feuille du mois grâce au Kenngruppe, retrouver la clé de message, lire le texte.
  3. **Le double pas** : quatre appuis, de ADU à BFY, qui montrent le rotor du milieu avancer deux fois de suite, puis les mêmes en vue en coupe, pour voir quels cliquets s'engagent.
  4. **Câbler le réflecteur D** : douze cavaliers à poser à la souris (une mauvaise paire est retirée), pour lire le début du message de 1945.
  5. **L'Uhr** : tourner le bouton et voir les échanges de lettres cesser d'être réciproques, puis chiffrer et déchiffrer.
  6. **Avant mai 1940** : la clé tapée deux fois (exemple du manuel de 1930, PKP JXI) et les cycles de Rejewski, calculés avec et sans câbles.
- **Mode opérateur** (Ctrl+O) : une journée de 1941 au poste radio. Deux messages à déchiffrer et un à chiffrer ; on cherche la clé du jour dans la feuille du mois, on règle la machine soi-même et on retrouve la clé de message. Le compte rendu, après chaque message, nomme les erreurs (rotor, bague, câbles, position, frappe), puis un bilan clôt la journée. Journées inventées, renouvelables ; vos réglages et votre ruban reviennent à la fermeture.
- **Mode pédagogique** (F12) : le trajet du courant de la dernière lettre, étage par étage (tableau de connexions, chaque rotor avec sa lettre en fenêtre, 4e rotor, réflecteur, retour), avec la lettre d'entrée et de sortie de chacun. Un fil lumineux le suit aussi dans la machine, atténué derrière les pièces, sur le parcours réel relevé dans la CAO : touche, levier et microrupteur, faisceaux de câbles, douilles et câble du tableau, disque d'entrée, broches et plots de chaque rotor, réflecteur (et son cavalier, pour le D) ; jaune à l'aller, rouge au retour jusqu'à la carte des lampes. Il se dessine depuis la touche à chaque lettre, plus lentement (7 s environ) dans les frappes guidées du didacticiel. Les flèches droite et gauche le mènent à l'étage suivant ou précédent, ou le font défiler si on les maintient ; le tableau marque l'étage où il se trouve ; le 4e rotor de la M4 et l'Uhr, sans modèle 3D, n'y ont pas d'arrêt.
- **Affichage des réglages** : en haut à droite, rotors, réflecteur, bagues, fiches, lettres des fenêtres et position de la manette, mis à jour à chaque changement, avec la dernière lettre allumée en grand.
- **Ruban** : texte tapé et chiffré, en groupes de cinq lettres comme les messages de l'époque ; F4 remet les rotors sur AAA et l'efface.
- **Texte chiffré d'un coup** : onglet « Texte » du panneau F1 ou Ctrl+V ; accents retirés, ponctuation ignorée. Le ruban se copie (Ctrl+C) ou s'enregistre en `.txt` avec les réglages de départ, qui permettent de le relire.
- **Morse** (onglet du panneau F1) : écouter le ruban chiffré tel qu'il partait par radio, de 5 à 20 mots par minute, la lettre en cours et ses signes affichés ; s'exercer à recevoir des groupes de cinq lettres à l'oreille, avec correction (une lettre oubliée ne décale pas la suite).
- **Formulaire de message** (F1, onglet Texte) : le texte chiffré sur un formulaire redessiné d'après l'imprimé allemand de 1934, en grille de groupes de cinq, avec l'en-tête des messages de 1941 (heure, nombre de lettres, position de base et clé de message chiffrée) ; champs à compléter, enregistrement en PNG au format A4, à imprimer.
- **Session conservée** : réglages (positions comprises), ruban, manette d'alimentation et son sont retrouvés au lancement suivant (`user://session.cfg` ; `--fresh` pour repartir de zéro).
- **Réglages partagés par lien** : une ligne comme `#rotors=II-IV-V&rings=BUL&plugs=AV-BS` dans l'adresse de la version web, ou `--settings` sur ordinateur ; « Copier le lien » dans le panneau F1.
- **Préférences** (Ctrl+P) : volume, sons des touches et des rotors, taille du texte, ruban à contraste renforcé, qualité graphique (légère, normale, élevée), vitesse du fil du courant et ouverture au lancement (complète, rapide ou aucune) ; appliquées aussitôt et conservées d'un lancement à l'autre.
- **Message par lien** (F1, onglet Texte) : un lien porte les réglages et le texte chiffré ; ouvert dans la version web, ou collé par Ctrl+V sur ordinateur, il règle la machine et propose de taper le message. Il contient la clé : il sert à montrer, pas à garder un secret.
- **Aide des commandes** : affichée ou masquée par Ctrl+A (masquée au lancement, un rappel reste en haut à gauche).
- **Quitter** : la croix de la fenêtre ou Ctrl+Q demandent confirmation.

## La machine en 3D

- **Modèle tiré de la CAO** de la réplique de wooddragon48 : environ 2 millions de triangles, détaillé pièce par pièce (touches, lampes, rotors, réflecteur, tableau de connexions, interrupteur, boîte à piles, bâti, coffret).
- **Matériaux** : peinture noire givrée, acier, laiton, bois du coffret dont le veinage suit chaque planche, feutre, émail bleu de l'insigne.
- **Clavier** : touches qui s'enfoncent au clavier ou à la souris, rotors qui avancent, lampe de la lettre chiffrée qui s'allume et s'éteint progressivement.
- **Rotors** : molette pour les tourner ; glisser pour en échanger deux (le couvercle se relève, l'arbre sort) ; double-clic pour en sortir un et tourner sa bague, encoche comprise.
- **Tableau de connexions** : câbles branchés par deux clics ou par glisser-déposer, fiches déplacées ou retirées. Les câbles pendent sous le tableau et reposent sur la porte avant rabattue.
- **Réflecteur** : sorti d'un double-clic. Le D montre ses 24 douilles et se câble en posant 12 cavaliers ; les A, B et C (et les minces de la M4), au câblage fixe, sont fermés par un couvercle et marqués de leur lettre. Le modèle CAO n'a que le D : les autres sont dessinés dans son boîtier.
- **Basculeur et cliquets** : à chaque touche, le basculeur pivote et ses trois cliquets montent d'un cran ; un cliquet engagé pousse la dent de son rotor, les autres glissent sur la bague du rotor voisin jusqu'à ce que son encoche les laisse tomber (double pas compris). Les ressorts de rappel du basculeur s'étirent, et les galets de crantage passent d'un creux à l'autre des molettes.
- **Ralenti d'une touche** (Ctrl+E, puis une lettre) : la touche s'enfonce, les cliquets poussent les rotors, le courant traverse la machine, suivi par la caméra et nommé étage par étage, puis la lampe s'allume. Échap abrège.
- **Encoches des bagues** : chaque bague porte l'encoche de son rotor, à la bonne lettre, et les rotors VI à VIII en ont deux ; c'est là que tombe le cliquet du rotor voisin.
- **Vue en coupe** (Ctrl+M) : la machine se dégage autour des rotors, vus de l'arrière ; molettes et bras de crantage translucides, cliquets engagés en jaune, avance ralentie. On y tape normalement ; Ctrl+M ou Échap rend la machine entière et la vue d'avant.
- **Couvercle** (F5) : fermé, la lampe s'allume derrière sa fenêtre ; **volet des rotors** (F9).
- **Alimentation** : manette du couvercle (hell, dkl., aus, Sammler 4V, F11) ; en position « dkl. » les lampes sont atténuées, sur « aus » les rotors avancent mais rien ne s'allume. Lampes d'essai pour tester toutes les lampes et chaque câble.
- **Branchement animé des câbles** : quand on applique un message historique ou un jour du carnet de clés, le panneau s'efface, la vue passe devant le tableau, les anciens câbles se débranchent et les nouveaux se branchent un par un, avec la liste des fiches ; ceux qui ne changent pas restent en place. Le panneau et la vue reviennent ensuite. L'étape du tableau de connexions du didacticiel (chapitre 1) fait de même. Une touche ou un clic termine tout de suite.
- **Coffret en bois** (F10) : couvercle à compas articulés et porte avant animés, ouverture au lancement. Les câbles du tableau se branchent ensuite un par un, avec la liste des fiches à côté (paire en cours en jaune) ; une touche ou un clic termine tout de suite. À la fermeture, les câbles se débranchent, puis le volet des rotors et le couvercle de la machine se ferment avant la porte ; notice « Zur Beachtung! » lisible dans le couvercle (texte reconstitué) ; coffret masquable (F2).
- **Vue éclatée** (F6) : les sous-ensembles s'écartent, se nomment au survol et ouvrent leur fiche au clic ; un clic écarte aussi leurs pièces.
- **Fiches d'information** (F7) : 13 fiches en français d'après l'article Hackaday, illustrées de 33 rendus Blender du modèle CAO.
- **Sons** synthétisés (touches, rotors, fiches), coupables (F8).
- **Caméra** : rotation, déplacement, zoom, recentrage (F3).
- **Niveaux de détail** : petites pièces sans ombre et masquées de loin, pièces internes masquées hors vue éclatée.

## Version web et exports

- **Linux** : un exécutable autonome (`tools/export_linux.sh`).
- **Navigateur** : WebGL 2, sans en-têtes particuliers (`tools/export_web.sh`), avec une page de chargement aux couleurs du projet, ses crédits et ses liens.
- **Site de présentation** (`website/`) : Enigma I jouable dans la page, captures, rendus, principe du chiffrement.

## Outils

- **Conversion CAO** : `tools/build_models.sh` lit directement les fichiers FreeCAD (sans FreeCAD) et produit le modèle glTF, coordonnées de texture comprises.
- **Rendus Blender** des fiches, avec les arêtes de la CAO (`tools/build_renders.sh`).
- **Captures et vidéos** en ligne de commande : `--screenshot`, `--type`, `--view`, `--settings`, `--trace`, `--tutorial`, `--chapter`, `--help-shown`, `--fresh`, `--full-detail`, `--write-movie`… (liste en tête de `godot/scripts/main.gd`).
- **Tests** : chiffrement (`tests/test_enigma.gd`, 88 tests) et interaction à la souris et au clavier (`tests/test_interaction.gd`, 227 tests ; `tests/test_features.gd`, 132 tests), et démo du site (`tools/test_website.js`, 4 tests).
