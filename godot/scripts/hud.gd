# Affichage à l'écran : aide, réglages de la machine, ruban du texte tapé et chiffré.
extends CanvasLayer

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


func _ready() -> void:
	var help := _label(16, Color(TEXT_COLOR, 0.85))
	help.text = ("Tapez au clavier ou cliquez sur les touches · Molette sur un rotor : le tourner\n"
		+ "Clic sur deux douilles du tableau : câble · Clic sur une fiche : la retirer\n"
		+ "Clic gauche ailleurs : tourner · Clic droit : déplacer · Molette : zoom\n"
		+ "F1 : réglages · F2 : coffret · F3 : recentrer · F4 : rotors sur AAA · F5 : couvercle\n"
		+ "F6 : vue éclatée · F7 : fiches d'information · F8 : son · F9 : volet des rotors")
	help.position = Vector2(16, 12)

	_settings = _label(18)
	_settings.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_settings.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_settings.offset_left = -520
	_settings.offset_right = -16
	_settings.offset_top = 12

	_lit = _label(64, LIT_COLOR)
	_lit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lit.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_lit.offset_left = -200
	_lit.offset_right = -24
	_lit.offset_top = 140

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
	info.offset_top = 160
	info.offset_bottom = -130
	add_child(info)
	_refresh_settings()
	_refresh_tape()


func clear_tape() -> void:
	_input_text = ""
	_output_text = ""
	_refresh_tape()


func _on_key_pressed(input: String, output: String) -> void:
	_input_text += input
	_output_text += output
	_lit.text = output
	_refresh_tape()


func _refresh_settings() -> void:
	var e: EnigmaMachine = controller.enigma
	_settings.text = ("Rotors : %s   ·   Réflecteur : %s\nBagues : %s   ·   Fiches : %s\nFenêtres : %s" % [
		" ".join(e.rotor_names), e.reflector_name, _spaced(e.get_rings(), " "),
		e.get_plugboard() if e.get_plugboard() != "" else "aucune",
		_spaced(e.get_positions(), "  "),
	])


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
