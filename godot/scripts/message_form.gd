# Formulaire de message (piste 61), redessiné d'après l'imprimé « Funkspruch » 884 34 II D de
# 1934, le plus courant dans l'armée allemande (numérisé par Crypto Museum,
# cryptomuseum.com/crypto/enigma/forms). La grille porte quatre groupes de cinq lettres par
# ligne. La ligne d'en-tête suit les messages de 1941 transcrits par Frode Weierud
# (cryptocellar.org) : « (1725) - 57 - EFT BEU - ».
#
# Les cotes sont celles de l'imprimé, en points de la numérisation (910 × 1296), agrandies
# à la taille du dessin. Les titres sont en caractères romains : pas de police gothique.
class_name MessageForm
extends Control

const PAGE := Vector2(1240, 1754)            # A4 à 150 points par pouce
const S := 1240.0 / 910.0
const ROWS := 23
const GROUPS := 4
const PER_PAGE := ROWS * GROUPS * 5
const PAPER := Color(0.965, 0.90, 0.76)
const INK := Color(0.13, 0.32, 0.47)         # bleu de l'imprimé
const PENCIL := Color(0.16, 0.16, 0.2)
const LEFT := 111.0
const RIGHT := 890.0
const GRID_TOP := 480.0
const ROW_H := 34.0

## Champs remplis : office, number, date, time, by, from, to, remarks, sender, header, page.
var fields := {}
var letters := ""                            # lettres de cette page
var _print: SystemFont
var _bold: SystemFont
var _hand: SystemFont


func _init() -> void:
	size = PAGE
	_print = SystemFont.new()
	_print.font_names = PackedStringArray(["DejaVu Serif", "Liberation Serif", "serif"])
	_bold = _print.duplicate()
	_bold.font_weight = 700
	_hand = SystemFont.new()
	_hand.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "monospace"])


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, PAGE), PAPER)
	for y in [94, 560, 912]:   # perforations
		draw_circle(Vector2(60, y) * S, 11 * S, Color.WHITE)
	_line(107, 40, 107, 480)
	# Service, numéro et heures.
	_text("Dienststelle:", 116, 54)
	_dots(196, 684, 53)
	_line(107, 60, RIGHT, 60, 2)
	_line(107, 69, 243, 69)
	_line(243, 69, 243, 176)
	_line(535, 69, 535, 176)
	_text("Spruch Nr.", 137, 96)
	for i in 3:
		var y := 95.0 + 36 * i
		_text(["Befördert am", "Aufgenommen am", "Erhalten am"][i], 250, y)
		_dots(385, 487, y)
		_text("19", 490, y)
		_dots(540, 616, y)
		_text("Uhr durch" if i < 2 else "Uhr", 620, y)
		_dots(700 if i < 2 else 655, RIGHT, y)
	_dashes(30, RIGHT, 177, 3)
	# Nature et numéro du message.
	for i in 3:
		_text(["Fern-", "Funk-", "Blink-"][i], 157, 213 + 18 * i, 15, _bold)
	_line(155, 208, 198, 208, 1.5, PENCIL)   # biffés : reste le message radio
	_line(155, 244, 202, 244, 1.5, PENCIL)
	_text("Spruch Nr.", 236, 241, 30, _bold)
	_dots(398, 470, 241)
	_text("von", 499, 214)
	_dots(530, RIGHT, 214)
	_text("an", 499, 246)
	_dots(522, RIGHT, 246)
	_line(107, 259, RIGHT, 259, 3)
	_text("Vermerke:", 118, 291)
	_line(107, 301, RIGHT, 301, 2)
	_line(107, 307, RIGHT, 307, 2)
	# Expéditeur et destinataire.
	_text("Absendende Stelle:", 118, 333)
	_dashes_v(312, 307, 480, 2)
	_dashes_v(688, 307, 480, 2)
	_text("..... te Meldung", 322, 331)
	_text("Ort", 545, 331)
	_line(312, 339, 688, 339)
	_text("Abgegangen", 322, 371)
	_line(312, 382, RIGHT, 382)
	_text("Angekommen", 322, 414)
	_line(312, 425, RIGHT, 425)
	_text("An", 331, 448)
	_line(792, 307, 792, 425)
	_text("Tag", 728, 321, 12)
	_text("Monat", 721, 335, 12)
	_text("Stunde", 822, 321, 12)
	_text("Minuten", 819, 335, 12)
	_line(688, 339, RIGHT, 339)
	_dashes(37, RIGHT, 481, 3)
	_draw_grid()
	_fill_in()


## Colonne x (0 à 23) de la grille : cinq cases par groupe, puis une case vide.
func _column(c: int) -> float:
	return lerpf(LEFT, RIGHT + 2, c / 23.0)


func _draw_grid() -> void:
	var bottom := GRID_TOP + ROWS * ROW_H
	for r in range(1, ROWS + 1):
		_line(LEFT, GRID_TOP + r * ROW_H, RIGHT, GRID_TOP + r * ROW_H, 0.8)
	for c in 24:
		if c % 6 == 5 or (c % 6 == 0 and c > 0):
			_dashes_v(_column(c), GRID_TOP, bottom, 2)
		else:
			_line(_column(c), GRID_TOP, _column(c), bottom, 0.8)


func _fill_in() -> void:
	_write(fields.get("office", ""), 205, 52)
	_write(fields.get("number", ""), 160, 140, 20)
	_write(fields.get("date", ""), 390, 93)
	_write(fields.get("time", ""), 552, 93)
	_write(fields.get("by", ""), 706, 93)
	_write(fields.get("number", ""), 410, 238, 20)
	_write(fields.get("from", ""), 540, 212)
	_write(fields.get("to", ""), 540, 244)
	_write(fields.get("remarks", ""), 200, 290)
	_write(fields.get("sender", ""), 122, 372)
	_write(fields.get("header", ""), 322, 472, 17)
	_write(fields.get("page", ""), 800, 466, 13)
	for i in letters.length():
		var g := i / 5
		var x := (_column(g % GROUPS * 6 + i % 5) + _column(g % GROUPS * 6 + i % 5 + 1)) / 2.0
		var y := GRID_TOP + (g / GROUPS + 1) * ROW_H - 9
		var fs := int(20 * S)
		var w := _hand.get_string_size(letters[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_hand, Vector2(x * S - w / 2.0, y * S), letters[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PENCIL)


# --- Tracés, en points de l'imprimé ---------------------------------------------------

func _text(t: String, x: float, y: float, fs := 15.0, font: Font = null) -> void:
	draw_string(font if font else _print, Vector2(x, y) * S, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * S * 0.92), INK)


func _write(t: String, x: float, y: float, fs := 16.0) -> void:
	draw_string(_hand, Vector2(x, y) * S, t, HORIZONTAL_ALIGNMENT_LEFT, (RIGHT - x) * S, int(fs * S), PENCIL)


func _line(x0: float, y0: float, x1: float, y1: float, w := 1.2, color := INK) -> void:
	# Calée sur les pixels : sinon des lignes de même épaisseur en couvrent une ou deux.
	draw_line((Vector2(x0, y0) * S).floor() + Vector2(0.5, 0.5), (Vector2(x1, y1) * S).floor() + Vector2(0.5, 0.5),
		color, maxf(1.0, roundf(w * S)))


func _dots(x0: float, x1: float, y: float) -> void:
	draw_dashed_line(Vector2(x0, y) * S, Vector2(x1, y) * S, Color(INK, 0.8), 1.0 * S, 1.6 * S)


func _dashes(x0: float, x1: float, y: float, w: float) -> void:
	draw_dashed_line(Vector2(x0, y) * S, Vector2(x1, y) * S, INK, w * S, 8 * S)


func _dashes_v(x: float, y0: float, y1: float, w: float) -> void:
	draw_dashed_line(Vector2(x, y0) * S, Vector2(x, y1) * S, INK, w * S, 8 * S)


# --- Contenu ----------------------------------------------------------------------------

## En-tête d'un ruban : « (heure) - nombre de lettres - position de base, clé chiffrée - ».
## La position de base est tirée au sort (la même pour le même texte) et la clé de message, la
## position des rotors au début du ruban, est chiffrée depuis elle, comme de 1940 à 1945.
## Sans clé si le ruban n'a pas été tapé d'une traite, ou pour la M4 (autre procédure).
static func header_for(tape_start: String, tape_in: String, tape_out: String, time: String) -> String:
	var count := "(%s) - %d -" % [time, tape_out.length()]
	var st := SettingsCode.parse(tape_start)
	if st.is_empty() or st.get("greek", "") != "":
		return count
	var key := {"rotors": st.rotors, "rings": st.rings, "reflector": st.reflector, "plugboard": st.get("plugboard", ""),
		"uhr": st.get("uhr", "") == "oui", "uhr_position": int(st.get("uhr_position", 0))}
	if st.has("ukw_d"):
		key.ukw_d = st.ukw_d
	if Tutorial.witness(st.positions, key).encode(tape_in) != tape_out:
		return count
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(tape_start + tape_out)
	var grund := ""
	for i in 3:
		grund += String.chr(65 + rng.randi_range(0, 25))
	return "%s %s %s -" % [count, grund, Tutorial.witness(grund, key).encode(st.positions)]
