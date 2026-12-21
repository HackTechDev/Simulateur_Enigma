# Carnet de clés au format d'époque (« Maschinenschlüssel ») : une ligne par jour du mois,
# du dernier au premier jour comme sur les feuilles originales, qu'on découpait au fil du
# mois. Chaque jour : Walzenlage (ordre des rotors), Ringstellung (bagues, en nombres),
# Steckerverbindungen (10 câbles) et Kenngruppen (4 groupes de 3 lettres, qui permettaient
# au destinataire de reconnaître la clé utilisée).
class_name KeySheet
extends RefCounted

const ROMAN := ["I", "II", "III", "IV", "V"]
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"


## Génère un carnet de `days` jours. La même graine redonne le même carnet.
static func generate(seed_value: int, days := 31) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var sheet := []
	for day in range(days, 0, -1):
		var rotors := ROMAN.duplicate()
		_shuffle(rotors, rng)
		var rings := PackedInt32Array()
		for i in 3:
			rings.append(rng.randi_range(1, 26))
		var letters := []
		for ch in LETTERS:
			letters.append(ch)
		_shuffle(letters, rng)
		var pairs := PackedStringArray()
		for i in 10:
			pairs.append(letters[2 * i] + letters[2 * i + 1])
		var groups := PackedStringArray()
		for i in 4:
			var g := ""
			for j in 3:
				g += LETTERS[rng.randi_range(0, 25)]
			groups.append(g)
		sheet.append({
			"day": day,
			"rotors": PackedStringArray(rotors.slice(0, 3)),
			"rings": rings,
			"plugboard": " ".join(pairs),
			"groups": groups,
		})
	return sheet


## Graine d'un carnet commun : le même mot de passe donne le même carnet à tous, un par mois.
## Majuscules, accents et espaces ne comptent pas. SHA-256 plutôt que hash() : le résultat ne
## dépend ni de la version de Godot ni de la plateforme.
static func shared_seed(password: String, year: int, month: int) -> int:
	var clean := ""
	for ch in password.to_upper():
		var folded := EnigmaMachine.letters_only(ch)
		clean += folded if folded != "" else ch.strip_edges()
	if clean == "":
		return 0
	var digest := ("%s/%04d-%02d" % [clean, year, month]).sha256_buffer()
	return digest.decode_u64(0) & 0x7fffffffffffffff


## Réglages d'un jour, au format de EnigmaMachine / apply_settings (bagues en lettres).
static func settings_for(entry: Dictionary) -> Dictionary:
	var rings := ""
	for n in entry.rings:
		rings += LETTERS[n - 1]
	return {"rotors": entry.rotors, "rings": rings, "reflector": "B", "plugboard": entry.plugboard,
		"greek": "", "uhr": false}


## Une ligne du carnet, en colonnes fixes.
static func format_line(entry: Dictionary) -> String:
	var rings := PackedStringArray()
	for n in entry.rings:
		rings.append("%02d" % n)
	return "%2d | %-11s | %s | %s | %s" % [entry.day, " ".join(entry.rotors), " ".join(rings),
		entry.plugboard, " ".join(entry.groups)]


## Le carnet entier, en texte (pour le presse-papiers).
static func to_text(sheet: Array, title: String) -> String:
	var lines := PackedStringArray([title, "",
		"Tag | Walzenlage  | Ringst.  | Steckerverbindungen           | Kenngruppen",
		"----+-------------+----------+-------------------------------+----------------"])
	for e in sheet:
		lines.append(format_line(e))
	return "\n".join(lines) + "\n"


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
