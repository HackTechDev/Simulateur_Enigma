# Panneau de réglages de la machine (F1) : rotors, bagues, positions, réflecteur,
# câblage du réflecteur D et tableau de connexions. Rien n'est appliqué tant que
# « Appliquer » n'est pas cliqué ; une saisie invalide est refusée avec un message.
extends PanelContainer

var controller: Node

const ROTOR_NAMES := ["I", "II", "III", "IV", "V"]
const SIDES := ["Gauche", "Milieu", "Droite"]

var _rotor_opts: Array[OptionButton] = []
var _ring_opts: Array[OptionButton] = []
var _pos_opts: Array[OptionButton] = []
var _reflector_opt: OptionButton
var _ukw_edit: LineEdit
var _plug_edit: LineEdit
var _error: Label


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.92)
	style.set_content_margin_all(16)
	style.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	box.add_child(_title("Réglages de la machine"))

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	box.add_child(grid)
	grid.add_child(Label.new())
	for side in SIDES:
		grid.add_child(_small(side))
	grid.add_child(_small("Rotor"))
	for i in 3:
		_rotor_opts.append(_option(grid, ROTOR_NAMES))
	grid.add_child(_small("Bague"))
	var ring_items := []
	for k in 26:
		ring_items.append("%02d (%s)" % [k + 1, char(65 + k)])
	for i in 3:
		_ring_opts.append(_option(grid, ring_items))
	grid.add_child(_small("Position"))
	var letters := []
	for k in 26:
		letters.append(char(65 + k))
	for i in 3:
		_pos_opts.append(_option(grid, letters))

	var refl := HBoxContainer.new()
	refl.add_child(_small("Réflecteur  "))
	_reflector_opt = _option(refl, ["B", "C", "D (programmable)"])
	_reflector_opt.item_selected.connect(func(_i): _update_ukw_state())
	box.add_child(refl)

	box.add_child(_small("Réflecteur D : 12 paires (J–Y est fixe)"))
	_ukw_edit = _line(box, "AC BZ DF EG HK IL MN OP QR ST UV WX")
	box.add_child(_small("Fiches : paires de lettres, ou clic sur les douilles"))
	_plug_edit = _line(box, "AV BS CG DL FU HZ IN KM OW RX")

	_error = Label.new()
	_error.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.custom_minimum_size.x = 380
	box.add_child(_error)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	var apply := Button.new()
	apply.text = "Appliquer"
	apply.pressed.connect(_apply)
	var close := Button.new()
	close.text = "Fermer (F1)"
	close.pressed.connect(func(): toggle(false))
	buttons.add_child(apply)
	buttons.add_child(close)
	box.add_child(buttons)

	visible = false
	controller.settings_changed.connect(_on_machine_changed)
	controller.positions_changed.connect(_on_positions_changed)


func _on_machine_changed() -> void:
	if visible:
		_load()


func _on_positions_changed(_p: String) -> void:
	if visible:
		_load_positions()


func toggle(show: bool) -> void:
	visible = show
	controller.typing_enabled = not show   # les lettres vont aux champs, pas à la machine
	if show:
		_load()
		_error.text = ""


## Remplit le panneau avec l'état actuel de la machine.
func _load() -> void:
	var e: EnigmaMachine = controller.enigma
	for i in 3:
		_rotor_opts[i].select(ROTOR_NAMES.find(e.rotor_names[i]))
		_ring_opts[i].select(e.get_rings().unicode_at(i) - 65)
	_load_positions()
	_reflector_opt.select(["B", "C", "D"].find(e.reflector_name))
	_ukw_edit.text = e.get_ukw_d_wiring()
	_plug_edit.text = e.get_plugboard()
	_update_ukw_state()


func _load_positions() -> void:
	var pos: String = controller.enigma.get_positions()
	for i in 3:
		_pos_opts[i].select(pos.unicode_at(i) - 65)


func _apply() -> void:
	var rotors := PackedStringArray()
	var rings := ""
	var positions := ""
	for i in 3:
		rotors.append(ROTOR_NAMES[_rotor_opts[i].selected])
		rings += char(65 + _ring_opts[i].selected)
		positions += char(65 + _pos_opts[i].selected)
	var err: String = controller.apply_settings({
		"rotors": rotors,
		"rings": rings,
		"positions": positions,
		"reflector": ["B", "C", "D"][_reflector_opt.selected],
		"ukw_d": _ukw_edit.text.strip_edges().to_upper(),
		"plugboard": _plug_edit.text.strip_edges().to_upper(),
	})
	_error.text = err
	if err == "":
		_error.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
		_error.text = "Réglages appliqués."
	else:
		_error.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))


func _update_ukw_state() -> void:
	_ukw_edit.editable = _reflector_opt.selected == 2


func _title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 22)
	return l


func _small(text: String) -> Label:
	var l := Label.new()
	l.text = text
	return l


func _option(parent: Node, items: Array) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(it)
	parent.add_child(o)
	return o


func _line(parent: Node, placeholder: String) -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = placeholder
	l.custom_minimum_size.x = 380
	l.text_submitted.connect(func(_t): _apply())
	parent.add_child(l)
	return l
