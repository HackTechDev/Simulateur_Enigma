# Affichage à l'écran : aide, réglages de la machine, ruban du texte tapé et chiffré.
extends CanvasLayer

signal tape_changed()

@export var controller: Node

const SettingsPanel := preload("res://scripts/settings_panel.gd")
const InfoPanel := preload("res://scripts/info_panel.gd")
var settings: PanelContainer
var info: PanelContainer

const TAPE_LETTERS := 60   # lettres gardées sur le ruban
const TEXT_COLOR := Color(0.93, 0.89, 0.80)
const LIT_COLOR := Color(1.0, 0.82, 0.45)

var _input_text := ""
var _output_text := ""
var _settings: Label
var _tape_in: Label
var _tape_out: Label
var _lit: Label
var _hint: Label
## Réglages de la machine quand le ruban était vide : ceux qu'il faut pour le relire.
var tape_start := ""
## Mode pédagogique (F12) : trajet du courant de la dernière lettre, étage par étage.
## Aide des commandes, en haut à gauche : masquée par défaut, Ctrl+A l'affiche.
var help: Label
var _help_tip: Label
var trace_panel: PanelContainer
var _trace: Label


func _ready() -> void:
	help = _label(16, Color(TEXT_COLOR, 0.85))
	help.text = ("Tapez au clavier ou cliquez sur les touches · Molette sur un rotor : le tourner\n"
		+ "Douilles : clic sur deux douilles, ou glisser de l'une à l'autre · Clic sur une fiche : la retirer\n"
		+ "Rotors : glisser pour les échanger · double-clic : sortir (bague) · Double-clic sur le réflecteur : le sortir (câblage du D)\n"
		+ "Manette du couvercle : alimentation · Lampes d'essai (bords du tableau) : test des lampes, des câbles\n"
		+ "Clic gauche ailleurs : tourner · Clic droit : déplacer · Molette : zoom\n"
		+ "F1 : réglages · F2 : coffret visible · F3 : recentrer · F4 : rotors sur AAA · F5 : couvercle\n"
		+ "F6 : vue éclatée · F7 : fiches · F8 : son · F9 : volet · F10 : ouvrir le coffret · F11 : alimentation\n"
		+ "F12 : trajet du courant · Ctrl+V : chiffrer le texte copié · Ctrl+C : copier le ruban\n"
		+ "Ctrl+D : didacticiel · Ctrl+A : masquer l'aide · Ctrl+Q : quitter")
	help.position = Vector2(16, 12)
	help.visible = false
	_help_tip = _label(16, Color(TEXT_COLOR, 0.6))
	_help_tip.text = "Ctrl+A : aide"
	_help_tip.position = Vector2(16, 12)

	_settings = _label(18)
	_settings.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_settings.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_settings.offset_left = -900   # assez large pour une M4 avec 13 fiches et l'Uhr
	_settings.offset_right = -16
	_settings.offset_top = 12

	_lit = _label(64, LIT_COLOR)
	_lit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lit.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_lit.offset_left = -200
	_lit.offset_right = -24
	_lit.offset_top = 140

	_hint = _label(18, Color(1.0, 0.85, 0.55))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_bottom = -108
	_hint.add_theme_constant_override("outline_size", 6)

	_build_trace_panel()

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.045, 0.75)
	style.set_content_margin_all(12)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 16
	panel.offset_right = -16
	panel.offset_top = -96
	panel.offset_bottom = -16
	add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_tape_in = _label(20, TEXT_COLOR, box)
	_tape_out = _label(20, LIT_COLOR, box)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "monospace"])
	for l in [_tape_in, _tape_out]:
		l.add_theme_font_override("font", mono)

	controller.key_pressed.connect(_on_key_pressed)
	controller.key_released.connect(func(): _lit.text = "")
	controller.positions_changed.connect(func(_p): _refresh_settings())
	controller.settings_changed.connect(_refresh_settings)
	# Tant que le ruban est vide, son point de départ suit les réglages (la frappe émet
	# key_pressed avant positions_changed : le ruban n'est alors déjà plus vide).
	var follow := func(_p = null):
		if _input_text == "":
			tape_start = SettingsCode.encode(controller.enigma)
	controller.positions_changed.connect(follow)
	controller.settings_changed.connect(follow)
	follow.call()
	controller.hint_changed.connect(func(t: String): _hint.text = t)
	controller.power_changed.connect(func(_p): _refresh_settings())

	var open := Button.new()
	open.text = "Réglages (F1)"
	open.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	open.offset_left = -150
	open.offset_right = -16
	open.offset_top = 104
	open.offset_bottom = 136
	open.focus_mode = Control.FOCUS_NONE
	open.pressed.connect(func(): settings.toggle(not settings.visible))
	add_child(open)
	settings = SettingsPanel.new()
	settings.controller = controller
	settings.hud = self
	settings.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	settings.grow_horizontal = Control.GROW_DIRECTION_BEGIN   # s'étend vers la gauche
	settings.offset_right = -16
	settings.offset_left = -16
	settings.offset_top = 146
	add_child(settings)
	info = InfoPanel.new()
	info.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	info.offset_left = 16
	info.offset_right = 16 + 560
	info.offset_top = 242
	info.offset_bottom = -130
	add_child(info)
	_refresh_settings()
	_refresh_tape()


func clear_tape() -> void:
	_input_text = ""
	_output_text = ""
	tape_start = SettingsCode.encode(controller.enigma)
	_refresh_tape()
	tape_changed.emit()


func get_tape() -> Array:
	return [_input_text, _output_text]


## Ruban en texte : réglages de départ, puis texte tapé et chiffré en groupes de 5.
func tape_text() -> String:
	return ("Simulateur Enigma 3D\nRéglages de départ : %s\n\nTapé :\n%s\n\nChiffré :\n%s\n" % [
		tape_start, _lines(_input_text), _lines(_output_text)])


## Groupes de 5 lettres, 10 groupes par ligne.
static func _lines(s: String) -> String:
	var out := PackedStringArray()
	for i in range(0, s.length(), 50):
		out.append(_groups(s.substr(i, 50)))
	return "\n".join(out)


func set_tape(input: String, output: String) -> void:
	_input_text = input
	_output_text = output
	_refresh_tape()


func _build_trace_panel() -> void:
	trace_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.045, 0.85)
	style.set_content_margin_all(12)
	style.set_corner_radius_all(6)
	trace_panel.add_theme_stylebox_override("panel", style)
	trace_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	trace_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	trace_panel.offset_left = 16
	trace_panel.offset_bottom = -112
	trace_panel.visible = false
	add_child(trace_panel)
	_trace = Label.new()
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "monospace"])
	_trace.add_theme_font_override("font", mono)
	_trace.add_theme_font_size_override("font_size", 15)
	_trace.add_theme_color_override("font_color", TEXT_COLOR)
	trace_panel.add_child(_trace)
	_refresh_trace()


func toggle_help() -> void:
	help.visible = not help.visible
	_help_tip.visible = not help.visible


func toggle_trace() -> void:
	trace_panel.visible = not trace_panel.visible
	_refresh_trace()


## Tableau du trajet : chaque étage, sa lettre d'entrée et sa lettre de sortie. Le
## réflecteur renvoie le courant vers les rotors, dans l'autre sens. Texte en ASCII : la
## police de la version web n'a pas les flèches.
func _refresh_trace() -> void:
	if not trace_panel.visible:
		return
	var t: Array[Dictionary] = controller.enigma.last_trace
	if t.is_empty():
		_trace.text = "Trajet du courant (F12)\nTapez une lettre pour voir son chemin."
		return
	var lines := PackedStringArray()
	lines.append("Trajet du courant (F12) : touche %s, lampe %s" % [t[0].in, t[-1].out])
	var way := "aller "
	for step in t:
		var stage := String(step.stage).trim_suffix(", retour")
		if stage.begins_with("Réflecteur"):
			way = "renvoi"
		lines.append("  %s  %-30s %s -> %s" % [way, stage, step.in, step.out])
		if way == "renvoi":
			way = "retour"
	_trace.text = "\n".join(lines)


func _on_key_pressed(input: String, output: String) -> void:
	_input_text += input
	_output_text += output
	_lit.text = output
	_refresh_tape()
	_refresh_trace()


func _refresh_settings() -> void:
	var e: EnigmaMachine = controller.enigma
	var rotors := " ".join(e.rotor_names)
	var rings := e.get_rings()
	var windows := e.get_positions()
	if e.greek_name != "":   # M4 : le 4e rotor, à gauche, n'a pas de modèle 3D
		rotors = e.greek_name + " " + rotors
		rings = e.get_greek_ring() + rings
		windows = e.get_greek_position() + windows
	var plugs := e.get_plugboard() if e.get_plugboard() != "" else "aucune"
	if e.uhr_enabled:
		plugs += "   ·   Uhr : %02d" % e.uhr_position
	_settings.text = ("Rotors : %s   ·   Réflecteur : %s\nBagues : %s   ·   Fiches : %s\nFenêtres : %s   ·   Alimentation : %s" % [
		rotors, e.reflector_name, _spaced(rings, " "), plugs, _spaced(windows, "  "), controller.power_label()])


func _refresh_tape() -> void:
	# Début aligné sur un multiple de 5 pour garder les groupes du message.
	var start := maxi(0, _input_text.length() - TAPE_LETTERS)
	start -= start % 5
	_tape_in.text = "Tapé     : " + _groups(_input_text.substr(start))
	_tape_out.text = "Chiffré  : " + _groups(_output_text.substr(start))


static func _spaced(s: String, sep: String) -> String:
	var out := PackedStringArray()
	for ch in s:
		out.append(ch)
	return sep.join(out)


## Groupes de 5 lettres, comme les messages de l'époque.
static func _groups(s: String) -> String:
	var out := PackedStringArray()
	for i in range(0, s.length(), 5):
		out.append(s.substr(i, 5))
	return " ".join(out)


func _label(size: int, color := TEXT_COLOR, parent: Node = self) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	parent.add_child(l)
	return l
