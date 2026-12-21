# Onglet « Morse » du panneau F1 (piste 60) : écouter le ruban chiffré, tel qu'il partait par
# radio, et s'exercer à recevoir des groupes de cinq lettres à l'oreille.
extends VBoxContainer

var hud: Node
var _main: Node                  # pour savoir si le son est coupé (F8)
var player: AudioStreamPlayer
var exercise := ""               # groupes à recevoir ; vide : pas d'exercice en cours

const SPEEDS := [5, 8, 12, 16, 20]
const LENGTHS := [2, 5, 10]
const SHOWN := 40                # caractères affichés autour de la lettre en cours

var _text := ""
var _starts := PackedFloat32Array()
var _hidden := false             # exercice : on n'affiche pas ce qui passe
var _speed: OptionButton
var _length: OptionButton
var _show: RichTextLabel
var _copy: LineEdit
var _status: Label
var _check: Button
var _repeat: Button


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	player = AudioStreamPlayer.new()
	player.finished.connect(_on_finished)
	add_child(player)
	var row := _row()
	_label(row, "Vitesse")
	_speed = OptionButton.new()
	for s in SPEEDS:
		_speed.add_item("%d mots/min" % s)
	_speed.select(1)
	row.add_child(_speed)
	_button(row, "Écouter le ruban chiffré", listen_tape)
	_button(row, "Arrêter", stop)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "monospace"])
	_show = RichTextLabel.new()
	_show.bbcode_enabled = true
	_show.scroll_active = false
	_show.custom_minimum_size = Vector2(560, 64)
	_show.add_theme_font_override("normal_font", mono)
	_show.add_theme_font_size_override("normal_font_size", 18)
	add_child(_show)
	add_child(HSeparator.new())
	_label(self, "Réception : écoutez, puis écrivez ce que vous entendez (un point pour une lettre manquée).")
	row = _row()
	_length = OptionButton.new()
	for n in LENGTHS:
		_length.add_item("%d groupes" % n)
	row.add_child(_length)
	_button(row, "Nouvel exercice", func(): new_exercise(randi()))
	_repeat = _button(row, "Réécouter", repeat)
	_check = _button(row, "Corriger", check_copy)
	_copy = LineEdit.new()
	_copy.placeholder_text = "Votre copie"
	_copy.add_theme_font_override("font", mono)
	_copy.text_submitted.connect(func(_t): check_copy())
	add_child(_copy)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.x = 380
	add_child(_status)
	_refresh_buttons()


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	add_child(r)
	return r


func _label(parent: Node, text: String) -> void:
	var l := Label.new()
	l.text = text
	parent.add_child(l)


func _button(parent: Node, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _refresh_buttons() -> void:
	_repeat.disabled = exercise == ""
	_check.disabled = exercise == ""


# --- Écoute -------------------------------------------------------------------------

func listen_tape() -> void:
	var cipher: String = hud.get_tape()[1]
	if cipher == "":
		_status.text = "Le ruban est vide : tapez d'abord un texte, ou chiffrez-en un dans l'onglet Texte."
		return
	_status.text = ""
	_play(hud._groups(cipher), false)


func _play(text: String, hidden: bool) -> void:
	if not _main.sfx.enabled or _main.preferences.values.volume == 0:
		_status.text = "Le son est coupé : F8, ou le volume dans les préférences (Ctrl+P)."
		return
	_text = text
	_hidden = hidden
	var r := Morse.render(text, SPEEDS[_speed.selected])
	_starts = r.starts
	player.stream = r.stream
	player.play()
	_draw_progress()


func stop() -> void:
	player.stop()
	_show.text = ""


func _on_finished() -> void:
	_show.text = "Fin de la transmission."


func _process(_delta: float) -> void:
	if player.playing:
		_draw_progress()


## Lettres déjà passées, lettre en cours en jaune avec ses signes.
func _draw_progress() -> void:
	var now := player.get_playback_position()
	var i := 0
	while i + 1 < _starts.size() and _starts[i + 1] <= now:
		i += 1
	if _hidden:
		_show.text = "Écoute... %d / %d" % [_text.left(i + 1).replace(" ", "").length(), _text.replace(" ", "").length()]
		return
	var from := maxi(0, i - SHOWN + 1)
	_show.text = "%s[color=#ffd24a]%s[/color]\n[color=#ffd24a]%s[/color]" % [
		_text.substr(from, i - from), _text[i], Morse.to_signs(_text[i])]


# --- Exercice -----------------------------------------------------------------------

func new_exercise(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	exercise = Morse.exercise(LENGTHS[_length.selected], rng)
	_copy.text = ""
	_status.text = ""
	_refresh_buttons()
	_play(exercise, true)
	_copy.grab_focus()


func repeat() -> void:
	if exercise != "":
		_play(exercise, true)
		_copy.grab_focus()


func check_copy() -> void:
	if exercise == "":
		return
	stop()
	var r := Morse.correct(exercise, _copy.text)
	var letters := exercise.replace(" ", "")
	var out := ""
	for i in letters.length():
		if i > 0 and i % 5 == 0:
			out += " "
		out += letters[i] if r.marks[i] == "." else "[color=#e5735f]%s[/color]" % letters[i]
	_show.text = "Transmis :\n" + out
	_status.text = "%d lettres justes sur %d%s." % [r.good, r.total, "" if r.good == r.total else " ; les autres sont en rouge"]
