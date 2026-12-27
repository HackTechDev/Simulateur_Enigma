# Améliorations possibles du Musée Bombe

Les pistes 1 à 18, 21, 23, 26 et 31 figurent dans [les fonctionnalités du musée](FEATURES_BOMB.md).

Comme dans [IMPROVEMENTS.md](IMPROVEMENTS.md), chaque piste conserve son numéro pour faciliter le suivi dans les commits. Les versions, les priorités et les estimations d’effort sont indicatives.

## Feuille de route proposée

| Version | Objectif | Pistes | Priorité |
|---|---|---|---|
| 2.5 | Carrière, chronologie et comparaison des machines | 19, 20, 22 et 24 | Haute |
| 2.6 | Mode cinématique et export | 25, 27 et 28 | Haute |
| 2.7 | Traductions, accessibilité et performances Web | 29, 30 et 32 à 34 | Moyenne |
| 3.0 | Galerie des machines historiques | 35 à 38 | Haute |
| À définir | Idées complémentaires | 39 à 50 | À définir |

## Ordre de réalisation recommandé

- **Caméras et visites** (pistes 22, 24 et 25). Mutualiser les déplacements de caméra entre le comparateur et les travellings de la visite filmée.
- **Carrière** (pistes 19 et 20). Relier les sept missions aux évaluations et à la progression sauvegardée.
- **Générique et export** (pistes 27 et 28). Permettre d’enregistrer une visite avec ses crédits.
- **Performances et stabilité** (pistes 32 à 34). Mesurer les performances et étendre les tests avant d’enrichir la galerie.
- **Langues et commandes tactiles** (pistes 29 et 30). Adapter les parcours aux différentes langues et aux tablettes.
- **Extension du musée** (pistes 35 à 38). Introduire les nouvelles machines dans la galerie.

## 2.5 — Carrière et médiation historique

19. **Carrière scénarisée** (gros). Incarner un membre du personnel de Bletchley Park au fil des sept missions ci-dessous. Utiliser les champs du profil du musée prévus pour les missions et les distinctions.
20. **Évaluation** (moyen). Donner un retour après chaque mission, attribuer des distinctions et permettre de rejouer une mission sans perdre les étapes validées.

<!-- Piste 21 transférée dans FEATURES_BOMB.md -->

22. **Caméras comparatives** (moyen). En vue côte à côte, proposer des caméras indépendantes ou synchronisées et une option d’affichage à la même échelle.

<!-- Piste 23 transférée dans FEATURES_BOMB.md -->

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

## 2.6 — Mode cinématique

25. **Travellings et gros plans** (moyen). Enrichir la visite filmée avec des parcours sélectionnables autour du coffret et des plans rapprochés sur les pièces.

<!-- Piste 26 transférée dans FEATURES_BOMB.md -->

27. **Générique historique** (petit). Présenter le contexte, les personnes, les sources et les crédits des reconstitutions.
28. **Captures et vidéo** (gros). Masquer temporairement les commandes, enregistrer une image et exporter une séquence de la visite. Documenter les formats disponibles selon la plateforme.

## 2.7 — Accessibilité, performances et qualité

29. **Traductions** (gros). Extraire les textes de l’interface, des fiches, des quiz et des missions pour proposer français, anglais et allemand. Conserver les transcriptions historiques dans leur langue d’origine.
30. **Commandes tactiles** (moyen). Gérer rotation au doigt, zoom par pincement et manipulation des pièces. Prévoir des boutons pour les actions qui nécessitent un clavier.

<!-- Piste 31 transférée dans FEATURES_BOMB.md -->

32. **Niveaux de détail adaptatifs** (moyen). Simplifier les pièces éloignées et réserver les gravures, vis et petits mécanismes aux plans rapprochés.
33. **Version Web** (gros). Mesurer le temps de chargement, la mémoire et la fluidité en vue simple, en vue double et dans la salle complète. Comparer les résultats sur ordinateur et tablette.
34. **Tests automatisés** (moyen). Étendre [les tests du musée](godot/tests/test_museum.gd) et [les tests graphiques](godot/tests/test_museum_ui.gd) aux missions, aux langues et aux prochains modes de caméra.

## 3.0 — Galerie des machines historiques

35. **Bomba polonaise et Bombe américaine** (gros). Présenter deux répliques visuelles avec des notices historiques et une comparaison de leurs dimensions et de leur construction.
36. **Enigma M4** (gros). Ajouter un modèle physique à quatre rotors pour compléter la prise en charge logique existante.
37. **Lorenz SZ42 et Colossus** (gros). Créer deux espaces d’exposition consacrés à leur apparence, à leur époque et aux équipes qui les utilisaient.
38. **Typex et SIGABA** (gros). Présenter les machines britannique et américaine avec des fiches illustrées et une comparaison de leur ergonomie.

## Idées complémentaires — Version à définir

39. **Galerie de portraits** (moyen). Présenter les personnes qui ont travaillé sur les machines et dans les salles d’exploitation. Relier chaque biographie aux dates de la frise et citer les sources et les crédits des portraits.
40. **Livre d’or virtuel** (petit). Permettre au visiteur de laisser un message signé ou anonyme, de relire les entrées enregistrées sur l’appareil et de supprimer les siennes.
41. **Audioguide en français** (gros). Proposer une narration par salle et par machine, avec transcription, pause, reprise et volume indépendant.
42. **Certificat de formation** (moyen). À la fin des sept missions, proposer un certificat souvenir exportable en PDF avec le nom choisi par le visiteur, la date et les distinctions obtenues.
43. **Mode photographie** (moyen). Détacher la caméra du parcours de visite, régler le cadrage et la mise au point, puis masquer les commandes pour la capture. Restaurer la vue précédente à la sortie.
44. **Loupe interactive** (moyen). Agrandir la zone sous le pointeur pour lire les gravures et examiner les petites pièces sans déplacer la caméra ni démonter la maquette.
45. **Étiquettes flottantes en 3D** (moyen). Ancrer les noms des composants sur la maquette. Masquer les étiquettes occultées et ouvrir la fiche correspondante au clic.
46. **Bibliothèque documentaire** (moyen). Regrouper les notices, les sources et les documents historiques. Permettre une recherche par période, machine ou personne et distinguer les archives des reconstitutions.
47. **Plan interactif de Bletchley Park** (gros). Situer les bâtiments sur un plan daté et sourcé. Au clic, présenter leur fonction à l’époque choisie et les étapes de la visite qui s’y rapportent.
48. **Mode exposition en boucle** (moyen). Enchaîner automatiquement les visites, les fiches et les séquences filmées. Suspendre la boucle dès qu’un visiteur prend la main et la reprendre après un délai d’inactivité réglable.
49. **Éclairage de secours** (moyen). Scénariser une coupure de courant fictive dans la salle. Arrêter progressivement les animations et les sons des machines, allumer les lampes de secours, puis permettre le retour à l’état initial.
50. **Journée historique accélérée** (moyen). Synchroniser l’horloge, l’éclairage et les événements d’une journée reconstituée. Permettre de régler la vitesse, de faire une pause et de revenir à l’heure réelle.
