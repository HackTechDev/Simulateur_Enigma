# Réglages de la machine écrits en une ligne, pour les partager par lien.
#
# Format : clé=valeur séparées par « & » (adresse web, après le #) ou « ; » (--settings).
# Dans les valeurs, « - », « + » et « _ » valent des espaces, et l'encodage URL (%20) est
# accepté. Exemple :
#   #rotors=II-IV-V&rings=BUL&positions=BLA&reflector=B&plugs=AV-BS-CE
# Clés : rotors, rings, positions, reflector, plugboard (ou plugs), ukw_d (ou ukw), greek,
# greek_ring, greek_position, uhr (oui/non), uhr_position. Voir apply_settings. Un lien peut
# aussi porter un message chiffré : text (voir received_message.gd).
class_name SettingsCode
extends RefCounted

const ALIASES := {"plugs": "plugboard", "ukw": "ukw_d", "pos": "positions", "ring": "rings"}


## Lit une ligne de réglages ; le dictionnaire va tel quel à controller.apply_settings().
static func parse(text: String) -> Dictionary:
	var st := {}
	# Une adresse entière ou une option --settings, collées telles quelles, conviennent aussi.
	text = text.strip_edges().get_slice("#", text.get_slice_count("#") - 1)
	text = text.trim_prefix("--settings").replace("\"", "").strip_edges()
	for kv in text.replace(";", "&").split("&", false):
		var eq := kv.find("=")
		if eq < 0:
			continue
		var key := kv.substr(0, eq).strip_edges().uri_decode().to_lower()
		var value := kv.substr(eq + 1).uri_decode()
		for sep in ["-", "+", "_"]:
			value = value.replace(sep, " ")
		value = " ".join(value.split(" ", false))
		key = ALIASES.get(key, key)
		if key in ["rotors", "rings", "positions", "plugboard", "ukw_d", "greek_ring", "greek_position", "text"]:
			value = value.to_upper()
		if key == "reflector":
			value = value.substr(0, 1).to_upper() + value.substr(1).to_lower()
		if key == "greek":
			value = value.capitalize()
		st[key] = value
	if st.has("rotors"):
		st.rotors = (st.rotors as String).split(" ", false)
	return st


## Complète une ligne avec ce que encode() omet : sans câble ni accessoire.
static func complete(st: Dictionary) -> Dictionary:
	var full := {"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA", "positions": "AAA",
		"reflector": "B", "plugboard": "", "greek": "", "greek_ring": "A", "greek_position": "A",
		"uhr": "non", "uhr_position": "0"}
	full.merge(st, true)
	return full


## Vrai pour une ligne telle qu'en écrit encode() : ce qui n'y est pas est alors à sa valeur
## par défaut (aucun câble, pas de 4e rotor), et non « inchangé » comme dans une ligne partielle.
static func is_full(st: Dictionary) -> bool:
	return st.has_all(["rotors", "rings", "positions", "reflector"])


## Même ligne, rotors avancés de `letters` frappes (début d'un ruban coupé).
static func advanced(line: String, letters: int) -> String:
	if line == "" or letters <= 0:
		return line
	var m := machine(parse(line))
	for i in letters:
		m.step_rotors()
	return encode(m)


## Machine réglée selon une ligne valide.
static func machine(st: Dictionary) -> EnigmaMachine:
	st = complete(st)
	var m := EnigmaMachine.new()
	m.set_rotors(PackedStringArray(st.rotors))
	m.set_rings(st.rings)
	m.set_greek(st.greek)
	m.set_greek_ring(st.greek_ring)
	m.set_greek_position(st.greek_position)
	if st.has("ukw_d"):
		m.set_ukw_d_wiring(st.ukw_d)
	m.set_reflector(st.reflector)
	m.set_plugboard(st.plugboard)
	m.set_uhr(st.uhr == "oui", int(st.uhr_position))
	m.set_positions(st.positions)
	return m


## Ligne de réglages de l'état courant (sans # ; séparateur « & »). Les valeurs par défaut
## des réglages facultatifs (4e rotor, réflecteur D, Uhr) sont omises.
static func encode(enigma: EnigmaMachine) -> String:
	var parts := PackedStringArray()
	parts.append("rotors=" + "-".join(enigma.rotor_names))
	parts.append("rings=" + enigma.get_rings())
	parts.append("positions=" + enigma.get_positions())
	parts.append("reflector=" + enigma.reflector_name.replace(" ", "-"))
	if enigma.greek_name != "":
		parts.append("greek=" + enigma.greek_name)
		parts.append("greek_ring=" + enigma.get_greek_ring())
		parts.append("greek_position=" + enigma.get_greek_position())
	if enigma.reflector_name == "D":
		parts.append("ukw=" + enigma.get_ukw_d_wiring().replace(" ", "-"))
	var plugs := enigma.get_plugboard()
	if plugs != "":
		parts.append("plugs=" + plugs.replace(" ", "-"))
	if enigma.uhr_enabled:
		parts.append("uhr=oui")
		parts.append("uhr_position=%d" % enigma.uhr_position)
	return "&".join(parts)
