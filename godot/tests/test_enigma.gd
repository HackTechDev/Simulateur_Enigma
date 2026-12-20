# Tests de la logique de chiffrement (étape 3), sans 3D.
# Lancer : Godot --headless --path godot --script res://tests/test_enigma.gd
# Code de sortie 0 si tout passe, 1 sinon.
extends SceneTree

const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

var _passed := 0
var _failed := 0


func _init() -> void:
	test_reference_aaaaa()
	test_double_step()
	test_barbarossa_1941()
	test_reciprocity_and_no_self_encryption()
	test_ukw_d()
	test_plugboard_validation()
	test_signals()
	print("\n%d réussis, %d échoués" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(name: String, got, expected) -> void:
	if got == expected:
		_passed += 1
		print("  OK    ", name)
	else:
		_failed += 1
		print("  ÉCHEC ", name, "\n        obtenu  : ", got, "\n        attendu : ", expected)


func make(rotors: PackedStringArray, reflector: String, rings, positions: String, plugs := "") -> EnigmaMachine:
	var m := EnigmaMachine.new()
	m.set_rotors(rotors)
	m.set_reflector(reflector)
	m.set_rings(rings)
	m.set_positions(positions)
	m.set_plugboard(plugs)
	return m


## Vecteur classique : rotors I-II-III, UKW-B, bagues AAA, départ AAA, sans fiches.
func test_reference_aaaaa() -> void:
	print("Vecteur de référence AAAAA")
	var m := make(["I", "II", "III"], "B", "AAA", "AAA")
	check("AAAAA -> BDZGO", m.encode("AAAAA"), "BDZGO")
	check("positions après 5 touches", m.get_positions(), "AAF")


## Double pas : I-II-III depuis ADU, le rotor du milieu avance deux fois de suite.
func test_double_step() -> void:
	print("Double pas du rotor du milieu")
	var m := make(["I", "II", "III"], "B", "AAA", "ADU")
	var seen := PackedStringArray()
	for i in 4:
		m.press_key("A")
		seen.append(m.get_positions())
	check("ADU -> ADV, AEW, BFX, BFY", " ".join(seen), "ADV AEW BFX BFY")


## Message réel de l'opération Barbarossa (1941), largement publié.
## Rotors II IV V, bagues 02 21 12 (B U L), fiches AV BS CG DL FU HZ IN KM OW RX, départ BLA.
func test_barbarossa_1941() -> void:
	print("Message Barbarossa 1941")
	var cipher := ("EDPUD NRGYS ZRCXN UYTPO MRMBO FKTBZ REZKM LXLVE FGUEY SIOZV EQMIK UBPMM YLKLT TDEIS "
		+ "MDICA GYKUA CTCDO MOHWX MUUIA UBSTS LRNBZ SZWNR FXWFY SSXJZ VIJHI DISHP RKLKA YUPAD "
		+ "TXQSP INQMA TLPIF SVKDA SCTAC DPBOP VHJK")
	var plain := ("AUFKL XABTE ILUNG XVONX KURTI NOWAX KURTI NOWAX NORDW ESTLX SEBEZ XSEBE ZXUAF FLIEG "
		+ "ERSTR ASZER IQTUN GXDUB ROWKI XDUBR OWKIX OPOTS CHKAX OPOTS CHKAX UMXEI NSAQT DREIN "
		+ "ULLXU HRANG ETRET ENXAN GRIFF XINFX RGTX")
	var m := make(["II", "IV", "V"], "B", [2, 21, 12], "BLA", "AV BS CG DL FU HZ IN KM OW RX")
	check("déchiffrement", m.encode(cipher), plain.replace(" ", ""))


## Propriétés : chiffrer deux fois redonne le texte ; aucune lettre ne se chiffre en elle-même.
func test_reciprocity_and_no_self_encryption() -> void:
	print("Réciprocité et absence d'auto-chiffrement")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1941
	seed(1941)  # shuffle() utilise le générateur global
	var names := ["I", "II", "III", "IV", "V"]
	for reflector in ["B", "C", "D"]:
		var ok_recip := true
		var ok_self := true
		for trial in 20:
			names.shuffle()
			var rotors := PackedStringArray(names.slice(0, 3))
			var rings := _random_letters(rng, 3)
			var start := _random_letters(rng, 3)
			var plugs := _random_pairs(rng, 10)
			var text := _random_letters(rng, 300)
			var enc := make(rotors, reflector, rings, start, plugs).encode(text)
			if make(rotors, reflector, rings, start, plugs).encode(enc) != text:
				ok_recip = false
			for i in text.length():
				if text[i] == enc[i]:
					ok_self = false
		check("réflecteur %s : déchiffrer(chiffrer(x)) == x" % reflector, ok_recip, true)
		check("réflecteur %s : aucune lettre ne donne elle-même" % reflector, ok_self, true)


## Réflecteur D : 12 paires réglables + paire fixe J–Y, et validation des saisies.
func test_ukw_d() -> void:
	print("Réflecteur D programmable")
	var m := EnigmaMachine.new()
	check("câblage par défaut valide", EnigmaMachine.validate_ukw_d_wiring(EnigmaMachine.UKW_D_DEFAULT), "")
	check("câblage personnalisé accepté", m.set_ukw_d_wiring("AZ BX CW DV EU FT GS HR IQ KP LO MN"), "")
	m.set_reflector("D")
	var r := m._reflector
	var involution := true
	var fixed_point := false
	for i in 26:
		if r[r[i]] != i:
			involution = false
		if r[i] == i:
			fixed_point = true
	check("involution (A->Z implique Z->A)", involution, true)
	check("aucune lettre reliée à elle-même", fixed_point, false)
	check("paire fixe J<->Y", ALPHABET[r[ALPHABET.find("J")]] + ALPHABET[r[ALPHABET.find("Y")]], "YJ")
	check("paire choisie A<->Z", ALPHABET[r[0]], "Z")
	check("refus : paire avec J", m.set_ukw_d_wiring("AJ BX CW DV EU FT GS HR IQ KP LO MN") != "", true)
	check("refus : 11 paires", m.set_ukw_d_wiring("AZ BX CW DV EU FT GS HR IQ KP LO") != "", true)
	check("refus : lettre en double", m.set_ukw_d_wiring("AZ AX CW DV EU FT GS HR IQ KP LO MN") != "", true)
	check("un refus ne change pas le câblage", m.get_ukw_d_wiring(), "AZ BX CW DV EU FT GS HR IQ KP LO MN")
	# Changer le câblage D change bien le chiffrement.
	var a := make(["I", "II", "III"], "D", "AAA", "AAA").encode("HELLOWORLD")
	var m2 := make(["I", "II", "III"], "D", "AAA", "AAA")
	m2.set_ukw_d_wiring("AZ BX CW DV EU FT GS HR IQ KP LO MN")
	check("autre câblage D -> autre chiffrement", m2.encode("HELLOWORLD") != a, true)


func test_plugboard_validation() -> void:
	print("Tableau de connexions")
	var m := EnigmaMachine.new()
	check("10 paires acceptées", m.set_plugboard("AV BS CG DL FU HZ IN KM OW RX"), "")
	check("lecture des paires", m.get_plugboard(), "AV BS CG DL FU HZ IN KM OW RX")
	check("refus : lettre en double", m.set_plugboard("AB AC") != "", true)
	check("refus : lettre seule", m.set_plugboard("A") != "", true)
	check("refus : lettre reliée à elle-même", m.set_plugboard("AA") != "", true)
	check("refus : caractère invalide", m.set_plugboard("A1") != "", true)
	check("un refus ne change pas le tableau", m.get_plugboard(), "AV BS CG DL FU HZ IN KM OW RX")
	check("tableau vide accepté", m.set_plugboard(""), "")


## Les signaux serviront à la 3D (étape 4) : lampe à allumer, rotors à tourner.
func test_signals() -> void:
	print("Signaux pour la 3D")
	var m := make(["I", "II", "III"], "B", "AAA", "AAA")
	var events := []
	m.letter_encoded.connect(func(i, o, p): events.append([i, o, p]))
	m.press_key("a")
	check("letter_encoded(entrée, lampe, positions)", events, [["A", "B", "AAB"]])


func _random_letters(rng: RandomNumberGenerator, n: int) -> String:
	var s := ""
	for i in n:
		s += ALPHABET[rng.randi_range(0, 25)]
	return s


func _random_pairs(rng: RandomNumberGenerator, n: int) -> String:
	var letters := []
	for ch in ALPHABET:
		letters.append(ch)
	# Mélange déterministe (Fisher-Yates avec notre générateur).
	for i in range(letters.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = letters[i]
		letters[i] = letters[j]
		letters[j] = t
	var pairs := PackedStringArray()
	for i in n:
		pairs.append(letters[2 * i] + letters[2 * i + 1])
	return " ".join(pairs)
