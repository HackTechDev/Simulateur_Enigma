# Panneau de réglages (F1), en cinq onglets :
#  - Machine : rotors, bagues, positions, réflecteur et tableau de connexions ; une section
#    repliable, « Accessoires et variantes », contient l'Uhr, le câblage du réflecteur D et le
#    4e rotor de la M4, et son titre nomme ceux qui sont actifs. Rien n'est appliqué avant
#    « Appliquer » ; une saisie invalide est refusée avec un message.
#  - Messages : messages historiques authentiques ; un clic règle la machine, un autre
#    tape le texte chiffré sur la machine 3D, et le ruban montre le texte clair.
#  - Carnet de clés : un mois de clés au format d'époque ; un clic applique un jour.
#  - Texte : chiffrer un texte d'un coup, copier ou enregistrer le ruban.
#  - Morse : écouter le ruban chiffré, s'exercer à la réception (morse_tab.gd).
extends PanelContainer

var controller: Node
var hud: Node   # pour effacer le ruban avant de taper un message

const ROTOR_NAMES := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
const GREEK_NAMES := ["", "Beta", "Gamma"]
const REFLECTORS := ["A", "B", "C", "D", "B mince", "C mince"]
const REFLECTOR_LABELS := ["A (1930)", "B", "C", "D (programmable)", "B mince (M4)", "C mince (M4)"]
const COLUMNS := ["Gauche", "Milieu", "Droite"]
const TYPE_INTERVAL := 0.25   # frappe d'un message : 4 lettres par seconde
const TYPE_HOLD := 0.15

var _greek_opt: OptionButton
var _greek_ring_opt: OptionButton
var _greek_pos_opt: OptionButton
var _rotor_opts: Array[OptionButton] = []
var _ring_opts: Array[OptionButton] = []
var _pos_opts: Array[OptionButton] = []
var _reflector_opt: OptionButton
var _ukw_edit: LineEdit
var _plug_edit: LineEdit
var _uhr_check: CheckBox
var _uhr_spin: SpinBox
var _uhr_row: HBoxContainer
var _uhr_note: Label
var _ukw_box: VBoxContainer
var _greek_row: HBoxContainer
var _extras_button: Button        # titre de la section « Accessoires et variantes »
var _extras: VBoxContainer
var _error: Label
var _watching := false   # panneau caché le temps d'un branchement

var _msg_opt: OptionButton
var _msg_info: Label
var _msg_status: Label

var _sheet: Array = []
var _sheet_seed := 0
var _sheet_title: Label
var _sheet_list: ItemList
var _sheet_status: Label
var _sheet_password: LineEdit
var _mono: SystemFont
var _text_edit: TextEdit
var _text_status: Label
const MorseTab := preload("res://scripts/morse_tab.gd")
var morse: VBoxContainer


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.92)
	style.set_content_margin_all(16)
	style.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", style)
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "monospace"])

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(560, 0)
	box.add_child(tabs)
	_build_machine_tab(tabs)
	_build_messages_tab(tabs)
	_build_key_sheet_tab(tabs)
	_build_text_tab(tabs)
	tabs.set_tab_title(0, "Machine")
	tabs.set_tab_title(1, "Messages")
	tabs.set_tab_title(2, "Carnet de clés")
	tabs.set_tab_title(3, "Texte")
	morse = MorseTab.new()
	morse.hud = hud
	morse._main = _main()
	_tab(tabs).add_child(morse)
	tabs.set_tab_title(4, "Morse")

	var close := Button.new()
	close.text = "Fermer (F1)"
	close.pressed.connect(func(): toggle(false))
	var prefs := Button.new()
	prefs.text = "Préférences (Ctrl+P)"
	prefs.pressed.connect(func():
		toggle(false)
		_main().preferences_panel.toggle())
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_child(prefs)
	bottom.add_child(close)
	box.add_child(bottom)

	visible = false
	controller.settings_changed.connect(_on_machine_changed)
	controller.positions_changed.connect(_on_positions_changed)


# --- Onglet Machine --------------------------------------------------------------

func _build_machine_tab(tabs: TabContainer) -> void:
	var box := _tab(tabs)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	box.add_child(grid)
	grid.add_child(Label.new())
	for c in COLUMNS:
		grid.add_child(_small(c))
	var letters := []
	var ring_items := []
	for k in 26:
		letters.append(char(65 + k))
		ring_items.append("%02d (%s)" % [k + 1, char(65 + k)])

	grid.add_child(_small("Rotor"))
	for i in 3:
		_rotor_opts.append(_option(grid, ROTOR_NAMES))
	grid.add_child(_small("Bague"))
	for i in 3:
		_ring_opts.append(_option(grid, ring_items))
	grid.add_child(_small("Position"))
	for i in 3:
		_pos_opts.append(_option(grid, letters))

	var refl := HBoxContainer.new()
	refl.add_child(_small("Réflecteur  "))
	_reflector_opt = _option(refl, REFLECTOR_LABELS)
	_reflector_opt.item_selected.connect(_on_reflector_selected)
	box.add_child(refl)

	box.add_child(_small("Fiches : paires de lettres, ou clic sur les douilles"))
	_plug_edit = _line(box, "AV BS CG DL FU HZ IN KM OW RX")
	_plug_edit.text_changed.connect(func(_t): _update_states())
	_build_extras(box, ring_items, letters)

	_error = _status(box)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	var link := Button.new()
	link.text = "Copier le lien"
	link.tooltip_text = "Copie l'adresse de cette configuration (version web)\nou l'option --settings équivalente."
	link.pressed.connect(_copy_link)
	buttons.add_child(link)
	var apply := Button.new()
	apply.text = "Appliquer"
	apply.pressed.connect(_apply)
	buttons.add_child(apply)
	box.add_child(buttons)


## Section repliable : Uhr, câblage du réflecteur D, 4e rotor de la M4. Les réglages d'un
## accessoire n'apparaissent que s'il est choisi.
func _build_extras(box: VBoxContainer, ring_items: Array, letters: Array) -> void:
	_extras_button = Button.new()
	_extras_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_extras_button.pressed.connect(func(): _show_extras(not _extras.visible))
	box.add_child(_extras_button)
	_extras = VBoxContainer.new()
	_extras.add_theme_constant_override("separation", 8)
	_extras.visible = false
	box.add_child(_extras)

	_uhr_check = CheckBox.new()
	_uhr_check.text = "Utiliser l'Uhr (boîtier à 40 positions, 1944)"
	_uhr_check.add_theme_color_override("checkbox_unchecked_color", Color(3, 3, 3))   # case vide bien visible
	_uhr_check.toggled.connect(func(_b): _update_states())
	_extras.add_child(_uhr_check)
	_uhr_row = HBoxContainer.new()
	_uhr_row.add_child(_small("Position (00 à 39)  "))
	_uhr_spin = SpinBox.new()
	_uhr_spin.min_value = 0
	_uhr_spin.max_value = 39
	_uhr_row.add_child(_uhr_spin)
	_extras.add_child(_uhr_row)
	_uhr_note = _status(_extras)

	_greek_row = HBoxContainer.new()
	_greek_row.add_child(_small("4e rotor (M4)  "))
	_greek_opt = _option(_greek_row, ["aucun", "Beta", "Gamma"])
	_greek_opt.item_selected.connect(_on_greek_selected)
	_greek_ring_opt = _option(_greek_row, ring_items)
	_greek_ring_opt.tooltip_text = "Bague du 4e rotor"
	_greek_pos_opt = _option(_greek_row, letters)
	_greek_pos_opt.tooltip_text = "Position du 4e rotor"
	_extras.add_child(_greek_row)

	_ukw_box = VBoxContainer.new()
	_ukw_box.add_child(_small("Réflecteur D : 12 paires, notation allemande (sans J ni Y)"))
	_ukw_edit = _line(_ukw_box, "AC BZ DF EG HK IL MN OP QR ST UV WX")
	_extras.add_child(_ukw_box)


func _show_extras(show_it: bool) -> void:
	_extras.visible = show_it
	_update_states()


## Le réflecteur D se câble dans la section repliable : elle s'ouvre quand on le choisit.
func _on_reflector_selected(_i: int) -> void:
	if REFLECTORS[_reflector_opt.selected] == "D":
		_extras.visible = true
	_update_states()


## Le 4e rotor demande un réflecteur mince, et les trois rotors un réflecteur ordinaire :
## le réflecteur suit le choix.
func _on_greek_selected(i: int) -> void:
	var refl: String = REFLECTORS[_reflector_opt.selected]
	var thin := refl.ends_with("mince")
	if i > 0 and not thin:
		_reflector_opt.select(REFLECTORS.find("C mince" if refl == "C" else "B mince"))
	elif i == 0 and thin:
		_reflector_opt.select(REFLECTORS.find(refl.left(1)))
	_update_states()


func _copy_link() -> void:
	var main := _main()
	var text: String = main.settings_link() if main \
			else SettingsCode.encode(controller.enigma)
	DisplayServer.clipboard_set(text)
	_report(_error, "", "Lien copié : " + text)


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
		"greek": GREEK_NAMES[_greek_opt.selected],
		"greek_ring": char(65 + _greek_ring_opt.selected),
		"greek_position": char(65 + _greek_pos_opt.selected),
		"reflector": REFLECTORS[_reflector_opt.selected],
		"ukw_d": _ukw_edit.text.strip_edges().to_upper(),
		"plugboard": _plug_edit.text.strip_edges().to_upper(),
		"uhr": _uhr_check.button_pressed,
		"uhr_position": int(_uhr_spin.value),
	})
	_report(_error, err, "Réglages appliqués.")


## Remplit l'onglet Machine avec l'état actuel de la machine.
func _load() -> void:
	var e: EnigmaMachine = controller.enigma
	for i in 3:
		_rotor_opts[i].select(ROTOR_NAMES.find(e.rotor_names[i]))
		_ring_opts[i].select(e.get_rings().unicode_at(i) - 65)
	_greek_opt.select(GREEK_NAMES.find(e.greek_name))
	_greek_ring_opt.select(e.get_greek_ring().unicode_at(0) - 65)
	_greek_pos_opt.select(e.get_greek_position().unicode_at(0) - 65)
	_load_positions()
	_reflector_opt.select(REFLECTORS.find(e.reflector_name))
	_ukw_edit.text = e.get_ukw_d_wiring()
	_plug_edit.text = e.get_plugboard()
	_uhr_check.button_pressed = e.uhr_enabled
	_uhr_spin.value = e.uhr_position
	_update_states()


func _load_positions() -> void:
	var pos: String = controller.enigma.get_positions()
	for i in 3:
		_pos_opts[i].select(pos.unicode_at(i) - 65)


func _update_states() -> void:
	var ukw_d: bool = REFLECTORS[_reflector_opt.selected] == "D"
	var m4 := _greek_opt.selected > 0
	var uhr := _uhr_check.button_pressed
	_ukw_box.visible = ukw_d
	_greek_ring_opt.visible = m4
	_greek_pos_opt.visible = m4
	_uhr_row.visible = uhr
	_uhr_note.visible = uhr
	var pairs := _plug_edit.text.split(" ", false).size()
	_report(_uhr_note, "" if pairs == 10 else "L'Uhr remplace dix câbles : il faut exactement 10 paires de fiches (%d actuellement)." % pairs,
		"Dix paires de fiches : 1re lettre fiche rouge, 2e fiche noire.")
	var active := PackedStringArray()
	if uhr:
		active.append("Uhr")
	if m4:
		active.append("M4")
	if ukw_d:
		active.append("réflecteur D")
	_extras_button.text = "%s Accessoires et variantes (%s)" % ["-" if _extras.visible else "+",
		"aucun" if active.is_empty() else "actif : " + ", ".join(active)]
	reset_size.call_deferred()   # le panneau se resserre quand la section se replie


# --- Onglet Messages -------------------------------------------------------------

func _build_messages_tab(tabs: TabContainer) -> void:
	var box := _tab(tabs)
	box.add_child(_small("Messages authentiques, avec les réglages retrouvés :"))
	var titles := []
	for m in HistoricalMessages.MESSAGES:
		titles.append(m.title)
	_msg_opt = _option(box, titles)
	_msg_opt.item_selected.connect(func(_i): _show_message())
	_msg_info = Label.new()
	_msg_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_info.custom_minimum_size = Vector2(540, 0)
	box.add_child(_msg_info)
	var buttons := HBoxContainer.new()
	var load_btn := Button.new()
	load_btn.text = "Régler la machine"
	load_btn.pressed.connect(func(): _load_message(false))
	var type_btn := Button.new()
	type_btn.text = "Régler et taper le message"
	type_btn.pressed.connect(func(): _load_message(true))
	var stop_btn := Button.new()
	stop_btn.text = "Arrêter la frappe"
	stop_btn.pressed.connect(func(): controller.stop_auto_type())
	buttons.add_child(load_btn)
	buttons.add_child(type_btn)
	buttons.add_child(stop_btn)
	box.add_child(buttons)
	_msg_status = _status(box)
	_show_message()


func _show_message() -> void:
	var m: Dictionary = HistoricalMessages.MESSAGES[_msg_opt.selected]
	var st: Dictionary = m.settings
	var rotors := " ".join(PackedStringArray(st.rotors))
	if st.get("greek", "") != "":
		rotors = "%s %s" % [st.greek, rotors]
	var rings: String = st.rings
	var positions: String = st.positions
	if st.get("greek", "") != "":
		rings = st.greek_ring + rings
		positions = st.greek_position + positions
	var text := "%s\n\n%s\nRotors : %s · Réflecteur : %s · Bagues : %s · Départ : %s\nFiches : %s" % [
		m.description, m.machine, rotors, st.reflector, rings, positions, st.plugboard]
	if st.has("ukw_d"):
		text += "\nRéflecteur D : " + st.ukw_d
	text += "\n\nChiffré (%d lettres) : %s…" % [m.cipher.replace(" ", "").length(), m.cipher.left(35)]
	_msg_info.text = text
	_msg_status.text = ""


## Applique la clé d'un message ou d'un jour ; les câbles qui changent se branchent un par un.
func _apply_key(st: Dictionary) -> String:
	var main := _main()
	controller.plugboard.animate_changes = main != null and main.can_show_plugging()
	var err: String = controller.apply_settings(st)
	controller.plugboard.animate_changes = false
	return err


## Cache le panneau le temps du branchement, face au tableau. Faux si l'utilisateur est passé à
## autre chose entre-temps (panneau rouvert, didacticiel, coffret, vue éclatée).
func _watch_plugging() -> bool:
	if not controller.plugboard.is_plugging():
		return true
	var main := _main()
	_watching = true
	toggle(false)
	controller.typing_enabled = false   # une touche termine le branchement, sans taper
	await main.watch_plugging()
	_watching = false
	if visible:
		return false
	controller.typing_enabled = true
	return main.can_show_plugging() and not main.tutorial.visible and not hud.info.visible


func _load_message(type_it: bool) -> void:
	if _watching:
		return
	var m: Dictionary = HistoricalMessages.MESSAGES[_msg_opt.selected]
	var st: Dictionary = m.settings.duplicate()
	st.rotors = PackedStringArray(st.rotors)
	for k in ["greek", "greek_ring", "greek_position"]:
		if not st.has(k):
			st[k] = "" if k == "greek" else "A"
	st.uhr = false
	controller.stop_auto_type()
	var err := _apply_key(st)
	_report(_msg_status, err, "Machine réglée pour « %s »." % m.title)
	if err != "":
		return
	if type_it and hud:
		hud.clear_tape()
	if not await _watch_plugging():
		return
	if not type_it:
		if not visible:
			toggle(true)
		return
	toggle(false)
	controller.auto_type(m.cipher.replace(" ", ""), TYPE_INTERVAL, TYPE_HOLD)


# --- Onglet Carnet de clés -------------------------------------------------------

func _build_key_sheet_tab(tabs: TabContainer) -> void:
	var box := _tab(tabs)
	_sheet_title = _small("")
	box.add_child(_sheet_title)
	var head := _small(" Tag | Walzenlage  | Ringst.  | Steckerverbindungen           | Kenngruppen")
	head.add_theme_font_override("font", _mono)
	head.add_theme_font_size_override("font_size", 13)
	box.add_child(head)
	_sheet_list = ItemList.new()
	_sheet_list.custom_minimum_size = Vector2(640, 260)
	_sheet_list.add_theme_font_override("font", _mono)
	_sheet_list.add_theme_font_size_override("font_size", 13)
	_sheet_list.item_activated.connect(func(_i): _apply_day())
	box.add_child(_sheet_list)
	var buttons := HBoxContainer.new()
	var apply := Button.new()
	apply.text = "Appliquer le jour choisi"
	apply.pressed.connect(_apply_day)
	var renew := Button.new()
	renew.text = "Nouveau carnet"
	renew.pressed.connect(func(): _new_sheet(randi()))
	var copy := Button.new()
	copy.text = "Copier le carnet"
	copy.pressed.connect(_copy_sheet)
	buttons.add_child(apply)
	buttons.add_child(renew)
	buttons.add_child(copy)
	box.add_child(buttons)
	box.add_child(_small("Carnet commun : le même mot de passe donne le même carnet à votre correspondant."))
	var shared := HBoxContainer.new()
	_sheet_password = LineEdit.new()
	_sheet_password.placeholder_text = "Mot de passe convenu"
	_sheet_password.custom_minimum_size.x = 280
	_sheet_password.text_submitted.connect(func(_t): _shared_sheet())
	shared.add_child(_sheet_password)
	var open_shared := Button.new()
	open_shared.text = "Ouvrir le carnet commun"
	open_shared.pressed.connect(_shared_sheet)
	shared.add_child(open_shared)
	box.add_child(shared)
	_sheet_status = _status(box)
	var d := Time.get_date_dict_from_system()
	_new_sheet(d.year * 100 + d.month)   # carnet du mois en cours, le même à chaque lancement


## Scène principale (main.gd) : premier ancêtre qui sait chiffrer un texte.
func _main() -> Node:
	var n := get_parent()
	while n and not n.has_method("type_text"):
		n = n.get_parent()
	return n


## Onglet « Texte » : chiffrer un texte collé d'un coup, copier ou enregistrer le ruban.
func _build_text_tab(tabs: TabContainer) -> void:
	var box := _tab(tabs)
	box.add_child(_small("Texte à chiffrer (ou à déchiffrer) : accents retirés, espaces et ponctuation ignorés."))
	_text_edit = TextEdit.new()
	_text_edit.custom_minimum_size = Vector2(640, 200)
	_text_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text_edit.placeholder_text = "Collez ou tapez un texte ici, puis « Chiffrer d'un coup »."
	box.add_child(_text_edit)
	var buttons := HBoxContainer.new()
	var run := Button.new()
	run.text = "Chiffrer d'un coup"
	run.pressed.connect(func(): _type_text(_text_edit.text))
	var paste := Button.new()
	paste.text = "Coller et chiffrer"
	paste.pressed.connect(func():
		_text_edit.text = DisplayServer.clipboard_get()
		_type_text(_text_edit.text))
	var copy := Button.new()
	copy.text = "Copier le ruban"
	copy.pressed.connect(func():
		_main().copy_tape()
		_report(_text_status, "", "Ruban copié dans le presse-papiers."))
	var save := Button.new()
	save.text = "Enregistrer (.txt)"
	save.pressed.connect(func(): _main().save_tape())
	var form := Button.new()
	form.text = "Formulaire"
	form.tooltip_text = "Le texte chiffré du ruban sur un formulaire d'époque, à imprimer."
	form.pressed.connect(func():
		var err: String = _main().form_panel.open()
		if err != "":
			_report(_text_status, err, "")
			return
		visible = false)
	var link := Button.new()
	link.text = "Lien du message"
	link.tooltip_text = "Copie un lien qui règle la machine et porte le texte chiffré.\nIl contient la clé : il montre le message, il ne le protège pas."
	link.pressed.connect(func():
		_report(_text_status, _main().copy_message_link(), "Lien du message copié (il contient aussi la clé)."))
	for b in [run, paste, copy, save, form, link]:
		buttons.add_child(b)
	box.add_child(buttons)
	_text_status = _status(box)


func _type_text(text: String) -> void:
	var err: String = _main().type_text(text)
	if err != "":
		_report(_text_status, err, "")
	else:
		_report(_text_status, "", "%d lettres chiffrées : voir le ruban." % EnigmaMachine.letters_only(text).length())


func _new_sheet(seed_value: int) -> void:
	_sheet_seed = seed_value
	_sheet = KeySheet.generate(seed_value)
	_sheet_title.text = "Geheim! · Heeres-Maschinenschlüssel Nr. %04d · réflecteur B, 10 câbles" % (seed_value % 10000)
	_sheet_list.clear()
	for e in _sheet:
		_sheet_list.add_item(KeySheet.format_line(e))
	_sheet_status.text = ""


## Carnet du mois en cours tiré du mot de passe. Il n'est pas conservé au prochain lancement.
func _shared_sheet() -> void:
	var d := Time.get_date_dict_from_system()
	var shared := KeySheet.shared_seed(_sheet_password.text, d.year, d.month)
	if shared == 0:
		_report(_sheet_status, "Entrez d'abord le mot de passe convenu.", "")
		return
	_new_sheet(shared)
	_report(_sheet_status, "", ("Carnet commun de %02d/%d. Vérifiez avec votre correspondant que vous avez le même numéro, %04d ; "
		+ "il change chaque mois.") % [d.month, d.year, shared % 10000])


func _apply_day() -> void:
	if _watching:
		return
	var sel := _sheet_list.get_selected_items()
	if sel.is_empty():
		_report(_sheet_status, "Choisissez d'abord un jour dans la liste.", "")
		return
	var e: Dictionary = _sheet[sel[0]]
	var err := _apply_key(KeySheet.settings_for(e))
	_report(_sheet_status, err, "Clé du %d appliquée (positions de départ inchangées)." % e.day)
	if err == "" and await _watch_plugging() and not visible:
		toggle(true)


func _copy_sheet() -> void:
	DisplayServer.clipboard_set(KeySheet.to_text(_sheet, _sheet_title.text))
	_report(_sheet_status, "", "Carnet copié dans le presse-papiers.")


# --- Commun ----------------------------------------------------------------------

func _on_machine_changed() -> void:
	if visible:
		_load()


func _on_positions_changed(_p: String) -> void:
	if visible:
		_load_positions()


func toggle(show: bool) -> void:
	visible = show
	if not show:
		morse.stop()
	controller.typing_enabled = not show   # les lettres vont aux champs, pas à la machine
	if show:
		if hud and hud.plug_list:
			hud.plug_list.visible = false
		controller.stop_auto_type()
		_load()
		_error.text = ""


func _tab(tabs: TabContainer) -> VBoxContainer:
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	tabs.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	return box


func _status(parent: Node) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 380
	parent.add_child(l)
	return l


func _report(label: Label, err: String, ok_text: String) -> void:
	if err == "":
		label.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
		label.text = ok_text
	else:
		label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
		label.text = err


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
