# Casser Enigma : idées pour le simulateur

Idées pour montrer comment les messages d'Enigma étaient déchiffrés sans la clé. Rien n'est encore fait. Elles détaillent les pistes 56 et 57 d'[IMPROVEMENTS.md](IMPROVEMENTS.md) ; la seconde dépend de la première.

## 1. Attaque par mot probable (piste 56)

**Question posée** : si l'on pense qu'un message contient un certain mot, où peut-il se trouver ?

### Principe

À cause du réflecteur, Enigma ne chiffre jamais une lettre en elle-même. On fait glisser le mot supposé sous le texte chiffré : si une lettre tombe en face d'elle-même, cette place est impossible.

Exemple inventé, avec le mot WETTER sous `QWEXTRMBKE` :

| Place | Texte chiffré | Mot | Résultat |
|---|---|---|---|
| 1 | QWEXT**R** | WETTE**R** | impossible (R) |
| 2 | **WE**X**T**RM | **WE**T**T**ER | impossible (W, E et T) |
| 3 | EX**T**RMB | WE**T**TER | impossible (T) |
| 4 | XTRMBK | WETTER | possible |
| 5 | TRMBKE | WETTER | possible |

Trois places sur cinq sont éliminées sans rien connaître de la clé.

### L'outil : un onglet « Attaque » dans le panneau F1

- Un texte chiffré (collé, repris du ruban ou d'un message historique) et un mot supposé.
- Le mot glisse sous le texte, à la main ou en animation. Les lettres identiques passent en rouge et la place est barrée.
- À la fin, la liste des places possibles et leur nombre.
- Des mots d'époque proposés, dont l'emploi est à vérifier dans des sources. Le message Barbarossa du simulateur est un bon exemple : son texte clair est connu et commence par AUFKL.
- Sur une place retenue, le schéma des lettres reliées, dont la mini-bombe a besoin.

### La leçon : un septième chapitre du didacticiel

Après « Avant mai 1940 » :

1. pourquoi une lettre n'est jamais chiffrée en elle-même ;
2. comment on devinait un mot du message ;
3. comment le faire glisser, sur un exemple préparé ;
4. ce que l'on faisait des places restantes, avec les bombes.

L'onglet sert à essayer sur ses propres messages, le chapitre à comprendre la méthode.

### Limites

- Elle ne trouve pas la clé, elle réduit les possibilités.
- Plus le mot est long, mieux elle marche. Sur un texte quelconque, la part des places éliminées est d'environ 20 % pour un mot de 6 lettres, 40 % pour 13 lettres et 64 % pour 26 lettres.
- Si le mot n'est pas dans le message, il peut quand même rester des places « possibles ».

## 2. Mini-bombe de Turing (piste 57)

**Question posée** : quels réglages transforment ce mot en ce texte chiffré ?

### Principe

1. On part d'un mot placé sous le texte chiffré (idée 1).
2. Chaque lettre du mot est reliée à la lettre chiffrée en face. Ces liens forment un schéma, le « menu » de Turing. Plus il contient de boucles, mieux l'attaque marche.
3. Pour chaque position des rotors, on suppose un câble (« A est relié à E ») et on suit ses conséquences dans le schéma. Une contradiction, comme A relié à la fois à E et à K, rend l'hypothèse fausse.
4. Si toutes les hypothèses se contredisent, la position est éliminée. Sinon, la bombe s'arrête : c'est une position candidate, à vérifier.

Les câbles, qui donnent le plus grand nombre de clés, n'ont donc pas à être essayés un par un : ils se déduisent.

### À l'écran

- Le schéma des lettres, où les contradictions apparaissent en rouge.
- Des tambours qui tournent et le nombre de positions éliminées.
- À chaque arrêt, un essai de déchiffrement : texte allemand lisible ou charabia.
- Un bouton pour régler la machine 3D sur la clé trouvée et lire le message.

### Difficultés

- **Calcul** : 5 rotors donnent 60 ordres de 17 576 positions, soit environ un million de cas. Le temps nécessaire en GDScript n'est pas mesuré, surtout dans la version web. Un ordre de rotors connu en demande 60 fois moins.
- **Choix du mot** : trop court ou sans boucle, il donne beaucoup de faux arrêts. Il faut des exemples bien choisis.
- **Bagues** : la bombe ne les donne pas directement, et un rotor du milieu qui avance pendant le mot fausse la recherche. Il faut une étape de plus pour finir.

### Hors de portée pour l'instant

Une bombe modélisée en 3D serait un autre gros chantier.

## Ordre proposé

1. L'onglet « Attaque ».
2. Le septième chapitre du didacticiel, une fois l'onglet essayé.
3. Une mini-bombe pédagogique : ordre des rotors donné, message préparé, schéma animé.
4. La recherche complète, seulement si les mesures de vitesse sont bonnes.
