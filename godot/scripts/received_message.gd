# Message reçu par lien (piste 62) : l'adresse (ou une ligne collée par Ctrl+V) porte les
# réglages et un texte chiffré, « &text=EDPUD… ». La machine est déjà réglée ; il reste à
# taper le texte, à la main ou automatiquement. Un tel lien contient la clé : il sert à
# montrer un message, pas à le garder secret.
class_name ReceivedMessage
extends PanelContainer

const TYPE_INTERVAL := 0.25
const TYPE_HOLD := 0.15
const PREVIEW := 100             # lettres montrées

var main: Node
var cipher := ""
var _start := ""                 # réglages du lien : on y revient avant chaque essai
var _body: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", OperatorDay._style())
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -140
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	_body = Label.new()
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for b in [["Taper le message", decipher.bind(false)], ["Déchiffrer d'un coup", decipher.bind(true)], ["Fermer", close]]:
		var button := Button.new()
		button.text = b[0]
		button.focus_mode = Control.FOCUS_NONE   # les lettres vont à la machine
		button.pressed.connect(b[1])
		row.add_child(button)
	box.add_child(row)
	visible = false


## Ouvre un lien déjà appliqué à la machine.
func receive(text: String) -> void:
	cipher = text
	_start = SettingsCode.encode(main.controller.enigma)
	main.hud.clear_tape()
	var shown: String = main.hud._groups(text.left(PREVIEW)) + ("..." if text.length() > PREVIEW else "")
	_body.text = ("Message reçu, %d lettres. La machine est réglée : tapez-le, ou laissez-la faire.\n%s"
		% [text.length(), "\n".join(_wrapped(shown))])
	visible = true
	reset_size()


## Lignes de dix groupes.
static func _wrapped(groups: String) -> PackedStringArray:
	var out := PackedStringArray()
	for i in range(0, groups.length(), 60):
		out.append(groups.substr(i, 60).strip_edges())
	return out


func decipher(at_once: bool) -> void:
	if not main.box.is_open or main.box.busy():
		main.controller.show_hint("Coffret fermé : F10 pour l'ouvrir.", 2.5)
		return
	main.controller.stop_auto_type()
	main.controller.apply_settings(SettingsCode.complete(SettingsCode.parse(_start)))
	main.hud.clear_tape()
	if at_once:
		var err: String = main.type_text(cipher)
		if err != "":
			main.controller.show_hint(err, 3.0)
	else:
		main.controller.auto_type(cipher, TYPE_INTERVAL, TYPE_HOLD)


func close() -> void:
	visible = false
	cipher = ""
	main.controller.stop_auto_type()
