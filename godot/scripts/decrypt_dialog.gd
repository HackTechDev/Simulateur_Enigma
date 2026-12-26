# Déchiffrement sur une machine indépendante, depuis les réglages de départ.
extends Window

var controller: Node
var start_line: String
var tape: String
var original: String
var line := LineEdit.new()
var cipher := TextEdit.new()
var result := TextEdit.new()
var status := Label.new()
var copy := Button.new()


func _ready() -> void:
	title = "Déchiffrer avec les réglages connus"
	transient = true
	exclusive = true
	close_requested.connect(queue_free)
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	panel.add_child(margin)
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var box := VBoxContainer.new()
	margin.add_child(box)
	box.add_theme_constant_override("separation", 8)
	_label(box, "Réglages de départ · ligne de réglages ou lien du simulateur")
	line.text = SettingsCode.encode(controller.enigma)
	line.clear_button_enabled = true
	box.add_child(line)
	var options := HBoxContainer.new()
	box.add_child(options)
	var current := Button.new()
	current.text = "Réglages actuels"
	current.pressed.connect(func():
		line.text = SettingsCode.encode(controller.enigma)
		_clear())
	options.add_child(current)
	var load_tape := Button.new()
	load_tape.text = "Charger le ruban et ses réglages de départ"
	load_tape.disabled = tape.is_empty() or start_line.is_empty()
	load_tape.pressed.connect(_load_tape)
	options.add_child(load_tape)
	_label(box, "Message chiffré · seules les lettres A–Z sont traitées")
	_area(box, cipher)
	var actions := HBoxContainer.new()
	box.add_child(actions)
	var run := Button.new()
	run.text = "Déchiffrer"
	run.pressed.connect(_decrypt)
	actions.add_child(run)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	actions.add_child(status)
	_label(box, "Texte déchiffré")
	_area(box, result)
	result.editable = false
	copy.text = "Copier le résultat"
	copy.disabled = true
	copy.pressed.connect(func(): DisplayServer.clipboard_set(result.text))
	box.add_child(copy)
	line.text_changed.connect(func(_value): _clear())
	cipher.text_changed.connect(_clear)
	cipher.grab_focus.call_deferred()


func _label(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	parent.add_child(label)


func _area(parent: Control, area: TextEdit) -> void:
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(area)


func _clear() -> void:
	result.text = ""
	copy.disabled = true
	status.text = ""


func _load_tape() -> void:
	line.text = start_line
	cipher.text = tape
	_clear()


func _decrypt() -> void:
	_clear()
	var st := SettingsCode.parse(line.text)
	if not SettingsCode.is_full(st):
		status.text = "Indiquez rotors, rings, positions et reflector."
		return
	var full := SettingsCode.complete({})
	for key in st:
		if key not in ["ukw_d", "text"] and not full.has(key):
			status.text = "Réglage inconnu : " + key
			return
	full.merge(st, true)
	if full.reflector == "D" and not st.has("ukw_d"):
		status.text = "Indiquez le câblage du réflecteur D (ukw)."
		return
	if full.uhr not in ["oui", "non", "true", "false", "1", "0"] or not full.uhr_position.is_valid_int():
		status.text = "Vérifiez les réglages de l’Uhr."
		return
	full.uhr = "oui" if full.uhr in ["oui", "true", "1"] else "non"
	status.text = controller.validate_settings(full)
	if not status.text.is_empty():
		return
	result.text = SettingsCode.machine(full).encode(cipher.text)
	if line.text == start_line and cipher.text == tape and result.text != original:
		result.text = ""
		status.text = "Les réglages de départ ne correspondent pas à tout le ruban."
		return
	if result.text.is_empty():
		status.text = "Saisissez un message contenant des lettres A–Z."
		return
	copy.disabled = false
	status.text = "%d lettres" % result.text.length()
