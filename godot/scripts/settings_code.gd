# Réglages de la machine écrits en une ligne, pour les partager par lien.
#
# Format : clé=valeur séparées par « & » (adresse web, après le #) ou « ; » (--settings).
# Dans les valeurs, « - », « + » et « _ » valent des espaces, et l'encodage URL (%20) est
# accepté. Exemple :
#   #rotors=II-IV-V&rings=BUL&positions=BLA&reflector=B&plugs=AV-BS-CE
# Clés : rotors, rings, positions, reflector, plugboard (ou plugs), ukw_d (ou ukw), greek,
# greek_ring, greek_position, uhr (oui/non), uhr_position. Voir apply_settings.
class_name SettingsCode
extends RefCounted

const ALIASES := {"plugs": "plugboard", "ukw": "ukw_d", "pos": "positions", "ring": "rings"}


## Lit une ligne de réglages ; le dictionnaire va tel quel à controller.apply_settings().
static func parse(text: String) -> Dictionary:
	var st := {}
	text = text.strip_edges().trim_prefix("#")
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
		if key in ["rotors", "rings", "positions", "plugboard", "ukw_d", "greek_ring", "greek_position"]:
			value = value.to_upper()
		if key == "reflector":
			value = value.substr(0, 1).to_upper() + value.substr(1).to_lower()
		if key == "greek":
			value = value.capitalize()
		st[key] = value
	if st.has("rotors"):
		st.rotors = (st.rotors as String).split(" ", false)
	return st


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
