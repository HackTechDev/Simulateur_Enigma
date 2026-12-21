# Machine Enigma, indépendante de la 3D : Enigma I (3 rotors, Wehrmacht / Luftwaffe) et
# M4 (Kriegsmarine, 4e rotor fin Beta ou Gamma et réflecteur mince), avec en option le
# réflecteur D recâblable et l'Uhr (brouilleur du tableau de connexions).
#
# Chemin du courant pour une touche :
#   clavier -> tableau de connexions (ou Uhr) -> ETW (identité) -> rotor droit -> milieu
#   -> gauche [-> 4e rotor fin] -> réflecteur -> [4e rotor ->] gauche -> milieu -> droit
#   -> ETW -> tableau de connexions (ou Uhr, sens inverse) -> lampe
#
# Les rotors avancent AVANT le passage du courant, avec le double pas du rotor du milieu.
# Le 4e rotor de la M4 ne tourne jamais pendant la frappe.
# Convention : lettres A–Z = indices 0–25 ; ordre des rotors donné de gauche à droite.
class_name EnigmaMachine
extends RefCounted

## Émis après chaque touche : lettre entrée, lettre allumée, positions (gauche→droite).
signal letter_encoded(input: String, output: String, positions: String)
## Émis quand les positions des rotors changent (avancement ou réglage).
signal positions_changed(positions: String)

const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

## Rotors historiques : câblage (sortie pour A..Z côté entrée) et encoche(s).
## L'encoche est la lettre affichée dans la fenêtre juste AVANT que le rotor suivant avance
## (rotor I : passage de Q à R fait avancer le rotor de gauche).
const ROTORS := {
	"I":   {"wiring": "EKMFLGDQVZNTOWYHXUSPAIBRCJ", "notches": "Q"},
	"II":  {"wiring": "AJDKSIRUXBLHWTMCQGZNPYFVOE", "notches": "E"},
	"III": {"wiring": "BDFHJLCPRTXVZNYEIWGAKMUSQO", "notches": "V"},
	"IV":  {"wiring": "ESOVPZJAYQUIRHXLNFTGKDCMWB", "notches": "J"},
	"V":   {"wiring": "VZBRGITYUPSDNHLXAWMJQOFECK", "notches": "Z"},
	# Rotors de la Kriegsmarine, à deux encoches : le rotor voisin avance deux fois par tour.
	"VI":   {"wiring": "JPGVOUMFYQBENHZRDKASXLICTW", "notches": "ZM"},
	"VII":  {"wiring": "NZJHGRCXMYSWBOUFAIVLPEKQDT", "notches": "ZM"},
	"VIII": {"wiring": "FKQHTLXOCBJSPDZRAMEWNIUYGV", "notches": "ZM"},
}

## 4e rotor de la M4 (« Zusatzwalze », fin) : il se règle mais ne tourne pas pendant la frappe.
const GREEK_ROTORS := {
	"Beta":  "LEYJVCNIXWPBQMDRTAKZGFUHOS",
	"Gamma": "FSOKANUERHMBTIYCWLQPZXVGJD",
}

## Réflecteurs fixes historiques. « A » est celui des années 1930 ; les réflecteurs minces
## ne servent qu'avec le 4e rotor de la M4.
const REFLECTORS := {
	"A": "EJMZALYXVBWFCRQUONTSPIKHGD",
	"B": "YRUHQSLDPXNGOKMIEBFZCWVJAT",
	"C": "FVPJIAOYEDRZXWGCTKUQSBNMHL",
	"B mince": "ENKQAUYWJICOPBLMDXZVFTHRGS",
	"C mince": "RDOBJNTKVEHMLFCWZAXGYIPSUQ",
}
const THIN_REFLECTORS := ["B mince", "C mince"]

## Réflecteur D (UKW-D, « Uncle Dick ») : recâblable. Les feuilles de clés allemandes le
## décrivent avec 24 lettres, sans J ni Y, numérotées dans le sens inverse des autres
## rotors ; une paire de contacts est câblée à demeure (B–O en notation de Bletchley,
## c'est-à-dire dans l'alphabet du courant). Correspondance (Ostwald et Weierud, 2016) :
##   allemand  A B C D E F G H I K L M N O P Q R S T U V W X Z
##   Bletchley A Z Y X W V U T S R Q P N M L K J I H G F E D C
const UKW_D_GERMAN := "ABCDEFGHIKLMNOPQRSTUVWXZ"
const UKW_D_BLETCHLEY := "AZYXWVUTSRQPNMLKJIHGFEDC"
const UKW_D_FIXED_PAIR := "BO"   # notation de Bletchley
## Câblage d'exemple pour le réflecteur D : 12 paires en notation allemande (sans J ni Y).
const UKW_D_DEFAULT := "AC BZ DF EG HK IL MN OP QR ST UV WX"

## Uhr (1944) : brouilleur à 40 positions qui remplace 10 câbles du tableau de connexions.
## Chaque paire « AB » met A dans une fiche rouge (a) et B dans une fiche noire (b), dans
## l'ordre des paires. Câblage du disque : contact extérieur i -> contact intérieur UHR_WIRING[i]
## (cohérent avec les connexions publiées par Crypto Museum : 00-06, 02-04, 03-29, 17-27).
## La fiche a n° k (0–9) touche les contacts extérieurs 4k (côté clavier) et 4k+2 (côté
## machine) ; la fiche b n° k les contacts intérieurs UHR_WIRING[4k] (côté machine) et
## UHR_WIRING[4k+2] (côté clavier). En position 00, l'Uhr équivaut aux 10 câbles ordinaires.
const UHR_WIRING := [6, 31, 4, 29, 18, 39, 16, 25, 30, 23, 28, 1, 38, 11, 36, 37, 26, 27, 24, 21,
	14, 3, 12, 17, 2, 7, 0, 33, 10, 35, 8, 5, 22, 19, 20, 13, 34, 15, 32, 9]

var rotor_names: PackedStringArray = ["I", "II", "III"]   # gauche, milieu, droite
var reflector_name := "B"                                  # clé de REFLECTORS, ou "D"
var greek_name := ""                                       # "" (Enigma I), "Beta" ou "Gamma"
var uhr_enabled := false
var uhr_position := 0                                      # 0–39

var _fwd: Array[PackedInt32Array] = []    # câblage aller de chaque rotor
var _bwd: Array[PackedInt32Array] = []    # câblage retour (inverse)
var _notches: Array[PackedInt32Array] = []
var _rings := PackedInt32Array([0, 0, 0])      # Ringstellung (0 = A / 01)
var _pos := PackedInt32Array([0, 0, 0])        # lettre visible dans chaque fenêtre
var _reflector := PackedInt32Array()
var _plug_pairs := PackedStringArray()      # dans l'ordre saisi (il compte pour l'Uhr)
var _entry := PackedInt32Array()            # clavier -> machine (fiches ou Uhr)
var _exit := PackedInt32Array()             # machine -> lampes (inverse de _entry)
var _ukw_d_pairs := UKW_D_DEFAULT
var _greek_fwd := PackedInt32Array()
var _greek_bwd := PackedInt32Array()
var _greek_ring := 0
var _greek_pos := 0


func _init() -> void:
	_rebuild_entry()
	set_rotors(rotor_names)
	set_reflector(reflector_name)


# --- Réglages ---------------------------------------------------------------

## Choisit les trois rotors, de gauche à droite, ex. ["II", "IV", "V"].
func set_rotors(names: PackedStringArray) -> void:
	assert(names.size() == 3, "Il faut exactement 3 rotors")
	var seen := {}
	for n in names:
		assert(ROTORS.has(n), "Rotor inconnu : %s" % n)
		assert(not seen.has(n), "Rotor utilisé deux fois : %s" % n)
		seen[n] = true
	rotor_names = names.duplicate()
	_fwd.clear()
	_bwd.clear()
	_notches.clear()
	for n in rotor_names:
		var f := _parse_wiring(ROTORS[n].wiring)
		_fwd.append(f)
		_bwd.append(_invert(f))
		var notch := PackedInt32Array()
		for c in ROTORS[n].notches:
			notch.append(ALPHABET.find(c))
		_notches.append(notch)


## Choisit le réflecteur : une clé de REFLECTORS, ou "D" (câblage réglé par set_ukw_d_wiring).
## Les réflecteurs minces vont avec un 4e rotor : voir validate_configuration().
func set_reflector(name: String) -> void:
	assert(name == "D" or REFLECTORS.has(name), "Réflecteur inconnu : %s" % name)
	reflector_name = name
	if name == "D":
		_reflector = _ukw_d_from_pairs(_ukw_d_pairs)
	else:
		_reflector = _parse_wiring(REFLECTORS[name])


## Câble le réflecteur D : 12 paires en notation allemande (celle des feuilles de clés),
## sans J ni Y, ex. "AC BZ DF EG HK IL MN OP QR ST UV WX". Renvoie une erreur, ou "".
func set_ukw_d_wiring(pairs: String) -> String:
	var err := validate_ukw_d_wiring(pairs)
	if err != "":
		return err
	_ukw_d_pairs = pairs.to_upper().strip_edges()
	if reflector_name == "D":
		_reflector = _ukw_d_from_pairs(_ukw_d_pairs)
	return ""


func get_ukw_d_wiring() -> String:
	return _ukw_d_pairs


## Bagues (Ringstellung), gauche→droite, en lettres "AAA" ou nombres [1, 1, 1].
func set_rings(rings) -> void:
	_rings = _letters_or_numbers(rings)


## 4e rotor de la M4 : "" pour aucun (Enigma I), "Beta" ou "Gamma".
func set_greek(name: String) -> void:
	assert(name == "" or GREEK_ROTORS.has(name), "4e rotor inconnu : %s" % name)
	greek_name = name
	if name != "":
		_greek_fwd = _parse_wiring(GREEK_ROTORS[name])
		_greek_bwd = _invert(_greek_fwd)


func set_greek_ring(letter: String) -> void:
	_greek_ring = ALPHABET.find(letter.to_upper())


func set_greek_position(letter: String) -> void:
	_greek_pos = ALPHABET.find(letter.to_upper())


func get_greek_ring() -> String:
	return ALPHABET[_greek_ring]


func get_greek_position() -> String:
	return ALPHABET[_greek_pos]


## Uhr : active ou non, et position 0–39. Elle exige exactement 10 paires de fiches.
func set_uhr(enabled: bool, position := 0) -> String:
	if enabled and _plug_pairs.size() != 10:
		return "L'Uhr demande exactement 10 paires de fiches (%d branchées)" % _plug_pairs.size()
	uhr_enabled = enabled
	uhr_position = posmod(position, 40)
	_rebuild_entry()
	return ""


## Positions de départ visibles dans les fenêtres, gauche→droite, ex. "BLA".
func set_positions(letters: String) -> void:
	_pos = _letters_or_numbers(letters)
	positions_changed.emit(get_positions())


func get_positions() -> String:
	return _to_letters(_pos)


func get_rings() -> String:
	return _to_letters(_rings)


## Tableau de connexions : paires séparées par des espaces, ex. "AV BS CG".
## Renvoie une erreur lisible, ou "" si valide.
func set_plugboard(pairs: String) -> String:
	var err := validate_pairs(pairs, 13)
	if err != "":
		return err
	_plug_pairs = pairs.to_upper().split(" ", false)
	if uhr_enabled and _plug_pairs.size() != 10:
		uhr_enabled = false   # l'Uhr n'a plus ses 10 câbles : retour au tableau ordinaire
	_rebuild_entry()
	return ""


## Paires du tableau, dans l'ordre où elles ont été données.
func get_plugboard() -> String:
	return " ".join(_plug_pairs)


## Substitution à l'entrée (clavier -> machine) : fiches ordinaires, ou Uhr.
func _rebuild_entry() -> void:
	_entry = _identity()
	if uhr_enabled:
		var a0 := PackedInt32Array()   # contacts extérieurs côté clavier des fiches a
		var a2 := PackedInt32Array()   # contacts extérieurs côté machine des fiches a
		var b0 := PackedInt32Array()   # contacts intérieurs côté machine des fiches b
		var b2 := PackedInt32Array()   # contacts intérieurs côté clavier des fiches b
		var inv := PackedInt32Array()
		inv.resize(40)
		for i in 40:
			inv[UHR_WIRING[i]] = i
		for k in 10:
			a0.append(4 * k)
			a2.append(4 * k + 2)
			b0.append(UHR_WIRING[4 * k])
			b2.append(UHR_WIRING[4 * k + 2])
		var p := uhr_position
		for k in 10:
			var a := ALPHABET.find(_plug_pairs[k][0])
			var b := ALPHABET.find(_plug_pairs[k][1])
			var to_b := b0.find(posmod(UHR_WIRING[(a0[k] + p) % 40] - p, 40))
			var to_a := a2.find(posmod(inv[(b2[k] + p) % 40] - p, 40))
			_entry[a] = ALPHABET.find(_plug_pairs[to_b][1])
			_entry[b] = ALPHABET.find(_plug_pairs[to_a][0])
	else:
		for pair in _plug_pairs:
			var a := ALPHABET.find(pair[0])
			var b := ALPHABET.find(pair[1])
			_entry[a] = b
			_entry[b] = a
	_exit = _invert(_entry)


# --- Chiffrement ------------------------------------------------------------

## Appuie sur une touche : fait avancer les rotors puis renvoie la lettre allumée.
func press_key(letter: String) -> String:
	var c := ALPHABET.find(letter.to_upper())
	assert(c >= 0, "Lettre invalide : %s" % letter)
	step_rotors()
	var out := ALPHABET[_signal_path(c)]
	letter_encoded.emit(letter.to_upper(), out, get_positions())
	return out


## Lettres A–Z d'un texte libre : majuscules, accents retirés (é → E, œ → OE, ß → SS),
## le reste (espaces, chiffres, ponctuation) supprimé.
static func letters_only(text: String) -> String:
	const FOLD := {"À": "A", "Â": "A", "Ä": "A", "Á": "A", "Ã": "A", "Å": "A", "Ç": "C",
		"É": "E", "È": "E", "Ê": "E", "Ë": "E", "Î": "I", "Ï": "I", "Í": "I", "Ì": "I",
		"Ô": "O", "Ö": "O", "Ó": "O", "Ò": "O", "Õ": "O", "Ù": "U", "Û": "U", "Ü": "U",
		"Ú": "U", "Ÿ": "Y", "Ý": "Y", "Ñ": "N", "Œ": "OE", "Æ": "AE", "ß": "SS"}
	var out := ""
	for ch in text.to_upper():
		if ALPHABET.contains(ch):
			out += ch
		elif FOLD.has(ch):
			out += FOLD[ch]
	return out


## Chiffre (ou déchiffre, c'est la même opération) un texte. Les caractères
## hors A–Z sont ignorés.
func encode(text: String) -> String:
	var out := ""
	for ch in text.to_upper():
		if ALPHABET.contains(ch):
			out += press_key(ch)
	return out


## Avancement des rotors, avant chaque passage du courant :
##  - le rotor de droite avance toujours ;
##  - le rotor du milieu avance si celui de droite est sur son encoche,
##    OU s'il est lui-même sur son encoche (double pas) ;
##  - le rotor de gauche avance si celui du milieu est sur son encoche.
func step_rotors() -> void:
	var middle_at_notch := _at_notch(1)
	var right_at_notch := _at_notch(2)
	if middle_at_notch:
		_pos[0] = (_pos[0] + 1) % 26
	if middle_at_notch or right_at_notch:
		_pos[1] = (_pos[1] + 1) % 26
	_pos[2] = (_pos[2] + 1) % 26
	positions_changed.emit(get_positions())


## Trajet du courant pour l'indice c (sans avancement des rotors).
## Trajet du courant de la dernière lettre : une entrée par étage traversé,
## {"stage": nom, "in": lettre d'entrée, "out": lettre de sortie} (mode pédagogique).
var last_trace: Array[Dictionary] = []


func _signal_path(c: int) -> int:
	last_trace.clear()
	var board := "Uhr et tableau de connexions" if uhr_enabled else "Tableau de connexions"
	c = _trace(board, c, _entry[c])
	var slot_names := ["gauche", "milieu", "droite"]
	for i in [2, 1, 0]:
		c = _trace("Rotor %s (%s, %s)" % [rotor_names[i], slot_names[i], get_positions()[i]], c, _through_rotor(i, c, _fwd[i]))
	if greek_name != "":
		c = _trace("4e rotor %s (%s)" % [greek_name, get_greek_position()], c, _through_greek(c, _greek_fwd))
	c = _trace("Réflecteur " + reflector_name, c, _reflector[c])
	if greek_name != "":
		c = _trace("4e rotor %s, retour" % greek_name, c, _through_greek(c, _greek_bwd))
	for i in [0, 1, 2]:
		c = _trace("Rotor %s, retour" % rotor_names[i], c, _through_rotor(i, c, _bwd[i]))
	return _trace(board + ", retour", c, _exit[c])


func _trace(stage: String, from: int, to: int) -> int:
	last_trace.append({"stage": stage, "in": ALPHABET[from], "out": ALPHABET[to]})
	return to


func _through_greek(c: int, wiring: PackedInt32Array) -> int:
	var shift := _greek_pos - _greek_ring
	return posmod(wiring[posmod(c + shift, 26)] - shift, 26)


## Passage dans un rotor : décalage = position - bague.
func _through_rotor(i: int, c: int, wiring: PackedInt32Array) -> int:
	var shift := _pos[i] - _rings[i]
	return posmod(wiring[posmod(c + shift, 26)] - shift, 26)


## Vrai si le rotor de l'emplacement i (0 à gauche) a une encoche en face du cliquet voisin.
func at_notch(i: int) -> bool:
	return _at_notch(i)


func _at_notch(i: int) -> bool:
	return _pos[i] in _notches[i]


# --- Validation -------------------------------------------------------------

## Vérifie une liste de paires "AB CD …" : lettres A–Z, chaque lettre au plus une fois.
static func validate_pairs(pairs: String, max_pairs: int) -> String:
	var used := {}
	var list := pairs.to_upper().split(" ", false)
	if list.size() > max_pairs:
		return "Trop de paires (%d, maximum %d)" % [list.size(), max_pairs]
	for p in list:
		if p.length() != 2 or not ALPHABET.contains(p[0]) or not ALPHABET.contains(p[1]):
			return "Paire invalide : « %s »" % p
		if p[0] == p[1]:
			return "Une lettre ne peut pas être reliée à elle-même : « %s »" % p
		for ch in p:
			if used.has(ch):
				return "Lettre utilisée deux fois : %s" % ch
			used[ch] = true
	return ""


## Le 4e rotor et les réflecteurs minces vont ensemble (M4) ; sans 4e rotor, réflecteur
## A, B, C ou D (Enigma I).
static func validate_configuration(greek: String, reflector: String) -> String:
	if greek != "" and not GREEK_ROTORS.has(greek):
		return "4e rotor inconnu : %s" % greek
	if reflector != "D" and not REFLECTORS.has(reflector):
		return "Réflecteur inconnu : %s" % reflector
	if greek != "" and not reflector in THIN_REFLECTORS:
		return "Avec le 4e rotor (M4), il faut un réflecteur mince (B mince ou C mince)."
	if greek == "" and reflector in THIN_REFLECTORS:
		return "Un réflecteur mince ne sert qu'avec un 4e rotor (M4)."
	return ""


## Le réflecteur D exige exactement 12 paires en notation allemande, sans J ni Y.
static func validate_ukw_d_wiring(pairs: String) -> String:
	var err := validate_pairs(pairs, 12)
	if err != "":
		return err
	var list := pairs.to_upper().split(" ", false)
	if list.size() != 12:
		return "Le réflecteur D demande exactement 12 paires (%d données)" % list.size()
	for p in list:
		if p.contains("J") or p.contains("Y"):
			return "J et Y n'existent pas sur le réflecteur D (notation allemande) : « %s »" % p
	return ""


# --- Utilitaires ------------------------------------------------------------

static func _to_letters(a: PackedInt32Array) -> String:
	var s := ""
	for i in a:
		s += ALPHABET[i]
	return s


static func _identity() -> PackedInt32Array:
	var a := PackedInt32Array()
	for i in 26:
		a.append(i)
	return a


static func _parse_wiring(w: String) -> PackedInt32Array:
	var a := PackedInt32Array()
	for ch in w:
		a.append(ALPHABET.find(ch))
	return a


static func _invert(w: PackedInt32Array) -> PackedInt32Array:
	var inv := PackedInt32Array()
	inv.resize(26)
	for i in 26:
		inv[w[i]] = i
	return inv


## Câblage du réflecteur D dans l'alphabet du courant, depuis les paires en notation
## allemande, plus la paire fixe B–O.
static func _ukw_d_from_pairs(pairs: String) -> PackedInt32Array:
	var r := _identity()
	var list := PackedStringArray()
	for p in pairs.to_upper().split(" ", false):
		list.append(german_to_bletchley(p[0]) + german_to_bletchley(p[1]))
	list.append(UKW_D_FIXED_PAIR)
	for p in list:
		var a := ALPHABET.find(p[0])
		var b := ALPHABET.find(p[1])
		r[a] = b
		r[b] = a
	return r


## Lettre du réflecteur D : notation allemande -> notation de Bletchley (alphabet du courant).
static func german_to_bletchley(letter: String) -> String:
	return UKW_D_BLETCHLEY[UKW_D_GERMAN.find(letter)]


## Inverse : notation de Bletchley -> allemande ("" pour B et O, la paire fixe).
static func bletchley_to_german(letter: String) -> String:
	var i := UKW_D_BLETCHLEY.find(letter)
	return UKW_D_GERMAN[i] if i >= 0 else ""


## Accepte "BUL" ou [2, 21, 12] (numérotation 1–26 des bagues historiques).
static func _letters_or_numbers(v) -> PackedInt32Array:
	var out := PackedInt32Array()
	if v is String:
		assert(v.length() == 3, "Il faut 3 lettres")
		for ch in v.to_upper():
			assert(ALPHABET.contains(ch), "Lettre invalide : %s" % ch)
			out.append(ALPHABET.find(ch))
	else:
		assert(v.size() == 3, "Il faut 3 valeurs")
		for n in v:
			assert(n >= 1 and n <= 26, "Valeur hors de 1–26 : %d" % n)
			out.append(n - 1)
	return out
