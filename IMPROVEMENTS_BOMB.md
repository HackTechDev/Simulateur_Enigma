# Améliorations possibles du Musée Bombe

Les pistes 19 à 38 restent à réaliser. Les pistes 1 à 18 figurent dans [les fonctionnalités du musée](FEATURES_BOMB.md).

Comme dans [IMPROVEMENTS.md](IMPROVEMENTS.md), chaque piste conserve son numéro pour faciliter le suivi dans les commits. Les versions, les priorités et les estimations d’effort sont indicatives.

## Feuille de route proposée

| Version | Objectif | Pistes | Priorité |
|---|---|---|---|
| 2.5 | Carrière, chronologie et comparaison des machines | 19 à 24 | Haute |
| 2.6 | Mode cinématique et export | 25 à 28 | Haute |
| 2.7 | Traductions, accessibilité et performances Web | 29 à 34 | Moyenne |
| 3.0 | Galerie des machines historiques | 35 à 38 | Haute |

## 2.5 — Carrière et médiation historique

19. **Carrière scénarisée** (gros). Incarner un membre du personnel de Bletchley Park au fil des sept missions ci-dessous. Utiliser les champs du profil du musée prévus pour les missions et les distinctions.
20. **Évaluation** (moyen). Donner un retour après chaque mission, attribuer des distinctions et permettre de rejouer une mission sans perdre les étapes validées.
21. **Frise interactive** (moyen). Ouvrir une fiche illustrée depuis chaque date. Documenter les sources et vérifier les dates avant publication.
22. **Caméras comparatives** (moyen). En vue côte à côte, proposer des caméras indépendantes ou synchronisées et une option d’affichage à la même échelle.
23. **Composants et dimensions** (moyen). Mettre en évidence les pièces comparables et présenter les dimensions, matériaux et caractéristiques mécaniques et électriques dans un tableau. Indiquer les mesures estimées.
24. **Visite comparative** (moyen). Enchaîner des gros plans commentés sur les deux répliques. Laisser le visiteur suspendre l’animation et examiner chaque élément.

### Parcours des missions

| Mission | Objectif |
|---|---|
| 01 — Recrutement | Repérer les installations et les postes de travail. |
| 02 — Formation | Identifier les composants de la réplique. |
| 03 — Prise de service | Préparer le poste à partir d’une liste de contrôle. |
| 04 — Maintenance | Repérer une panne mécanique simulée. |
| 05 — Archives | Consulter un message historique et sa notice. |
| 06 — Transmission | Rejouer une transmission documentée avec ses réglages connus. |
| 07 — Fin de service | Rédiger un rapport à partir des événements de la mission. |

### Repères proposés pour la frise

| Année | Thème de la fiche |
|---|---|
| 1932 | Travaux des mathématiciens polonais |
| 1938 | Bomba polonaise |
| 1939 | Partage des travaux polonais avec les Alliés |
| 1940 | Mise en service de la première Bombe britannique |
| 1941 | Développement des installations |
| 1942 | Enigma M4 |
| 1943 | Bombes américaines |
| 1944 | Débarquement en Normandie |
| 1945 | Fin de la Seconde Guerre mondiale |

## 2.6 — Mode cinématique

25. **Travellings et gros plans** (moyen). Enrichir la visite filmée avec des parcours sélectionnables autour du coffret et des plans rapprochés sur les pièces.
26. **Rendu argentique** (moyen). Proposer profondeur de champ, noir et blanc, grain et poussières de pellicule. Garder les textes et les commandes lisibles.
27. **Générique historique** (petit). Présenter le contexte, les personnes, les sources et les crédits des reconstitutions.
28. **Captures et vidéo** (gros). Masquer temporairement les commandes, enregistrer une image et exporter une séquence de la visite. Documenter les formats disponibles selon la plateforme.

## 2.7 — Accessibilité, performances et qualité

29. **Traductions** (gros). Extraire les textes de l’interface, des fiches, des quiz et des missions pour proposer français, anglais et allemand. Conserver les transcriptions historiques dans leur langue d’origine.
30. **Commandes tactiles** (moyen). Gérer rotation au doigt, zoom par pincement et manipulation des pièces. Prévoir des boutons pour les actions qui nécessitent un clavier.
31. **Rendu des tambours** (moyen). Mesurer les appels de dessin avant et après un essai avec `MultiMeshInstance3D`. Vérifier que la sélection individuelle et le retrait des tambours restent possibles.
32. **Niveaux de détail adaptatifs** (moyen). Simplifier les pièces éloignées et réserver les gravures, vis et petits mécanismes aux plans rapprochés.
33. **Version Web** (gros). Mesurer le temps de chargement, la mémoire et la fluidité en vue simple, en vue double et dans la salle complète. Comparer les résultats sur ordinateur et tablette.
34. **Tests automatisés** (moyen). Étendre [les tests du musée](godot/tests/test_museum.gd) et [les tests graphiques](godot/tests/test_museum_ui.gd) aux missions, aux langues et aux prochains modes de caméra.

## 3.0 — Galerie des machines historiques

35. **Bomba polonaise et Bombe américaine** (gros). Présenter deux répliques visuelles avec des notices historiques et une comparaison de leurs dimensions et de leur construction.
36. **Enigma M4** (gros). Ajouter un modèle physique à quatre rotors pour compléter la prise en charge logique existante.
37. **Lorenz SZ42 et Colossus** (gros). Créer deux espaces d’exposition consacrés à leur apparence, à leur époque et aux équipes qui les utilisaient.
38. **Typex et SIGABA** (gros). Présenter les machines britannique et américaine avec des fiches illustrées et une comparaison de leur ergonomie.
