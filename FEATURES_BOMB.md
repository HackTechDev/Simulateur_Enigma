# Fonctionnalités du Musée Bombe

Les fonctionnalités réalisées sont regroupées par étape de la [feuille de route](IMPROVEMENTS_BOMB.md). Leur numérotation correspond à celle des commits. Le [guide du musée](README.md#musée-bombe) détaille les commandes.

## 2.1 — Finitions et réalisme mécanique

1. **Gravures et numérotation** Les 108 emplacements sont numérotés. Les lettres gravées sur les tambours apparaissent en gros plan.
2. **Quincaillerie du coffret** Le coffret porte des vis, des écrous, des rivets, des charnières et des plaques signalétiques.
3. **Matériaux vieillis** Les reflets distinguent le métal peint, l’acier et le laiton. Des traces d’usure soulignent les arêtes du coffret.
4. **Démarrage et arrêt progressifs** Les tambours accélèrent au démarrage et ralentissent en fin de cycle. Les vibrations du bâti et le régime sonore suivent leur vitesse.
5. **Engrenages décoratifs** Les trois compartiments révèlent des engrenages animés à titre illustratif.

## 2.2 — Mode mécanicien

6. **Panneaux ouvrants** Dans l’[atelier mécanique](README.md#atelier-mécanique), les trois volets s’ouvrent indépendamment sur leurs charnières.
7. **Tambours amovibles** Le visiteur peut retirer un tambour à la fois et le replacer par glisser-déposer sur le cercle doré qui marque son emplacement.
8. **Examen des pièces** Le volet d’examen permet de tourner et de grossir le tambour pour observer son axe et sa bague de roulement. Une fiche décrit les matériaux.
9. **Démontage guidé** Quatre étapes réversibles permettent de démonter la maquette. La commande **Remonter** réassemble les 108 tambours depuis chaque étape.
10. **Maintenance fictive** Trois exercices proposent de repérer une anomalie visuelle sur un volet, un tambour ou une plaque. Une explication suit chaque réponse.

Les [tests du musée](godot/tests/test_museum.gd) vérifient que les 108 tambours retrouvent leur position après remontage. Les [tests graphiques](godot/tests/test_museum_ui.gd) couvrent le glisser-déposer en vue de face et en vue éclatée.

## 2.3 — Sauvegarde et préférences

11. **Reprise de la visite** Le profil `user://museum.cfg` conserve le dernier chapitre, les quiz validés, le dernier dossier, la caméra et les volets. La progression peut être réinitialisée indépendamment de la session Enigma.
12. **Réglages graphiques** Les [préférences](README.md#visite-libre-et-préférences) mémorisent les ombres, les gravures et les numéros. La réduction des mouvements désactive les vibrations et la visite filmée, rend les transitions de l’atelier instantanées et fige la pluie.
13. **Mixage sonore** Cinq curseurs règlent le moteur, les commandes, le téléimprimeur, la salle et la radio. Le musée respecte la coupure générale du son.

## 2.4 — Salle en vue subjective

14. **Déplacement libre** Le bouton **Marcher** active la vue subjective. ZQSD ou les flèches permettent de circuler entre les meubles, la souris oriente le regard et Échap rétablit la caméra orbitale.
15. **Salle des machines** Deux répliques fixes et leurs postes de travail bordent les allées autour de la maquette interactive.
16. **Mobilier manipulable** Les portes de l’armoire et les 24 tiroirs s’ouvrent à la souris. Chaque colonne de tiroirs donne accès à un dossier historique.
17. **Objets d’époque** Le téléphone rouge, la radio, le calendrier de 1940 à 1945 et la carte murale de l’Europe sont accessibles dans la salle ou par le menu **Objets**. Les six bulletins radio reconstitués disposent d’une transcription.
18. **Ambiance extérieure** Le visiteur peut choisir un éclairage de jour ou de nuit et activer la pluie aux fenêtres.

## 2.5 — Carrière et médiation historique

21. **Frise interactive.** Dans **Musée Bombe → Frise**, sélectionnez une année pour afficher son illustration et sa notice. Le bouton **Source** ouvre la référence dans le navigateur. Les neuf fiches couvrent les travaux polonais (1932, 1938 et 1939), les installations britanniques (1940 et 1941), Enigma M4 (1942), Dayton (1943), le débarquement en Normandie (1944) et la victoire en Europe (1945).

![Frise du musée sur la fiche de 1941](docs/captures/frise-bombe.jpg)

23. **Composants et dimensions.** Dans **Musée Bombe → Comparer**, choisissez une paire pour repérer les tambours et les rotors, le bâti et le coffret, ou les deux panneaux de connexion. Le tableau compare les dimensions, les matériaux, les pièces mobiles, l’entraînement et les caractéristiques électriques. Les deux vues ont des échelles différentes.

![Repères des tambours et des rotors](docs/captures/comparaison-bombe.jpg)

Les mesures d’Enigma I proviennent de la [fiche du MSPT](https://onlinesammlung.museumsstiftung.de/detail/collection/8c37fd41-2f49-4380-afe5-5264997390fa). Les [dimensions des Bombes BTM](https://bombe.org.uk/types1/) sont arrondies et varient selon les modèles et les parties mesurées. Les tensions indiquées concernent la [pile des lampes](https://www.chiffriermaschine.com/explore/enigma-battery-62c70660d27fe2b3064f4b2a-c0009) et le [moteur de la Bombe](https://bombe.org.uk/bombe-description/).

## 2.6 — Mode cinématique

26. **Rendu argentique.** Dans **Musée Bombe → Préférences → Pellicule**, activez séparément le noir et blanc, le grain, les poussières et la profondeur de champ. La mise au point suit le centre de la vue. Les effets sont désactivés par défaut et mémorisés dans le profil. Le mode de réduction des mouvements fige le grain et les poussières. Les commandes et les volets restent nets.

![Salle du musée avec les quatre effets de pellicule activés](docs/captures/musee-argentique.jpg)

## 2.7 — Performances

31. **Rendu des tambours.** Sept lots `MultiMeshInstance3D` dessinent les 756 pièces répétées des 108 tambours. Les gravures conservent leur seuil de visibilité individuel. Le glisser-déposer, la vue éclatée et l’examen isolé restent disponibles.

### Mesure des appels de dessin

Le [banc de mesure](godot/tests/benchmark_museum.gd) relève les appels de dessin visibles du viewport 3D de 1 100 × 700 pixels, hors interface, sans effets de pellicule. Les chiffres ci-dessous sont les médianes de 15 images après 5 images de chauffe, sous Godot 4.7.2, Vulkan Mobile, Intel HD Graphics 630. Le gain en images par seconde dépend du matériel et de la scène.

| Vue | Pièces individuelles | MultiMesh | Réduction |
|---|---:|---:|---:|
| Face | 1 690 | 941 | 44,3 % |
| Gros plan | 1 089 | 595 | 45,4 % |
| Salle | 2 014 | 1 265 | 37,2 % |

Pour reproduire la comparaison depuis la racine du projet, avec un affichage graphique actif, exécutez les deux commandes suivantes.

```bash
godot --path godot --script res://tests/benchmark_museum.gd -- --individual
godot --path godot --script res://tests/benchmark_museum.gd
```
