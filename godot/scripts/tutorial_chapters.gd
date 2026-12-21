# Chapitres du didacticiel (tutorial.gd) après « Chiffrer une phrase ». Chaque fonction
# renvoie la liste des étapes d'un chapitre ; `t` est le panneau du didacticiel, qui fournit
# la frappe guidée (`_begin_typing`), la machine témoin (`witness`) et la caméra.
# Les textes chiffrés sont calculés par la machine témoin, jamais écrits en dur.
class_name TutorialChapters
extends RefCounted

const GOLD := "[color=#f2c14e]%s[/color]"

## Feuille de clés (fictive) du chapitre « Déchiffrer un message reçu », et message reçu.
const SHEET_SEED := 194107
const RECEIVED_DAY := 7
const RECEIVED_GRUND := "HTR"
const RECEIVED_KEY := "FUX"
const RECEIVED_TEXT := "TREFFENUMACHT"
const RECEIVED_FILL := "KX"

## Double pas : rotor III à droite (encoche V), rotor II au milieu (encoche E).
const STEP_KEY := {"rotors": ["I", "II", "III"], "rings": "AAA", "reflector": "B", "plugboard": ""}
const STEP_START := "ADU"

## Exemple du manuel de 1930 : clé de message ABL tapée deux fois depuis FOL -> PKPJXI.
const KEY_1930 := {"rotors": ["II", "I", "III"], "rings": "XMV", "reflector": "A",
	"plugboard": "AM FI NV PS TU WZ"}
const GRUND_1930 := "FOL"
const DOUBLED_1930 := "ABLABL"

const UHR_KEY := {"rotors": ["I", "IV", "III"], "rings": "GKD", "reflector": "B",
	"plugboard": "AN BZ CX DR EW FL GP HV IS KT"}
const UHR_START := "MRS"
const UHR_TEXT := "WETTER"

const UKW_LETTERS := 10   # lettres du message de 1945 à déchiffrer


# --- 2. Déchiffrer un message reçu ----------------------------------------------------

static func received_entry() -> Dictionary:
	for e in KeySheet.generate(SHEET_SEED):
		if e.day == RECEIVED_DAY:
			return e
	return {}


static func decipher(t: Tutorial) -> Array[Dictionary]:
	var entry := received_entry()
	var key := KeySheet.settings_for(entry)
	var kenn: String = entry.groups[2]
	var key_out := Tutorial.witness(RECEIVED_GRUND, key).encode(RECEIVED_KEY)
	var cipher := Tutorial.witness(RECEIVED_KEY, key).encode(RECEIVED_TEXT)
	var body := RECEIVED_FILL + kenn + cipher
	var message := "0615 = %d = %s %s =\n%s" % [body.length(), RECEIVED_GRUND, key_out, Tutorial._groups(body)]
	var rows := PackedStringArray()
	for e in KeySheet.generate(SHEET_SEED):
		if absi(e.day - RECEIVED_DAY) <= 2:
			var row := "%2d  %-9s %s   %s" % [e.day, " ".join(e.rotors),
				" ".join(Array(e.rings).map(func(n): return "%02d" % n)), " ".join(e.groups)]
			rows.append(GOLD % row if e.day == RECEIVED_DAY else row)
	return [
		{
			"title": "Un message arrive",
			"view": "overview",
			"text": ("L'opérateur radio a noté ce message en morse :\n[code]" + GOLD + "[/code]\n\n"
				+ "Avant le texte, l'en-tête : l'heure ([b]0615[/b]), le nombre de lettres ([b]%d[/b]), "
				+ "la position de base ([b]%s[/b]) et la clé de message chiffrée ([b]%s[/b]).\n\n"
				+ "Reste à savoir avec quels réglages il a été chiffré. (Message et feuille de clés "
				+ "sont inventés pour ce chapitre.)") % [message, body.length(), RECEIVED_GRUND, key_out],
		},
		{
			"title": "1. Trouver la clé",
			"view": "overview",
			"text": ("Le premier groupe, [b]%s[/b], n'est pas chiffré : ses trois dernières lettres, "
				+ "[b]%s[/b], sont le [b]Kenngruppe[/b]. On le cherche dans la feuille de clés du mois :\n"
				+ "[code]J.  Rotors    Bagues     Kenngruppen\n%s[/code]\n\n"
				+ "C'est la clé du [b]%d[/b] du mois. La feuille donne aussi les dix câbles de ce jour :\n"
				+ "[code]%s[/code]") % [RECEIVED_FILL + kenn, kenn, "\n".join(rows), RECEIVED_DAY, entry.plugboard],
		},
		{
			"title": "2. Régler la machine",
			"view": "plugboard",
			"enter": func(): t._set_machine(key, RECEIVED_GRUND),
			"text": ("La machine prend les réglages du jour : rotors [b]%s[/b], bagues [b]%s[/b] "
				+ "(les nombres de la feuille : 01 pour A, 26 pour Z), réflecteur [b]B[/b] et les dix "
				+ "câbles.\n\nLes rotors sont tournés sur la position de base de l'en-tête, [b]%s[/b].")
				% [" ".join(entry.rotors), key.rings, RECEIVED_GRUND],
		},
		{
			"title": "3. Retrouver la clé de message",
			"view": "keyboard",
			"wait_typing": true,
			"enter": func(): t._begin_typing(key_out, RECEIVED_GRUND, key),
			"text": func():
				var s := ""
				if t._typed == 0:
					s = "Tapez [b]%s[/b], la clé de message chiffrée de l'en-tête, et lisez les lampes." % key_out
				elif t._typed < key_out.length():
					s = "[b]%s[/b] redonne [b]%s[/b]. Lettre suivante : [b]%s[/b]." % [t._last_in, t._last_out, key_out[t._typed]]
				else:
					s = ("Les lampes ont donné [b]%s[/b] : c'est la position de départ du texte. Elle a "
						+ "voyagé chiffrée ; seul celui qui a la feuille de clés peut la lire.") % RECEIVED_KEY
				return s + t._progress("Chiffré", "Clair"),
		},
		{
			"title": "4. Déchiffrer le texte",
			"view": "keyboard",
			"wait_typing": true,
			"enter": func(): t._begin_typing(cipher, RECEIVED_KEY, key),
			"text": func():
				var s := ""
				if t._typed == 0:
					s = ("Les rotors sont sur [b]%s[/b]. Tapez le texte chiffré, [b]sans le premier "
						+ "groupe[/b] (le Kenngruppe), en commençant par [b]%s[/b].") % [RECEIVED_KEY, cipher[0]]
				elif t._typed < cipher.length():
					s = "[b]%s[/b] redonne [b]%s[/b]. Lettre suivante : [b]%s[/b]." % [t._last_in, t._last_out, cipher[t._typed]]
				else:
					s = ("Le message est déchiffré. L'opérateur y remet les espaces : "
						+ "[b]TREFFEN UM ACHT[/b], « rendez-vous à huit heures ».")
				return s + t._progress("Chiffré", "Clair"),
		},
		{
			"title": "Ce qu'il faut retenir",
			"view": "overview",
			"text": ("Le destinataire n'a jamais basculé la machine en mode « déchiffrer » : il n'y en a "
				+ "pas. Grâce au réflecteur, le même réglage chiffre et déchiffre.\n\n"
				+ "Tout le secret tient dans la feuille de clés. Des feuilles saisies sur des navires et "
				+ "des sous-marins ont ainsi aidé les Alliés à lire des mois de messages.\n\n"
				+ "[b]F1[/b], onglet Messages : quatre vrais messages à déchiffrer.\n"
				+ "[b]F1[/b], onglet Carnet de clés : une feuille complète."),
		},
	]


# --- 3. Le double pas -----------------------------------------------------------------

static func double_step(t: Tutorial) -> Array[Dictionary]:
	var comments := [
		"Regardez les fenêtres et tapez [b]A[/b]. Le rotor de droite (III) est sur U.",
		("[b]ADU -> ADV[/b] : seul le rotor de droite a avancé. Mais V est la lettre de son encoche : "
			+ "au prochain appui, il entraînera son voisin.\n\nTapez encore [b]A[/b]."),
		("[b]ADV -> AEW[/b] : l'encoche du rotor de droite a fait avancer celui du milieu, de D à E. Or E "
			+ "est justement la lettre de l'encoche du rotor II.\n\nTapez encore [b]A[/b]."),
		("[b]AEW -> BFX[/b] : voilà le [b]double pas[/b]. Le rotor du milieu, sur sa propre encoche, a fait "
			+ "avancer celui de gauche (A à B)... et il a avancé lui-même une [b]deuxième fois de "
			+ "suite[/b] (E à F).\n\nTapez [b]A[/b] une dernière fois."),
		("[b]BFX -> BFY[/b] : tout redevient normal, seul le rotor de droite avance. Le rotor du milieu ne "
			+ "bougera plus avant que celui de droite revienne sur V, presque un tour plus loin."),
	]
	var pawls := [
		("Les mêmes appuis, vus de l'arrière et au ralenti, une fois la machine dégagée. Le rotor de droite est "
			+ "maintenant à gauche de l'image. Les [b]cliquets engagés sont en jaune[/b] ; les autres sont "
			+ "retenus par la bague du rotor voisin.\n\nGardez la touche [b]A[/b] enfoncée pour bien voir la dent poussée."),
		("[b]ADV[/b] : un deuxième cliquet est passé au jaune. L'encoche du rotor de droite l'a laissé "
			+ "tomber sur la roue du rotor du milieu.\n\nTapez encore [b]A[/b]."),
		("[b]AEW[/b] : le cliquet du milieu est de nouveau retenu, mais celui du rotor de gauche est tombé dans "
			+ "l'encoche du rotor du milieu. En montant, il poussera les deux.\n\nTapez encore [b]A[/b]."),
		("[b]BFX[/b] : le rotor de gauche et celui du milieu ont avancé ensemble. Seul le cliquet de droite "
			+ "reste engagé.\n\nTapez [b]A[/b] une dernière fois."),
		"[b]BFY[/b] : seul le rotor de droite a avancé. Passez à l'étape suivante.",
	]
	return [
		{
			"title": "Comment les rotors avancent",
			"view": "rotors",
			"enter": func(): t._set_machine(STEP_KEY, STEP_START),
			"text": ("À chaque touche, trois cliquets poussent les rotors. Celui de droite avance toujours. "
				+ "Les deux autres n'avancent que si une [b]encoche[/b], sur la bague de leur voisin de "
				+ "droite, laisse le cliquet s'engager.\n\n"
				+ "On s'attend donc à un compteur kilométrique : le milieu avance tous les 26 appuis, la "
				+ "gauche tous les 676. Ce n'est pas tout à fait vrai.\n\n"
				+ "La machine est réglée avec les rotors I, II et III, sur [b]%s[/b], juste avant "
				+ "l'événement.") % STEP_START,
		},
		{
			"title": "Quatre appuis",
			"view": "windows",
			"wait_typing": true,
			"enter": func(): t._begin_typing("AAAA", STEP_START, STEP_KEY),
			"text": func(): return (comments[t._typed] + "\n\n[code]Fenêtres : " + GOLD + "[/code]") % (
				" -> ".join(t._target_pos.slice(0, t._typed + 1))),
		},
		{
			"title": "Les cliquets en action",
			"view": "mechanism",
			"cutaway": true,
			"wait_typing": true,
			"enter": func(): t._begin_typing("AAAA", STEP_START, STEP_KEY),
			"text": func(): return (pawls[t._typed] + "\n\n[code]Fenêtres : " + GOLD + "[/code]") % (
				" -> ".join(t._target_pos.slice(0, t._typed + 1))),
		},
		{
			"title": "Pourquoi ce double pas ?",
			"view": "rotors",
			"text": ("Le cliquet qui pousse le rotor de gauche appuie dans l'encoche du rotor du milieu : "
				+ "en avançant, il entraîne [b]les deux[/b]. C'est un effet de la mécanique, pas un "
				+ "réglage.\n\nIl raccourcit la période : les rotors reviennent à leur point de départ "
				+ "après 26 x 25 x 26 = [b]16 900[/b] lettres, au lieu de 26 x 26 x 26 = 17 576. Un "
				+ "message était de toute façon limité à 250 lettres.\n\n"
				+ "Une réplique ou un programme qui l'oublie déchiffre bien le début d'un message, puis "
				+ "plus rien de lisible.\n\nLes rotors VI, VII et VIII de la marine ont deux encoches : "
				+ "leur voisin avance deux fois par tour."),
		},
	]


# --- 4. Câbler le réflecteur D --------------------------------------------------------

static func ukw_message() -> Dictionary:
	for m in HistoricalMessages.MESSAGES:
		if m.id == "ukw_d_1945":
			return m
	return {}


static func ukw_d(t: Tutorial) -> Array[Dictionary]:
	var msg := ukw_message()
	var key: Dictionary = msg.settings
	var target: PackedStringArray = String(key.ukw_d).split(" ")
	var cipher := String(msg.cipher).replace(" ", "").left(UKW_LETTERS)
	return [
		{
			"title": "Un réflecteur que l'on câble",
			"view": "reflector",
			"enter": func(): t._set_machine(key, key.positions),
			"text": ("Les réflecteurs A, B et C ont un câblage fixe : une fois connu de l'ennemi, il ne "
				+ "protège plus rien. En 1944, la Luftwaffe introduit le [b]réflecteur D[/b] "
				+ "(Umkehrwalze Dora), dont les liaisons se changent à la main.\n\n"
				+ "Nous prenons la clé d'un vrai message du 11 mars 1945 : rotors I II V, bagues P L X, "
				+ "dix câbles. Tout est réglé, sauf le réflecteur."),
		},
		{
			"title": "Poser les douze cavaliers",
			"view": "ukw",
			"reflector_out": true,
			"wait": func(): return t._missing_pairs(target).is_empty(),
			"check_pairs": target,
			"enter": t._reflector_out,
			"action_label": "Poser les cavaliers restants",
			"action_button": func(): t._fill_reflector(target),
			"text": func():
				var missing := t._missing_pairs(target)
				var list := PackedStringArray()
				for p in target:
					list.append(p if p in missing else GOLD % p)
				var s := ("Le réflecteur est sorti de la machine. La feuille de clés donne douze paires "
					+ "(posées en jaune) :\n[code]%s[/code]\n\n") % " ".join(list)
				if missing.is_empty():
					return s + "Les douze paires sont posées : le câblage est appliqué. « Suivant » remet le réflecteur en place."
				if not t.main.reflector_wiring.is_out():
					return s + ("Le réflecteur est rentré dans la machine : double-cliquez dessus pour le "
						+ "ressortir, ou laissez le simulateur poser les cavaliers.")
				var p := missing[0]
				return s + ("Cliquez sur la douille [b]%s[/b], puis sur la douille [b]%s[/b]. Il n'y a ni J ni "
					+ "Y : cette paire est reliée à demeure.\n\nPosez-en quelques-uns, puis laissez le "
					+ "simulateur finir si vous voulez.") % [p[0], p[1]],
		},
		{
			"title": "Lire le message de 1945",
			"view": "keyboard",
			"wait_typing": true,
			"trace": true,
			"enter": func(): t._begin_typing(cipher, key.positions, key),
			"text": func():
				var s := ""
				if t._typed == 0:
					s = ("Le réflecteur D est en place et les rotors sont sur [b]%s[/b]. Tapez le début du "
						+ "message chiffré, en commençant par [b]%s[/b].") % [key.positions, cipher[0]]
				elif t._typed < cipher.length():
					s = "[b]%s[/b] redonne [b]%s[/b]. Lettre suivante : [b]%s[/b]." % [t._last_in, t._last_out, cipher[t._typed]]
				else:
					s = ("[b]ZWEITENS JA[/b]... : le message, long de 224 lettres, commence par "
						+ "« deuxièmement ». Il a été déchiffré par Ostwald et Weierud (Cryptologia, 2016). "
						+ "L'onglet Messages (F1) le tape en entier.")
				return s + t._progress("Chiffré", "Clair"),
		},
		{
			"title": "Une bonne idée, trop tard",
			"view": "overview",
			"text": ("Douze paires parmi 24 douilles : plus de 316 milliards de câblages possibles. "
				+ "Avec un réflecteur inconnu, les machines de Bletchley Park (les « bombes ») ne "
				+ "servaient plus à rien.\n\nMais le câblage était pénible à changer, et on ne le faisait "
				+ "que de temps en temps. Surtout, bien des réseaux utilisaient à la fois les réflecteurs "
				+ "B et D, avec le reste de la clé en commun : trouver la clé par le B donnait presque "
				+ "tout le D.\n\nPour s'exercer : double-clic sur le réflecteur, à tout moment."),
		},
	]


# --- 5. L'Uhr -------------------------------------------------------------------------

static func uhr_key(position: int) -> Dictionary:
	var k := UHR_KEY.duplicate()
	k["uhr"] = true
	k["uhr_position"] = position
	return k


## Tableau des lettres : ce que devient chaque lettre à l'aller, et au retour.
static func uhr_table(position: int) -> String:
	var m := Tutorial.witness(UHR_START, uhr_key(position))
	var rows := ["Lettre ", "Aller  ", "Retour "]
	for i in 26:
		if not UHR_KEY.plugboard.contains(EnigmaMachine.ALPHABET[i]):
			continue
		rows[0] += EnigmaMachine.ALPHABET[i]
		rows[1] += EnigmaMachine.ALPHABET[m._entry[i]]
		rows[2] += EnigmaMachine.ALPHABET[m._exit[i]]
	return "\n".join(rows)


static func uhr(t: Tutorial) -> Array[Dictionary]:
	return [
		{
			"title": "Brouiller les câbles",
			"view": "plugboard",
			"enter": func():
				t.uhr_position = 0
				t._set_machine(uhr_key(0), UHR_START),
			"text": ("Le tableau de connexions a un défaut : ses échanges sont [b]réciproques[/b]. Si A "
				+ "devient N, N devient A, et les bombes de Bletchley Park en tiraient parti.\n\n"
				+ "L'[b]Uhr[/b] (« horloge »), introduite par la Luftwaffe en 1944, est un boîtier branché à la "
				+ "place des dix câbles, avec un bouton à [b]40 positions[/b].\n\nLe modèle 3D n'a pas ce "
				+ "boîtier : la machine montre les dix câbles, et l'Uhr agit sur le chiffrement."),
		},
		{
			"title": "Tourner le bouton",
			"view": "plugboard",
			"enter": func(): t._set_machine(uhr_key(t.uhr_position), UHR_START),
			"action_label": "Tourner l'Uhr d'un cran",
			"action_button": func():
				t.uhr_position = (t.uhr_position + 1) % 40
				t._set_machine(uhr_key(t.uhr_position), UHR_START)
				t._refresh(),
			"text": func():
				var s := ("Position de l'Uhr : [b]%02d[/b]\n[code]%s[/code]\n\nAller : la lettre qui entre dans les "
					+ "rotors. Retour : la lampe qui s'allume quand le courant revient sur cette "
					+ "lettre.\n\n") % [t.uhr_position, uhr_table(t.uhr_position)]
				if t.uhr_position == 0:
					s += "En position 00, l'Uhr équivaut aux dix câbles : aller et retour sont identiques."
				elif t.uhr_position % 4 == 0:
					s += ("Une position multiple de 4 : les paires ont changé, mais aller et retour restent "
						+ "identiques. Les opérateurs devaient donc éviter ces positions.")
				else:
					s += "Aller et retour diffèrent : les échanges ne sont plus réciproques."
				return s,
		},
		{
			"title": "Chiffrer avec l'Uhr",
			"view": "keyboard",
			"wait_typing": true,
			"trace": true,
			"enter": func(): t._begin_typing(UHR_TEXT, UHR_START, uhr_key(t.uhr_position)),
			"text": func():
				var s := ""
				if t._typed == 0:
					s = ("L'Uhr est sur [b]%02d[/b], les rotors sur [b]%s[/b]. Tapez [b]%s[/b] (« météo »). "
						+ "Le tableau du trajet, en bas à gauche, montre l'Uhr à l'aller et au retour.") % [
							t.uhr_position, UHR_START, UHR_TEXT]
				elif t._typed < UHR_TEXT.length():
					s = "[b]%s[/b] est devenu [b]%s[/b]. Lettre suivante : [b]%s[/b]." % [t._last_in, t._last_out, UHR_TEXT[t._typed]]
				else:
					s = "La phrase est chiffrée avec l'Uhr sur %02d." % t.uhr_position
				return s + t._progress(),
		},
		{
			"title": "Le destinataire et son Uhr",
			"view": "overview",
			"action_label": "Déchiffrer pour vérifier",
			"action_button": func(): t._verify(
				Tutorial.witness(UHR_START, uhr_key(t.uhr_position)).encode(UHR_TEXT), UHR_START, uhr_key(t.uhr_position)),
			"text": func():
				var out := Tutorial.witness(UHR_START, uhr_key(t.uhr_position)).encode(UHR_TEXT)
				var other := (t.uhr_position + 5) % 40
				var wrong := Tutorial.witness(UHR_START, uhr_key(other)).encode(out)
				return ("Texte chiffré : [b]%s[/b].\n\nL'ensemble de la machine reste réciproque : avec l'Uhr sur la "
					+ "même position ([b]%02d[/b]), taper le texte chiffré redonne [b]%s[/b]. Sur une autre, %02d par "
					+ "exemple, on lirait [b]%s[/b].\n\nLa position devait donc être indiquée au "
					+ "destinataire avec chaque message. Tourner un bouton est bien plus rapide que "
					+ "rebrancher dix câbles : on pouvait en changer souvent.\n\n"
					+ "L'Uhr se règle aussi dans le panneau [b]F1[/b], avec dix câbles exactement.") % [
						out, t.uhr_position, UHR_TEXT, other, wrong],
		},
	]


# --- 6. Avant mai 1940 : la clé tapée deux fois -------------------------------------------

## Permutation « 1re lettre chiffrée -> 4e lettre chiffrée » de tous les indicateurs
## possibles à une position de base, en cycles, du plus long au plus court. `rank` 1 ou 2 :
## 2e -> 5e, 3e -> 6e lettre.
static func indicator_cycles(plugs: bool, rank := 0) -> PackedStringArray:
	var key := KEY_1930.duplicate()
	if not plugs:
		key.plugboard = ""
	var next := {}
	for ch in EnigmaMachine.ALPHABET:
		var out := Tutorial.witness(GRUND_1930, key).encode(ch.repeat(6))
		next[out[rank]] = out[rank + 3]
	var cycles: Array = []
	var seen := {}
	for ch in EnigmaMachine.ALPHABET:
		var c := ""
		var x: String = ch
		while not seen.has(x):
			seen[x] = true
			c += x
			x = next[x]
		if c != "":
			cycles.append(c)
	cycles.sort_custom(func(a, b): return a.length() > b.length() or (a.length() == b.length() and a < b))
	return PackedStringArray(cycles)


static func cycle_lengths(cycles: PackedStringArray) -> String:
	var l := PackedStringArray()
	for c in cycles:
		l.append(str(c.length()))
	return " ".join(l)


static func doubled_key(t: Tutorial) -> Array[Dictionary]:
	var out := Tutorial.witness(GRUND_1930, KEY_1930).encode(DOUBLED_1930)
	return [
		{
			"title": "Une précaution dangereuse",
			"view": "overview",
			"enter": func(): t._set_machine(KEY_1930, GRUND_1930),
			"text": ("Dans les années 1930, l'opérateur choisit déjà une clé de message, mais il la tape "
				+ "[b]deux fois[/b] : si une lettre est mal reçue à la radio, l'autre exemplaire permet de "
				+ "la corriger.\n\nJusqu'en septembre 1938, la position de base figure en plus sur la feuille "
				+ "de clés : [b]tous les messages du jour partent de la même[/b].\n\n"
				+ "La machine est réglée comme dans l'exemple du manuel de 1930 : rotors II I III, bagues "
				+ "X M V, réflecteur A, six câbles, position de base [b]%s[/b].") % GRUND_1930,
		},
		{
			"title": "1. Taper la clé deux fois",
			"view": "keyboard",
			"wait_typing": true,
			"enter": func(): t._begin_typing(DOUBLED_1930, GRUND_1930, KEY_1930),
			"text": func():
				var s := ""
				if t._typed == 0:
					s = "La clé de message est [b]ABL[/b]. Tapez [b]ABL ABL[/b], en commençant par [b]A[/b]."
				elif t._typed < DOUBLED_1930.length():
					s = "[b]%s[/b] est devenu [b]%s[/b]. Lettre suivante : [b]%s[/b]." % [t._last_in, t._last_out, DOUBLED_1930[t._typed]]
				else:
					s = ("L'indicateur est [b]%s %s[/b] : exactement celui que donne le manuel de 1930. "
						+ "L'opérateur tourne ensuite les rotors sur ABL et chiffre son texte.") % [out.left(3), out.right(3)]
				return s + t._progress(),
		},
		{
			"title": "2. Ce que voit l'ennemi",
			"view": "overview",
			"text": ("Celui qui intercepte [b]%s %s[/b] ne connaît pas la clé, mais il sait une chose : la 1re "
				+ "et la 4e lettre, [b]%s[/b] et [b]%s[/b], cachent [b]la même lettre[/b]. De même la 2e et la 5e, la "
				+ "3e et la 6e.\n\nUn seul message ne dit rien de plus. Mais tous les messages du jour partent "
				+ "de la même position : avec quelques dizaines d'entre eux, on remplit un tableau complet "
				+ "« telle 1re lettre va avec telle 4e lettre ».") % [out.left(3), out.right(3), out[0], out[3]],
		},
		{
			"title": "3. Les cycles de Rejewski",
			"view": "plugboard",
			"enter": func():
				t.with_plugs = true
				t._set_machine(KEY_1930, GRUND_1930)
				t._action.text = "Retirer les câbles",
			"action_label": "Retirer les câbles",
			"action_button": func():
				t.with_plugs = not t.with_plugs
				var k := KEY_1930.duplicate()
				if not t.with_plugs:
					k.plugboard = ""
				t._set_machine(k, GRUND_1930)
				t._action.text = "Retirer les câbles" if t.with_plugs else "Remettre les câbles"
				t._refresh(),
			"text": func():
				var c := indicator_cycles(t.with_plugs)
				return ("En suivant ce tableau de lettre en lettre, on retombe toujours sur son point de départ. "
					+ "Voici ces [b]cycles[/b] entre 1re et 4e lettre, [b]%s[/b] :\n[code]%s[/code]\n\n"
					+ "Leurs longueurs, qui vont toujours par deux :\n"
					+ "[code]1re et 4e : %s\n2e et 5e  : %s\n3e et 6e  : %s[/code]\n\n"
					+ "Retirez les câbles avec le bouton : les lettres changent, [b]pas les longueurs[/b]. Le "
					+ "tableau de connexions, avec ses milliards de réglages, ne les cache pas. Elles ne "
					+ "dépendent que des rotors et de leur position.") % [
						"avec les câbles" if t.with_plugs else "sans câbles", "\n".join(c), cycle_lengths(c),
						cycle_lengths(indicator_cycles(t.with_plugs, 1)), cycle_lengths(indicator_cycles(t.with_plugs, 2))],
		},
		{
			"title": "4. De Varsovie à Bletchley Park",
			"view": "overview",
			"text": ("Fin 1932, le mathématicien polonais Marian Rejewski tire de ces cycles le câblage "
				+ "même des rotors. Avec Jerzy Różycki et Henryk Zygalski, il fait ensuite dresser le "
				+ "catalogue des longueurs pour les 6 x 17 576 = [b]105 456[/b] réglages des rotors : retrouver "
				+ "la clé du jour ne prend plus que quelques minutes.\n\n"
				+ "- [b]Septembre 1938[/b] : l'opérateur choisit lui-même la position de base, mais tape "
				+ "toujours la clé deux fois. Les Polonais répondent par les feuilles perforées de "
				+ "Zygalski et la « bomba ».\n"
				+ "- [b]Juillet 1939[/b] : ils transmettent tout aux Français et aux Britanniques.\n"
				+ "- [b]1er mai 1940[/b] : la clé n'est plus tapée qu'une fois. C'est la procédure du "
				+ "chapitre 1."),
		},
	]
