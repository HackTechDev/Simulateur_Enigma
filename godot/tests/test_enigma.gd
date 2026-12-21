# Tests de la logique de chiffrement (étape 3, puis M4, rotors VI–VIII, réflecteurs A et D,
# Uhr, messages historiques et carnet de clés), sans 3D.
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
	test_rotors_vi_to_viii()
	test_m4()
	test_ukw_d_reference_1945()
	test_historical_messages()
	test_uhr()
	test_key_sheet()
	test_settings_code()
	test_shared_sheet()
	test_letters_only()
	test_trace()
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


## Réflecteur D : 12 paires réglables (notation allemande) + paire fixe B–O (notation de
## Bletchley, l'alphabet du courant), et validation des saisies.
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
	check("paire fixe B<->O (Bletchley)", ALPHABET[r[ALPHABET.find("B")]] + ALPHABET[r[ALPHABET.find("O")]], "OB")
	check("paire allemande A-Z = A<->C (Bletchley)", ALPHABET[r[0]], "C")
	check("conversion allemand -> Bletchley", EnigmaMachine.german_to_bletchley("B") + EnigmaMachine.german_to_bletchley("Z"), "ZC")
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


## Rotors VI à VIII : deux encoches (Z et M), donc le rotor voisin avance deux fois par tour.
func test_rotors_vi_to_viii() -> void:
	print("Rotors VI, VII et VIII (deux encoches)")
	var m := make(["I", "II", "VI"], "B", "AAA", "AAL")
	var seen := PackedStringArray()
	for i in 3:
		m.press_key("A")
		seen.append(m.get_positions())
	check("encoche M du rotor VI : AAL -> AAM -> ABN", " ".join(seen), "AAM ABN ABO")
	m.set_positions("AAY")
	seen.clear()
	for i in 3:
		m.press_key("A")
		seen.append(m.get_positions())
	check("encoche Z du rotor VI : AAY -> AAZ -> ABA", " ".join(seen), "AAZ ABA ABB")
	var d := make(["I", "VII", "III"], "B", "AAA", "ALV")
	seen.clear()
	for i in 3:
		d.press_key("A")
		seen.append(d.get_positions())
	check("double pas du rotor VII au milieu (encoche M)", " ".join(seen), "AMW BNX BNY")
	for r in ["VI", "VII", "VIII"]:
		var x := make(["I", "II", r], "C", "CDE", "XYZ", "AB CD")
		var c := x.encode("REZIPROZITAET")
		x.set_positions("XYZ")
		check("rotor %s réciproque" % r, x.encode(c), "REZIPROZITAET")


## M4 : 4e rotor fin (Beta, Gamma) et réflecteurs minces.
func test_m4() -> void:
	print("Machine M4 (Kriegsmarine)")
	var text := "UBOOTMELDUNGVONDERBISKAYA"
	var m3 := make(["I", "II", "III"], "B", "AAA", "AAA")
	var m4 := make(["I", "II", "III"], "B mince", "AAA", "AAA")
	m4.set_greek("Beta")
	check("Beta en A + B mince = réflecteur B (compatibilité M3)", m4.encode(text), m3.encode(text))
	var m3c := make(["I", "II", "III"], "C", "AAA", "AAA")
	var m4c := make(["I", "II", "III"], "C mince", "AAA", "AAA")
	m4c.set_greek("Gamma")
	check("Gamma en A + C mince = réflecteur C", m4c.encode(text), m3c.encode(text))
	var g := make(["I", "II", "III"], "B mince", "AAA", "AAA")
	g.set_greek("Beta")
	g.set_greek_position("Q")
	var c := g.encode(text)
	check("le 4e rotor change le chiffrement", c != m3.encode(text), true)
	check("le 4e rotor ne tourne pas", g.get_greek_position(), "Q")
	g.set_positions("AAA")
	check("M4 réciproque", g.encode(c), text)
	check("refus : 4e rotor sans réflecteur mince", EnigmaMachine.validate_configuration("Beta", "B") != "", true)
	check("refus : réflecteur mince sans 4e rotor", EnigmaMachine.validate_configuration("", "C mince") != "", true)
	check("accepté : Gamma + C mince", EnigmaMachine.validate_configuration("Gamma", "C mince"), "")


## Vecteur de référence du réflecteur D : message de la Luftwaffe du 11 mars 1945, 2e partie,
## clé retrouvée par Ostwald et Weierud (Cryptologia, 2016) : D 125 plx, fiches AJ CP DO FU
## GI MX QZ RW SV TY, câblage AF BO CW DU EL GQ HY IS JR KT MZ NV PX (notation de Bletchley).
func test_ukw_d_reference_1945() -> void:
	print("Réflecteur D : message de 1945")
	var m := make(["I", "II", "V"], "D", "PLX", "HUW", "AJ CP DO FU GI MX QZ RW SV TY")
	check("câblage allemand accepté", m.set_ukw_d_wiring("AV EZ GX PW LU CT IS KR HQ BO FN DM"), "")
	var bp := ""
	for pair in "AF BO CW DU EL GQ HY IS JR KT MZ NV PX".split(" "):
		bp += ALPHABET[m._reflector[ALPHABET.find(pair[0])]]
	check("même câblage en notation de Bletchley", bp, "FOWULQYSRTZVX")
	check("indicateur : XNG en HUW donne la clé REJ", m.encode("XNG"), "REJ")
	var msg: Dictionary = HistoricalMessages.MESSAGES.filter(func(x): return x.id == "ukw_d_1945")[0]
	m.set_positions("REJ")
	var plain := m.encode(msg.cipher)
	check("début du texte : ZWEITENS JAGDEINSATZ", plain.left(19), "ZWEITENSJAGDEINSATZ")
	check("position finale SNZ (notée sur le formulaire)", m.get_positions(), "SNZ")


## Chaque message de la bibliothèque se déchiffre avec ses réglages.
func test_historical_messages() -> void:
	print("Messages historiques")
	for msg in HistoricalMessages.MESSAGES:
		var st: Dictionary = msg.settings
		var m := EnigmaMachine.new()
		m.set_rotors(PackedStringArray(st.rotors))
		m.set_greek(st.get("greek", ""))
		m.set_greek_ring(st.get("greek_ring", "A"))
		m.set_greek_position(st.get("greek_position", "A"))
		m.set_rings(st.rings)
		if st.has("ukw_d"):
			m.set_ukw_d_wiring(st.ukw_d)
		m.set_reflector(st.reflector)
		m.set_plugboard(st.plugboard)
		m.set_positions(st.positions)
		check(msg.title, m.encode(msg.cipher), msg.plain.replace(" ", ""))


## Uhr : 40 positions ; en 00, identique aux fiches ordinaires ; la machine reste réciproque.
func test_uhr() -> void:
	print("Uhr")
	var pairs := "AZ BN GI KL PC ED QT HV MF JR"
	var text := "GEHEIMEKOMMANDOSACHE"
	var plain := make(["I", "II", "III"], "B", "AAA", "AAA", pairs)
	var uhr := make(["I", "II", "III"], "B", "AAA", "AAA", pairs)
	check("Uhr activée", uhr.set_uhr(true, 0), "")
	check("position 00 = fiches ordinaires", uhr.encode(text), plain.encode(text))
	var e := EnigmaMachine.new()
	check("refus : Uhr sans 10 paires", e.set_uhr(true, 0) != "", true)
	var reciprocal := PackedInt32Array()
	var all_bijective := true
	var all_machine_reciprocal := true
	for p in 40:
		var m := make(["I", "II", "III"], "B", "AAA", "AAA", pairs)
		m.set_uhr(true, p)
		var seen := {}
		var involution := true
		for i in 26:
			seen[m._entry[i]] = true
			if m._entry[m._entry[i]] != i:
				involution = false
		if seen.size() != 26:
			all_bijective = false
		if involution:
			reciprocal.append(p)
		var c := m.encode(text)
		m.set_positions("AAA")
		if m.encode(c) != text:
			all_machine_reciprocal = false
	check("bijection à chaque position", all_bijective, true)
	check("substitution réciproque toutes les 4 positions", reciprocal, PackedInt32Array([0, 4, 8, 12, 16, 20, 24, 28, 32, 36]))
	check("la machine reste réciproque à toutes les positions", all_machine_reciprocal, true)
	# Exemple de Crypto Museum, position 03 : 1a (A) -> 5b (C), 5b -> 4a (K).
	var m3 := make(["I", "II", "III"], "B", "AAA", "AAA", pairs)
	m3.set_uhr(true, 3)
	check("position 03 : A (1a) vers C (5b)", ALPHABET[m3._entry[0]], "C")
	check("position 03 : C (5b) vers K (4a)", ALPHABET[m3._entry[2]], "K")
	var u := make(["I", "II", "III"], "B", "AAA", "AAA", pairs)
	u.set_uhr(true, 27)
	check("une autre position change le chiffrement", u.encode(text) != make(["I", "II", "III"], "B", "AAA", "AAA", pairs).encode(text), true)
	u.set_plugboard("AB CD")
	check("moins de 10 câbles : Uhr désactivée", u.uhr_enabled, false)


## Carnet de clés : 31 jours valides, du 31 au 1er, reproductible avec la même graine.
func test_key_sheet() -> void:
	print("Carnet de clés")
	var sheet := KeySheet.generate(1941)
	check("31 jours", sheet.size(), 31)
	check("du 31 au 1er", [sheet[0].day, sheet[30].day], [31, 1])
	var valid := true
	for e in sheet:
		var r: PackedStringArray = e.rotors
		if r.size() != 3 or r[0] == r[1] or r[0] == r[2] or r[1] == r[2]:
			valid = false
		if EnigmaMachine.validate_pairs(e.plugboard, 13) != "" or e.plugboard.split(" ").size() != 10:
			valid = false
		if e.groups.size() != 4:
			valid = false
	check("rotors distincts, 10 câbles valides, 4 Kenngruppen", valid, true)
	check("même graine, même carnet", KeySheet.format_line(KeySheet.generate(1941)[5]), KeySheet.format_line(sheet[5]))
	check("autre graine, autre carnet", KeySheet.format_line(KeySheet.generate(1942)[0]) != KeySheet.format_line(sheet[0]), true)
	var st := KeySheet.settings_for(sheet[0])
	check("réglages du jour : 3 lettres de bagues", st.rings.length(), 3)


func test_shared_sheet() -> void:
	print("Carnet de clés commun")
	var a := KeySheet.shared_seed("Forêt noire", 1941, 7)
	# Valeur figée : si elle change, deux versions du simulateur ne s'entendent plus.
	check("graine stable", a, 2879814946059421196)
	check("casse, accents et espaces sans effet", KeySheet.shared_seed(" foret  NOIRE", 1941, 7), a)
	check("autre mois, autre carnet", KeySheet.shared_seed("Forêt noire", 1941, 8) != a, true)
	check("autre mot de passe, autre carnet", KeySheet.shared_seed("Forêt noire 2", 1941, 7) != a, true)
	check("mot de passe vide refusé", KeySheet.shared_seed("  ", 1941, 7), 0)
	check("tirage stable", KeySheet.format_line(KeySheet.generate(a)[0]), "31 | I II III    | 02 26 09 | TH VQ RC NG MI BS WO UJ YL EA | FNQ ERF BDP JLL")


func test_settings_code() -> void:
	print("Réglages dans l'adresse")
	var st := SettingsCode.parse("#rotors=II-IV-V&rings=bul&positions=BLA&reflector=b-mince&plugs=AV+BS%20CE&greek=beta")
	check("adresse : rotors", st.rotors, PackedStringArray(["II", "IV", "V"]))
	check("adresse : bagues en majuscules", st.rings, "BUL")
	check("adresse : réflecteur mince", st.reflector, "B mince")
	check("adresse : fiches (-, + et %20)", st.plugboard, "AV BS CE")
	check("adresse : 4e rotor", st.greek, "Beta")
	check("--settings : séparateur ;", SettingsCode.parse("rotors=I II III;plugboard=AB CD").plugboard, "AB CD")
	# Aller-retour : une machine réglée, encodée, relue, donne le même chiffrement.
	var a := make(["IV", "II", "V"], "D", "CQL", "XRP", "AV BS CE DL FU HZ IN KM OW RX")
	a.set_uhr(true, 27)
	var code := SettingsCode.encode(a)
	var b := EnigmaMachine.new()
	var p := SettingsCode.parse(code)
	b.set_rotors(p.rotors)
	b.set_rings(p.rings)
	b.set_positions(p.positions)
	b.set_ukw_d_wiring(p.ukw_d)
	b.set_reflector(p.reflector)
	b.set_plugboard(p.plugboard)
	b.set_uhr(p.uhr == "oui", int(p.uhr_position))
	check("aller-retour : même chiffrement", b.encode("ENIGMAREGLAGEPARTAGE"), a.encode("ENIGMAREGLAGEPARTAGE"))
	check("pas de 4e rotor ni d'Uhr par défaut", SettingsCode.encode(EnigmaMachine.new()), "rotors=I-II-III&rings=AAA&positions=AAA&reflector=B")


func test_letters_only() -> void:
	print("Texte libre")
	check("accents, ligatures, ponctuation", EnigmaMachine.letters_only("Où ça ? Œuvre 42, Straße !"), "OUCAOEUVRESTRASSE")


func test_trace() -> void:
	print("Trajet du courant")
	var m := make(["I", "II", "III"], "B", "AAA", "AAA", "AB")
	m.set_greek("Beta")
	m.set_reflector("B mince")
	var out := m.press_key("A")
	check("M4 : 11 étages", m.last_trace.size(), 11)
	check("entrée par le tableau (A -> B)", [m.last_trace[0].in, m.last_trace[0].out], ["A", "B"])
	check("sortie = lettre chiffrée", m.last_trace[-1].out, out)

