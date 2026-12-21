# Mode opérateur (piste 59, Ctrl+O) : une journée de 1941 au poste radio. Deux messages à
# déchiffrer et un à chiffrer, avec la feuille de clés du mois. Rien n'est réglé d'avance : le
# joueur cherche la clé du jour, règle la machine à la main (F1 ou dans la 3D), retrouve la clé
# de message et tape le texte. Le compte rendu ne vient qu'une fois le message terminé.
#
# Les journées sont inventées (date, feuille, textes) ; la procédure est celle de 1940–1945,
# comme au chapitre 1 du didacticiel. L'état de l'utilisateur (réglages, ruban, vue) est gardé
# par tutorial.gd et rendu à la fermeture.
class_name OperatorDay
extends PanelContainer

const GOLD := "[color=#ffd24a]%s[/color]"
const RED := "[color=#e5735f]%s[/color]"
const GREEN := "[color=#99e699]%s[/color]"
const MONTHS := {6: "juin", 7: "juillet", 8: "août", 9: "septembre", 10: "octobre", 11: "novembre", 12: "décembre"}
const DAYS := {6: 30, 7: 31, 8: 31, 9: 30, 10: 31, 11: 30, 12: 31}
## Textes : [texte tapé, avec X pour le point et Q pour CH ; sens].
const RECEIVED := [
	["MORGEN KLAR X SIQT GUT", "Demain, temps clair. Bonne visibilité."],
	["NAQSQUB TRIFFT UM ZEHN UHR EIN", "Le ravitaillement arrive à dix heures."],
	["BRUECKE NAQTS GESPERRT", "Pont fermé la nuit."],
	["FUNKSTILLE BIS SEQS UHR", "Silence radio jusqu'à six heures."],
	["LAGE UNVERAENDERT X KEINE VERLUSTE", "Situation inchangée. Aucune perte."],
	["KRAFTSTOFF FUER ZWEI TAGE VORHANDEN", "Il reste du carburant pour deux jours."],
]
const TO_SEND := [
	["MELDUNG ERHALTEN X WIR WARTEN", "Message reçu. Nous attendons."],
	["BITTE UM KARTEN UND BATTERIEN", "Demandons des cartes et des piles."],
	["STRASSE FREI X MARSQ BEGINNT", "Route libre. La marche commence."],
	["LEITUNG REPARIERT X VERBINDUNG GUT", "Ligne réparée. Bonne liaison."],
]
const HOURS := [[6, 8], [11, 14], [18, 21]]
const SHEET_ROWS := 9
const SLOTS := ["gauche", "milieu", "droite"]

var main: Node
var month := 7
var day := 1
var sheet: Array = []
var key := {}                    # réglages du jour, comme KeySheet.settings_for
var messages: Array[Dictionary] = []
var current := -1                # -1 : présentation ; messages.size() : bilan
var reports: Array[Dictionary] = []   # comptes rendus des messages terminés
var _reviewing := false

var _title: Label
var _counter: Label
var _body: RichTextLabel
var _next: Button
var _sheet_button: Button
var _again: Button
var _sheet_box: PanelContainer
var _sheet_text: Label


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", _style())
	position = Vector2(16, 44)
	custom_minimum_size = Vector2(500, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var head := HBoxContainer.new()
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 20)
	_title.add_theme_color_override("font_color", Color(0.95, 0.76, 0.31))
	_counter = Label.new()
	_counter.add_theme_color_override("font_color", Color(0.7, 0.68, 0.62))
	head.add_child(_title)
	head.add_child(_counter)
	box.add_child(head)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "monospace"])
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size = Vector2(500, 0)
	_body.add_theme_font_override("mono_font", mono)
	for f in ["normal_font_size", "bold_font_size", "mono_font_size"]:
		_body.add_theme_font_size_override(f, 16)
	box.add_child(_body)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_END
	_sheet_button = _button("Feuille de clés", func(): _show_sheet(not _sheet_box.visible))
	_again = _button("Autre journée", func(): new_day(randi()))
	_next = _button("", _go_next)
	for b in [_button("Fermer (Ctrl+O)", stop), _sheet_button, _again, _next]:
		nav.add_child(b)
	box.add_child(nav)

	_sheet_box = PanelContainer.new()
	_sheet_box.add_theme_stylebox_override("panel", _style())
	_sheet_box.visible = false
	_sheet_text = Label.new()
	_sheet_text.add_theme_font_override("font", mono)
	_sheet_text.add_theme_font_size_override("font_size", 13)
	_sheet_box.add_child(_sheet_text)
	get_parent().add_child.call_deferred(_sheet_box)


static func _style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.07, 0.06, 0.94)
	s.border_color = Color(0.83, 0.66, 0.29)
	s.set_border_width_all(1)
	s.set_content_margin_all(14)
	s.set_corner_radius_all(8)
	return s


## Sans focus : les lettres tapées vont à la machine.
func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


# --- Déroulement ------------------------------------------------------------------

func toggle() -> void:
	if visible:
		stop()
	else:
		start(randi())


func start(seed_value: int) -> void:
	if main.tutorial.visible:
		main.tutorial.stop()
	main.hud.settings.toggle(false)
	main.hud.info.visible = false
	main.tutorial._save_user_state()
	if main.cutaway.on:
		main.tutorial.user_state.camera = main.cutaway._saved_view
	visible = true
	new_day(seed_value)
	await main.tutorial._make_machine_ready()


func stop() -> void:
	visible = false
	_show_sheet(false)
	main.controller.stop_auto_type()
	main.controller.release_key()
	main.tutorial._restore_user_state()


## Prépare une journée ; la même graine redonne la même.
func new_day(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	month = rng.randi_range(6, 12)
	day = rng.randi_range(1, DAYS[month])
	sheet = KeySheet.generate(rng.randi(), DAYS[month])
	var entry: Dictionary = sheet[DAYS[month] - day]
	key = KeySheet.settings_for(entry)
	messages = []
	reports = []
	var first := rng.randi_range(0, RECEIVED.size() - 1)
	var second := (first + rng.randi_range(1, RECEIVED.size() - 1)) % RECEIVED.size()
	var texts := [RECEIVED[first], RECEIVED[second], TO_SEND[rng.randi_range(0, TO_SEND.size() - 1)]]
	for i in 3:
		messages.append(_message(texts[i], i == 2, i, entry, rng))
	current = -1
	_reviewing = false
	# Machine rangée : au joueur de tout régler.
	main.tutorial._apply({"rotors": ["I", "II", "III"], "rings": "AAA", "positions": "AAA", "reflector": "B",
		"plugboard": "", "greek": "", "uhr": false})
	main.hud.clear_tape()
	# Extrait de la feuille : elle doit tenir à côté du panneau F1, ouvert pour régler.
	var top := clampi(DAYS[month] - day - SHEET_ROWS / 2, 0, sheet.size() - SHEET_ROWS)
	_sheet_text.text = "Geheim! · %s 1941 (extrait) · réflecteur B\n\nTag | Walzenlage  | Ringst.  | Steckerverbindungen           | Kenngruppen\n%s" % [
		MONTHS[month].capitalize(), "\n".join(sheet.slice(top, top + SHEET_ROWS).map(func(e): return KeySheet.format_line(e)))]
	_refresh()


func _message(text: Array, sending: bool, i: int, entry: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var plain := EnigmaMachine.letters_only(text[0])
	var grund := _letters(rng, 3)
	var start := _letters(rng, 3)
	var key_out := Tutorial.witness(grund, key).encode(start)
	var cipher := Tutorial.witness(start, key).encode(plain)
	var groups: PackedStringArray = entry.groups
	var kenn := _letters(rng, 2) + groups[rng.randi_range(0, groups.size() - 1)]
	return {"sending": sending, "spaced": text[0], "sense": text[1], "plain": plain, "cipher": cipher,
		"grund": grund, "start": start, "key_out": key_out, "kenn": kenn,
		"hour": "%02d%02d" % [rng.randi_range(HOURS[i][0], HOURS[i][1]), rng.randi_range(0, 59)]}


static func _letters(rng: RandomNumberGenerator, n: int) -> String:
	var s := ""
	for i in n:
		s += String.chr(65 + rng.randi_range(0, 25))
	return s


## Le message tel qu'il est transmis : en-tête, puis Kenngruppe et texte chiffré.
static func transmitted(m: Dictionary) -> String:
	var body: String = m.kenn + m.cipher
	return "%s = %d = %s %s =\n%s" % [m.hour, body.length(), m.grund, m.key_out, Tutorial._groups(body)]


func _go_next() -> void:
	if current >= 0 and current < messages.size() and not _reviewing:
		var tape: Array = main.hud.get_tape()
		reports.append(review(main.controller.enigma, key, messages[current], tape[1]))
		_reviewing = true
	else:
		current += 1
		_reviewing = false
		if current < messages.size():
			main.hud.clear_tape()
	_refresh()


# --- Compte rendu -----------------------------------------------------------------

## Compare la machine à la clé du jour, et le ruban au texte attendu.
## Renvoie {errors, good, total} : erreurs en clair, lettres justes, lettres attendues.
static func review(e: EnigmaMachine, day_key: Dictionary, m: Dictionary, tape_out: String) -> Dictionary:
	var errors := PackedStringArray()
	for i in 3:
		if e.rotor_names[i] != day_key.rotors[i]:
			errors.append("rotor de %s : %s au lieu de %s" % [SLOTS[i], e.rotor_names[i], day_key.rotors[i]]
				if i != 1 else "rotor du milieu : %s au lieu de %s" % [e.rotor_names[i], day_key.rotors[i]])
	for i in 3:
		var got := e.get_rings().unicode_at(i) - 64
		var want: int = day_key.rings.unicode_at(i) - 64
		if got != want:
			errors.append("bague %s : %02d au lieu de %02d" % [["de gauche", "du milieu", "de droite"][i], got, want])
	if e.greek_name != "":
		errors.append("4e rotor en place : la machine de l'armée n'en a que trois")
	if e.reflector_name != day_key.reflector:
		errors.append("réflecteur : %s au lieu de %s" % [e.reflector_name, day_key.reflector])
	var want_pairs := _pairs(day_key.plugboard)
	var got_pairs := _pairs(e.get_plugboard())
	var missing := want_pairs.filter(func(p): return not p in got_pairs)
	var extra := got_pairs.filter(func(p): return not p in want_pairs)
	if not missing.is_empty():
		errors.append("câbles manquants : " + " ".join(missing))
	if not extra.is_empty():
		errors.append("câbles en trop : " + " ".join(extra))
	if e.uhr_enabled:
		errors.append("Uhr branchée : elle n'existait pas encore en 1941")
	var wanted: String = m.cipher if m.sending else m.plain
	var good := best_match(tape_out, wanted)
	if good < wanted.length() and errors.is_empty():
		if tape_out == "":
			errors.append("rien n'a été tapé")
		elif good * 2 < wanted.length():
			errors.append("machine bien réglée, mais texte tapé depuis une autre position que %s, ou décalé par une lettre oubliée" % m.start)
		else:
			errors.append("machine bien réglée ; il reste des fautes de frappe, ou une fin manquante")
	return {"errors": errors, "good": good, "total": wanted.length()}


## Plus grand nombre de lettres justes, où que le texte commence sur le ruban.
static func best_match(tape: String, wanted: String) -> int:
	var best := 0
	for from in range(0, tape.length()):
		var good := 0
		for k in mini(wanted.length(), tape.length() - from):
			if tape[from + k] == wanted[k]:
				good += 1
		best = maxi(best, good)
	return best


static func _pairs(plugs: String) -> Array:
	var out := []
	for p in plugs.split(" ", false):
		out.append(p if p[0] < p[1] else p[1] + p[0])
	out.sort()
	return out


# --- Affichage --------------------------------------------------------------------

func _refresh() -> void:
	_again.visible = current < 0 or current >= messages.size()
	_sheet_button.visible = current < messages.size()
	_next.visible = current < messages.size()
	_counter.text = ""
	if current < 0:
		_title.text = "%d %s 1941" % [day, MONTHS[month]]
		_next.text = "Prendre le service"
		_body.text = ("Vous êtes de service au poste radio. Trois messages passeront dans la journée : deux à "
			+ "déchiffrer, un à chiffrer.\n\nLa [b]feuille de clés[/b] du mois donne les réglages de chaque jour. "
			+ "La machine est au repos : à vous de monter les rotors, de régler les bagues et de brancher les "
			+ "câbles, dans le panneau [b]F1[/b] ou sur la machine.\n\nVos erreurs ne seront signalées qu'à la fin "
			+ "de chaque message. (Date, feuille et messages sont inventés ; pour la procédure, voyez les "
			+ "chapitres 1 et 2 du didacticiel, Ctrl+D.)")
	elif current >= messages.size():
		_title.text = "Fin de service"
		_show_sheet(false)
		_body.text = _balance()
	else:
		var m := messages[current]
		_title.text = "%s h %s · %s" % [m.hour.left(2), m.hour.right(2), "message à envoyer" if m.sending else "message reçu"]
		_counter.text = "%d %s · %d / %d" % [day, MONTHS[month], current + 1, messages.size()]
		_body.text = _report_text(m, reports[current]) if _reviewing else _task(m)
		_next.text = ("Bilan de la journée" if current == messages.size() - 1 else "Message suivant") if _reviewing \
				else "J'ai terminé ce message"
	_fit.call_deferred()


func _task(m: Dictionary) -> String:
	if m.sending:
		return ("À chiffrer, clé du jour :\n[code]" + GOLD + "[/code]\n[i]%s[/i]\n\n"
			+ "Position de base : [b]%s[/b] · clé de message : [b]%s[/b]\n\n"
			+ "1. Fenêtres sur [b]%s[/b], tapez [b]%s[/b] : c'est la clé de message chiffrée.\n"
			+ "2. Fenêtres sur [b]%s[/b], tapez le texte sans espaces (X vaut un point, Q vaut CH).") % [
			m.spaced, m.sense, m.grund, m.start, m.grund, m.start, m.start]
	return ("[code]" + GOLD + "[/code]\n\n"
		+ "1. Réglez la machine sur la clé du jour. Les trois dernières lettres du premier groupe (le "
		+ "Kenngruppe) doivent figurer sur sa ligne.\n"
		+ "2. L'en-tête donne la position de base, puis la clé de message chiffrée : tapez celle-ci pour la "
		+ "retrouver.\n"
		+ "3. Fenêtres sur la clé trouvée, tapez le texte sans son premier groupe. Le ruban montre le clair.") % transmitted(m)


func _report_text(m: Dictionary, r: Dictionary) -> String:
	var perfect: bool = r.good == r.total and r.errors.is_empty()
	var s := (GREEN % "Message sans faute.") if perfect else (RED % ("%d lettres justes sur %d." % [r.good, r.total]))
	for err in r.errors:
		s += "\n- " + err
	if r.good == r.total and not r.errors.is_empty():
		s += "\n(Le texte est juste malgré tout.)"
	s += "\n\nClé de message : [b]%s[/b], chiffrée [b]%s[/b] depuis [b]%s[/b].\n" % [m.start, m.key_out, m.grund]
	if m.sending:
		s += "Message transmis :\n[code]" + GOLD % transmitted(m) + "[/code]"
	else:
		s += "Texte :\n[code]" + GOLD % m.spaced + "[/code]\n[i]%s[/i]" % m.sense
	return s + "\n\nCorrigez la machine avant la suite : la clé reste la même toute la journée." \
		if not perfect and current < messages.size() - 1 else s


func _balance() -> String:
	var good := 0
	var total := 0
	var perfect := 0
	var s := ""
	for i in reports.size():
		var r := reports[i]
		good += r.good
		total += r.total
		var ok: bool = r.good == r.total and r.errors.is_empty()
		perfect += int(ok)
		s += "%s h %s · %s : %s\n" % [messages[i].hour.left(2), messages[i].hour.right(2),
			"envoyé" if messages[i].sending else "reçu", GREEN % "sans faute" if ok else RED % ("%d / %d lettres, %d remarque(s)" % [r.good, r.total, r.errors.size()])]
	return s + "\n[b]%d message(s) sans faute sur %d, %d %% des lettres justes.[/b]\n\n%s" % [
		perfect, reports.size(), roundi(100.0 * good / maxi(total, 1)),
		"Le service est irréprochable." if perfect == reports.size() else
		"Un rotor ou une bague de travers rend tout illisible ; un câble oublié ne fausse que quelques lettres."]


func _show_sheet(on: bool) -> void:
	_sheet_box.visible = on
	_fit.call_deferred()


## La feuille se place sous le panneau, à gauche du panneau F1.
func _fit() -> void:
	reset_size()
	_sheet_box.reset_size()
	_sheet_box.position = Vector2(position.x, position.y + size.y + 8)
