# Machine Enigma à 3 rotors (Wehrmacht / Luftwaffe, « Enigma I »), indépendante de la 3D.
#
# Chemin du courant pour une touche :
#   clavier -> tableau de connexions -> ETW (identité) -> rotor droit -> milieu -> gauche
#   -> réflecteur -> gauche -> milieu -> droit -> ETW -> tableau de connexions -> lampe
#
# Les rotors avancent AVANT le passage du courant, avec le double pas du rotor du milieu.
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
}

## Réflecteurs fixes historiques.
const REFLECTORS := {
	"B": "YRUHQSLDPXNGOKMIEBFZCWVJAT",
	"C": "FVPJIAOYEDRZXWGCTKUQSBNMHL",
}

## Réflecteur D (UKW-D) : recâblable. En notation de Bletchley, la paire J–Y est fixe
## (B–O en notation allemande) ; l'opérateur choisit les 12 autres paires.
const UKW_D_FIXED_PAIR := "JY"
## Câblage d'exemple pour le réflecteur D (12 paires, sans J ni Y).
const UKW_D_DEFAULT := "AC BZ DF EG HK IL MN OP QR ST UV WX"

var rotor_names: PackedStringArray = ["I", "II", "III"]   # gauche, milieu, droite
var reflector_name := "B"                                  # "B", "C" ou "D"

var _fwd: Array[PackedInt32Array] = []    # câblage aller de chaque rotor
var _bwd: Array[PackedInt32Array] = []    # câblage retour (inverse)
var _notches: Array[PackedInt32Array] = []
var _rings := PackedInt32Array([0, 0, 0])      # Ringstellung (0 = A / 01)
var _pos := PackedInt32Array([0, 0, 0])        # lettre visible dans chaque fenêtre
var _reflector := PackedInt32Array()
var _plugboard := PackedInt32Array()
var _ukw_d_pairs := UKW_D_DEFAULT


func _init() -> void:
	_plugboard = _identity()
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


## Choisit le réflecteur : "B", "C" ou "D" (câblage D réglé par set_ukw_d_wiring).
func set_reflector(name: String) -> void:
	assert(name == "D" or REFLECTORS.has(name), "Réflecteur inconnu : %s" % name)
	reflector_name = name
	if name == "D":
		_reflector = _ukw_d_from_pairs(_ukw_d_pairs)
	else:
		_reflector = _parse_wiring(REFLECTORS[name])


## Câble le réflecteur D : 12 paires séparées par des espaces, sans J ni Y,
## ex. "AC BZ DF EG HK IL MN OP QR ST UV WX". Renvoie une erreur lisible, ou "" si valide.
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
	_plugboard = _identity()
	for p in pairs.to_upper().split(" ", false):
		var a := ALPHABET.find(p[0])
		var b := ALPHABET.find(p[1])
		_plugboard[a] = b
		_plugboard[b] = a
	return ""


func get_plugboard() -> String:
	var out := PackedStringArray()
	for i in 26:
		if _plugboard[i] > i:
			out.append(ALPHABET[i] + ALPHABET[_plugboard[i]])
	return " ".join(out)


# --- Chiffrement ------------------------------------------------------------

## Appuie sur une touche : fait avancer les rotors puis renvoie la lettre allumée.
func press_key(letter: String) -> String:
	var c := ALPHABET.find(letter.to_upper())
	assert(c >= 0, "Lettre invalide : %s" % letter)
	step_rotors()
	var out := ALPHABET[_signal_path(c)]
	letter_encoded.emit(letter.to_upper(), out, get_positions())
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
func _signal_path(c: int) -> int:
	c = _plugboard[c]
	for i in [2, 1, 0]:
		c = _through_rotor(i, c, _fwd[i])
	c = _reflector[c]
	for i in [0, 1, 2]:
		c = _through_rotor(i, c, _bwd[i])
	return _plugboard[c]


## Passage dans un rotor : décalage = position - bague.
func _through_rotor(i: int, c: int, wiring: PackedInt32Array) -> int:
	var shift := _pos[i] - _rings[i]
	return posmod(wiring[posmod(c + shift, 26)] - shift, 26)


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


## Le réflecteur D exige exactement 12 paires, sans J ni Y (paire fixe).
static func validate_ukw_d_wiring(pairs: String) -> String:
	var err := validate_pairs(pairs, 12)
	if err != "":
		return err
	var list := pairs.to_upper().split(" ", false)
	if list.size() != 12:
		return "Le réflecteur D demande exactement 12 paires (%d données)" % list.size()
	for p in list:
		if p.contains("J") or p.contains("Y"):
			return "J et Y forment la paire fixe du réflecteur D : « %s »" % p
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


static func _ukw_d_from_pairs(pairs: String) -> PackedInt32Array:
	var r := _identity()
	for p in (pairs.to_upper() + " " + UKW_D_FIXED_PAIR).split(" ", false):
		var a := ALPHABET.find(p[0])
		var b := ALPHABET.find(p[1])
		r[a] = b
		r[b] = a
	return r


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
