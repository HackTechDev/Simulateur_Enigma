extends Window

const GOLD := Color("efc878")
const IVORY := Color("f6efdb")
const STEEL := Color("283938")
var model := preload("res://scripts/museum/exhibit.gd").new()
var host: Node
var column := VBoxContainer.new()
var body := HBoxContainer.new()
var controls := HFlowContainer.new()
var meter := preload("res://scripts/museum/counter.gd").new()
var lamps := Label.new()
var elapsed := 0.0
var running := false
var powered := true
var duration := 24.0
var play: Button
var power: Button
var full: Button
var previous := Rect2i()


func _ready() -> void:
	title = "Bletchley Park  ·  Musée de la Bombe"
	transient = true
	exclusive = true
	close_requested.connect(queue_free)
	var shell := PanelContainer.new()
	add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_stylebox_override("panel", plate(Color("101d1e"), 14))
	shell.add_child(column)
	column.add_theme_constant_override("separation", 10)
	var header := HFlowContainer.new()
	column.add_child(header)
	label(header, "BLETCHLEY PARK    /    BOMBE", 21, GOLD)
	header.add_child(lamps)
	header.add_child(meter)
	room_audio.room_tone = true
	add_child(room_audio)
	add_child(hum)
	add_child(radio)
	sound = button(header, "Son", _toggle_audio)
	sound.toggle_mode = true
	sound.disabled = host != null and not host.sfx.enabled
	power = button(header, "Alimentation", _power)
	power.tooltip_text = "Basculer l’alimentation du pupitre"
	power.toggle_mode = true
	button(header, "Préférences", _preferences)
	full = button(header, "Plein écran", _fullscreen)
	button(header, "Fermer", queue_free)
	column.add_child(body)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	model.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(model)
	model.selected.connect(_detail)
	model.part_changed.connect(_slot_info)
	side.hidden.connect(_leave_workshop)
	_setup_twin()
	body.add_child(side)
	side.custom_minimum_size.x = 354
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(page)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 12)
	side.hide()
	hint = label(column, "Maquette illustrative   ·   Clic pour la fiche   /   Glisser pour tourner   ·   Molette pour zoomer   ·   Cycle de 24 s", 14, GOLD)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	size_changed.connect(func():
		side.custom_minimum_size.x = clampf(size.x * 0.43, 268, 354)
		hint.visible = size.y >= 540)
	column.add_child(controls)
	orbit_help = hint.text
	walk_button = button(controls, "Marcher", _walk)
	model.leave_requested.connect(_walk)
	model.returned.connect(func():
		walk_button.text = "Marcher"
		hint.text = orbit_help)
	focus_exited.connect(func(): model.walk.keys.clear())
	play = button(controls, "Démonstration", _toggle)
	button(controls, "Recommencer", _restart)
	guided = button(controls, "Visite filmée", _guide)
	guided.toggle_mode = true
	model.manual.connect(_manual)
	model.archives.connect(_archives)
	model.file_requested.connect(_document)
	model.object_requested.connect(_object)
	side.hidden.connect(_hang_up)
	button(controls, "Objets", _objects)
	visit = button(controls, "Salle 1940", func():
		_manual()
		if comparing: side.hide()
		model.visit(not model.room_enabled))
	visit.toggle_mode = true
	button(controls, "Façade", func(): _view(-0.12))
	button(controls, "Câblage arrière", func(): _view(PI))
	split = button(controls, "Vue éclatée", func():
		_manual()
		if comparing: side.hide()
		model.separate(not model.exploded))
	split.toggle_mode = true
	button(controls, "Fiches", _detail.bind(0))
	button(controls, "Mécanicien", _workshop)
	button(controls, "Visite guidée", _history)
	button(controls, "Frise", _timeline)
	button(controls, "Archives", _archives)
	_restore()
	_audio(_read("sound", host != null))
	_apply_graphics()
	_refresh()


static func plate(color: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_content_margin_all(padding)
	style.set_corner_radius_all(4)
	style.set_border_width_all(1)
	style.border_color = color.lightened(0.21)
	style.border_width_bottom = 3
	return style


static func label(parent: Control, value: String, points := 16, ink := IVORY) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_color_override("font_color", ink)
	item.add_theme_font_size_override("font_size", points)
	parent.add_child(item)
	return item


static func button(parent: Control, caption: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = caption
	item.add_theme_stylebox_override("normal", plate(STEEL, 9))
	item.add_theme_stylebox_override("hover", plate(Color("42605b"), 9))
	item.add_theme_stylebox_override("pressed", plate(Color("76532d"), 9))
	item.add_theme_stylebox_override("hover_pressed", plate(Color("845e32"), 9))
	item.add_theme_color_override("font_color", IVORY)
	item.pressed.connect(action)
	parent.add_child(item)
	return item


func _fullscreen() -> void:
	if previous.has_area():
		if not is_embedded(): mode = Window.MODE_WINDOWED
		size = previous.size
		position = previous.position
		previous = Rect2i()
		full.text = "Plein écran"
	else:
		previous = Rect2i(position, size)
		if is_embedded():
			size = get_parent().get_viewport().get_visible_rect().size
			position = Vector2i.ZERO
		else:
			mode = Window.MODE_FULLSCREEN
		full.text = "Restaurer"


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if previous.has_area():
			_fullscreen()
		else:
			queue_free()
		set_input_as_handled()


func _power() -> void:
	_click()
	powered = not powered
	running = false
	_refresh()


func _restart() -> void:
	_click()
	elapsed = 0
	running = powered
	_refresh()


func _toggle() -> void:
	_click()
	if elapsed >= duration:
		elapsed = 0
	running = powered and not running
	_refresh()


func _process(delta: float) -> void:
	if running:
		elapsed = minf(duration, elapsed + delta)
		if elapsed >= duration:
			running = false
		_refresh()


func _refresh() -> void:
	model.animate(elapsed, running, duration)
	if guided.button_pressed:
		model.tour(elapsed)
	model.room.paper.position.y = 0.46 + 0.15 * elapsed / duration
	_print_strip()
	_mix()
	play.disabled = not powered
	play.text = "Pause" if running else ("Reprendre" if elapsed > 0 and elapsed < duration else "Démonstration")
	power.set_pressed_no_signal(powered)
	power.text = "◉  Marche" if powered else "○  Arrêt"
	meter.seconds = elapsed
	meter.queue_redraw()
	lamps.text = "  ●  " + ("EN MARCHE" if running else ("ARRÊT" if not powered else "VEILLE"))
	lamps.modulate = (Color("95e3af") if int(elapsed * 4) % 2 == 0 else Color("69b88d")) if running else (GOLD if powered else Color.GRAY)


func _view(angle: float) -> void:
	if model.walk.active: model.walking(false)
	_manual()
	model.yaw = angle
	model.pitch = 0.1
	model.target = Vector3.ZERO
	model.room_enabled = false
	visit.set_pressed_no_signal(false)
	model.distance = 5.2
	model.frame()


const DETAILS := [
	["01   /   Bâti", "Le coffret métallique porte les trois bancs de tambours. Les montants latéraux et les traverses maintiennent les ensembles en place. Les engrenages sont une reconstitution décorative."],
	["02   /   Tambours", "La façade présente trois bancs de douze colonnes. Chaque colonne porte trois tambours amovibles, soit 108 au total. Les repères blancs rendent visible leur rotation. Les vitesses sont illustratives."],
	["03   /   Tableau arrière", "Les opératrices manipulaient des cordons et des prises au dos du meuble. Sur la maquette, les boucles colorées évoquent les faisceaux de câbles. Leur disposition est décorative."],
]
var side := ScrollContainer.new()
var page := VBoxContainer.new()


func _page(heading: String) -> void:
	_end_comparison()
	_hang_up()
	_leave_workshop()
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	side.show()
	side.scroll_vertical = 0
	button(page, "Fermer le volet", side.hide)
	paragraph(heading, 21, GOLD)


func paragraph(value: String, points := 16, ink := IVORY) -> Label:
	var item := label(page, value, points, ink)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return item


func _detail(index: int) -> void:
	_page(DETAILS[index][0])
	paragraph(DETAILS[index][1])
	for i in DETAILS.size():
		button(page, DETAILS[i][0], _detail.bind(i))


var hum := preload("res://scripts/museum/ambience.gd").new()
var audio_on := false


var room_audio := preload("res://scripts/museum/ambience.gd").new()
var sound: Button


func _toggle_audio() -> void:
	_audio(not audio_on)
	profile.set_value("museum", "sound", audio_on)
	_save()


func _audio(active: bool) -> void:
	audio_on = active and (not host or host.sfx.enabled)
	sound.set_pressed_no_signal(audio_on)
	if is_instance_valid(listen):
		listen.disabled = not audio_on
	_mix()


func _gain(key: String) -> float:
	return clampf(_read(key, 0.8), 0, 1)


func _mix() -> void:
	if not audio_on or _gain("radio_gain") <= 0:
		radio.stop()
	else:
		radio.volume_db = linear_to_db(_gain("radio_gain"))
	_loop(room_audio, "room_gain", -21)
	_loop(hum, "motor_gain", -12 + 10 * model.speed)
	hum.pitch_scale = 0.75 + 0.35 * model.speed


func _loop(player: AudioStreamPlayer, key: String, db: float) -> void:
	var gain := _gain(key)
	if not audio_on or gain <= 0 or (player == hum and not running):
		player.stop()
		return
	player.volume_db = db + linear_to_db(gain)
	if not player.playing:
		player.play()


func _slider(caption: String, key: String) -> void:
	var item := paragraph(caption)
	var slider := HSlider.new()
	slider.value = round(_gain(key) * 100)
	item.text = "%s   %d %%" % [caption, slider.value]
	slider.value_changed.connect(func(value):
		item.text = "%s   %d %%" % [caption, value]
		profile.set_value("museum", key, value / 100.0)
		_mix())
	page.add_child(slider)


func _click() -> void:
	if audio_on and host and _gain("click_gain") > 0:
		host.sfx.play("detent", -1 + linear_to_db(_gain("click_gain")))


const History := preload("res://scripts/museum/history.gd")
var passed := {}
var split: Button


func _history() -> void:
	_page("Visite guidée   ·   %d / 6" % passed.size())
	for i in History.VISIT.size():
		var entry: Array = History.VISIT[i]
		var item := button(page, "%s  %s" % ["✓" if passed.has(i) else str(i + 1), entry[0]], _chapter.bind(i))
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	paragraph("Chaque chapitre présente la maquette sous un angle différent. Répondez à la question pour valider l’étape.")


func _chapter(i: int) -> void:
	chapter = i
	_manual()
	var entry: Array = History.VISIT[i]
	_page("%d / 6   ·   %s" % [i + 1, entry[0]])
	split.button_pressed = i == 3
	model.visit(false)
	visit.set_pressed_no_signal(false)
	model.separate(i == 3)
	model.yaw = entry[5]
	model.frame()
	paragraph(entry[1])
	paragraph(entry[2], 17, GOLD)
	var feedback := Label.new()
	for choice in 2:
		button(page, entry[3][choice], _answer.bind(i, choice, feedback))
	page.add_child(feedback)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if i < 5:
		button(page, "Chapitre suivant", _chapter.bind(i + 1))
	button(page, "Sommaire", _history)
	paragraph(entry[6], 13)


func _answer(i: int, choice: int, feedback: Label) -> void:
	if choice == History.VISIT[i][4]:
		passed[i] = true
		_save()
		feedback.text = "Bonne réponse !   %d / 6" % passed.size()
	else:
		feedback.text = "Relisez le récit et réessayez."


var record := -1
var strip: Label
var receipt: Label
var printout := ""
var last_char := -1


func _archives() -> void:
	_page("Salle des archives")
	paragraph("Dossiers du simulateur   ·   Choisissez un document pour charger son texte et ses réglages publiés.")
	for i in HistoricalMessages.MESSAGES.size():
		var entry: Dictionary = HistoricalMessages.MESSAGES[i]
		var item := button(page, "%02d   /   %s" % [i + 1, entry.title], _document.bind(i))
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _document(i: int) -> void:
	record = i
	var entry: Dictionary = HistoricalMessages.MESSAGES[i]
	_page(entry.title)
	button(page, "Tous les dossiers", _archives)
	paragraph(entry.description, 15)
	button(page, "Rejouer la transmission", _restart)
	if host:
		button(page, "Appliquer ces réglages à Enigma", _transfer)
		transfer_status = paragraph("Le transfert remplace les réglages actuels.", 14, GOLD)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", plate(Color("e5d7b4"), 14))
	page.add_child(paper)
	var sheet := VBoxContainer.new()
	paper.add_child(sheet)
	var heading := label(sheet, "Nº 0%d   /   TRANSMISSION" % (i + 1), 17, Color("963625"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paper(sheet, "COPIE PÉDAGOGIQUE   •   " + entry.machine)
	_paper(sheet, "REÇU\n" + entry.cipher)
	strip = _paper(sheet, "TÉLÉIMPRIMEUR\n")
	_paper(sheet, "ORIGINAL TRANSCRIT\n" + entry.plain)
	receipt = _paper(sheet, "")
	var machine := SettingsCode.machine(entry.settings)
	printout = machine.encode(entry.cipher)
	last_char = -1
	elapsed = 0
	running = false
	_refresh()
	paragraph("Reconstitution à réglages connus. Les mouvements de la maquette accompagnent le récit.", 14)


func _paper(sheet: VBoxContainer, value: String) -> Label:
	var item := label(sheet, value, 14, Color("302e24"))
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var typeface := SystemFont.new()
	typeface.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "Courier New"])
	item.add_theme_font_override("font", typeface)
	return item


func _print_strip() -> void:
	if not is_instance_valid(strip) or not strip.is_inside_tree():
		return
	var count := int(printout.length() * clampf((elapsed - 2) / 20, 0, 1))
	if count == last_char:
		return
	if audio_on and host and _gain("print_gain") > 0 and count > last_char and count > 0:
		host.sfx.play("key_down", -12 + linear_to_db(_gain("print_gain")))
	last_char = count
	var line := ""
	for i in count:
		if i and i % 5 == 0:
			line += " "
		line += printout[i]
	strip.text = "TÉLÉIMPRIMEUR\n" + line + ("▌" if count < printout.length() else "")
	if count == printout.length():
		var original := EnigmaMachine.letters_only(HistoricalMessages.MESSAGES[record].plain)
		receipt.text = "CONFORME   /   %d LETTRES" % count if printout == original else "ÉCART AVEC LA TRANSCRIPTION"
	else:
		receipt.text = "En attente" if count == 0 else "Réception   %d / %d" % [count, printout.length()]


var twin := SubViewportContainer.new()
var transfer_status: Label


func _setup_twin() -> void:
	body.add_child(twin)
	twin.stretch = true
	twin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	twin.hide()
	if not host:
		return
	var screen := SubViewport.new()
	screen.world_3d = host.get_world_3d()
	screen.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	twin.add_child(screen)
	var lens := Camera3D.new()
	screen.add_child(lens)
	lens.near = 0.02
	lens.fov = 43
	var fit := func():
		var target := Vector3(0, 0.13, 0)
		var ratio := twin.size.y / maxf(twin.size.x, 1)
		lens.position = target + Vector3(0.27, 0.62, 0.67) * maxf(1, ratio * 0.84)
		lens.look_at(target)
	twin.resized.connect(fit)
	fit.call()
	lens.environment = host.camera.environment
	twin_toggle = button(controls, "Côte à côte", func(): twin.visible = not twin.visible)
	twin_toggle.toggle_mode = true
	bombe_marker = Marker.new()
	enigma_marker = Marker.new()
	model.add_child(bombe_marker)
	twin.add_child(enigma_marker)
	side.hidden.connect(_end_comparison)
	button(controls, "Comparer", _compare)


func _transfer() -> void:
	if not host or record < 0:
		return
	if host.controller.auto_typing or not host.tutorial.user_state.is_empty():
		transfer_status.text = "Terminez la frappe ou le didacticiel avant le transfert."
		return
	var st := SettingsCode.complete(HistoricalMessages.MESSAGES[record].settings)
	st.rotors = PackedStringArray(st.rotors)
	var error: String = host.controller.apply_settings(st)
	transfer_status.text = error if error else "Réglages appliqués à Enigma. Ruban conservé."


var guided: Button
var visit: Button


func _manual() -> void:
	guided.set_pressed_no_signal(false)


func _guide() -> void:
	if comparing: side.hide()
	if guided.button_pressed:
		model.visit(true)
		visit.set_pressed_no_signal(true)
		if model.exploded:
			model.separate(false)
			split.set_pressed_no_signal(false)
		_restart()


func _workshop() -> void:
	_manual()
	_view(0)
	_page("Atelier mécanique")
	running = false
	_refresh()
	model.workshop = true
	model.separate(false)
	if model.movement.is_valid(): model.movement.custom_step(1)
	split.set_pressed_no_signal(false)
	model.distance = 6.3
	model.pitch = 0
	model.yaw = 0
	model.frame()
	_guide_controls()
	button(page, "Maintenance fictive", _maintenance)
	slot_info = paragraph("", 16, GOLD)
	inspection = preload("res://scripts/museum/inspection.gd").new()
	page.add_child(inspection)
	description = paragraph("Fût peint, moyeu en laiton, axe en acier et bague de roulement à l’arrière. Glissez ici pour tourner la pièce, utilisez la molette pour zoomer.", 14)
	_slot_info()
	button(page, "Replacer le tambour", model.replace_wheel)
	paragraph("Ouvrez un panneau pour voir les engrenages décoratifs. Lancez la démonstration pour les observer en mouvement.")
	var row := HBoxContainer.new()
	page.add_child(row)
	for i in 3:
		var control := button(row, "Volet %d" % (i + 1), _panel.bind(i))
		panels.append(control)
		control.toggle_mode = true
		control.button_pressed = model.doors[i].get_meta("open", false)


func _panel(i: int) -> void:
	model.open_panel(i, not model.doors[i].get_meta("open", false))
	_click()


var slot_info: Label
var inspection: SubViewportContainer
var description: Label


func _slot_info() -> void:
	if model.workshop and is_instance_valid(slot_info):
		inspection.visible = model.detached >= 0
		description.visible = inspection.visible
		if inspection.visible:
			inspection.examine(model.wheels[model.detached])
		slot_info.text = "Glissez un tambour vers le bas pour le retirer." if model.detached < 0 else "Tambour %03d retiré. Glissez-le sur le cercle doré." % (model.detached + 1)


func _leave_workshop() -> void:
	if fault >= 0:
		_fault(-1)
	if model.workshop:
		model.workshop = false
		model.replace_wheel()
		panels.clear()
		for i in 3:
			model.open_panel(i, false)
		if stage >= 3:
			model.separate(false)
			split.set_pressed_no_signal(false)


const STEPS := [
	"Maquette assemblée. Avancez pour ouvrir les volets.",
	"Les volets pivotent sur leurs charnières. Observez les trois compartiments.",
	"Le tambour 054 est retiré. Examinez son axe dans le volet.",
	"Le tableau de câblage recule pour dégager le dos du bâti.",
	"La façade se détache du bâti. Faites pivoter la vue pour observer les trois ensembles.",
]
var stage := 0
var instructions: Label
var previous_step: Button
var next_step: Button
var panels: Array[Button] = []


func _step(index: int) -> void:
	stage = clampi(index, 0, STEPS.size() - 1)
	_manual()
	running = false
	model.replace_wheel()
	_refresh()
	for i in 3:
		model.open_panel(i, stage > 0)
		panels[i].set_pressed_no_signal(stage > 0)
	model.separate(stage == 4, stage == 3)
	split.set_pressed_no_signal(stage == 4)
	model.yaw = -1.07 if stage >= 3 else 0.0
	model.pitch = 0.15 if stage >= 3 else 0.0
	model.distance = 6.8 if stage >= 3 else 6.3
	model.frame()
	if stage >= 2:
		model.lift(53)
	instructions.text = "%d / 4   ·   %s" % [stage, STEPS[stage]]
	previous_step.disabled = stage == 0
	next_step.disabled = stage == 4


func _guide_controls() -> void:
	stage = 0
	instructions = paragraph(STEPS[0], 15)
	var bar := HBoxContainer.new()
	page.add_child(bar)
	previous_step = button(bar, "Retour", func(): _step(stage - 1))
	previous_step.disabled = true
	next_step = button(bar, "Suivant", func(): _step(stage + 1))
	button(bar, "Remonter", _step.bind(0))


const FAULTS := [
	["Volet", "Le volet du haut reste entrouvert. Dans cette scène, un loquet fictif le retient."],
	["Tambour", "Le tambour 054 dépasse de la façade. La scène simule une pièce mal assise sur son support."],
	["Plaque", "La plaque du bas est inclinée. La scène simule une fixation desserrée."],
]
var last_fault := -1
var fault := -1
var verdict: Label


func _maintenance() -> void:
	_page("Maintenance fictive")
	_manual()
	_view(0)
	running = false
	_refresh()
	model.separate(false)
	split.set_pressed_no_signal(false)
	paragraph("Quel élément semble mal positionné ? Faites pivoter la maquette pour comparer les trois bancs.")
	for i in FAULTS.size():
		button(page, FAULTS[i][0], _diagnose.bind(i))
	verdict = paragraph("", 16, GOLD)
	button(page, "Autre exercice", func(): _fault((last_fault + 1) % FAULTS.size()))
	button(page, "Retour à l’atelier", _workshop)
	_fault(randi_range(0, FAULTS.size() - 1))


func _fault(index: int) -> void:
	fault = index
	model.open_panel(0, index == 0)
	model.wheels[53].position = model.homes[53] + Vector3.BACK * (0.32 if index == 1 else 0.0)
	model.tags[2].rotation.z = 0.47 if index == 2 else 0.0
	if index >= 0:
		last_fault = index
		verdict.text = "Exercice en cours"


func _diagnose(choice: int) -> void:
	if fault < 0:
		return
	var correct := choice == fault
	verdict.text = ("Bien vu ! " if correct else "À revoir. ") + FAULTS[fault][1]
	_fault(-1)


var profile := ConfigFile.new()
var profile_path := "user://museum.cfg"
var chapter := -1
var missions := {}
var awards := {}


func _read(key: String, fallback: Variant) -> Variant:
	var value = profile.get_value("museum", key, fallback)
	return value if typeof(value) == typeof(fallback) else fallback


func _restore() -> void:
	if profile_path == "" or profile.load(profile_path) != OK:
		return
	chapter = clampi(_read("chapter", -1), -1, History.VISIT.size() - 1)
	record = clampi(_read("record", -1), -1, HistoricalMessages.MESSAGES.size() - 1)
	var results: Dictionary = _read("quiz", {})
	for i in History.VISIT.size():
		if results.get(i) == true:
			passed[i] = true
	missions = _read("missions", {})
	awards = _read("awards", {})
	var pose: Vector3 = _read("camera", Vector3(model.yaw, model.pitch, model.distance))
	model.visit(_read("room", false))
	visit.set_pressed_no_signal(model.room_enabled)
	if pose.is_finite():
		model.yaw = pose.x
		model.pitch = clampf(pose.y, -1.3, 1.3)
		model.distance = clampf(pose.z, 2, 13)
		model.frame()
	year = clampi(_read("year", 0), 0, 5)
	model.room.year_label.text = str(1940 + year)
	var where: Vector2 = _read("walk_position", model.walk.position)
	if where.is_finite() and model.walk.free_at(where):
		model.walk.position = where
	var look: Vector2 = _read("look", Vector2(0, -0.15))
	if look.is_finite():
		model.walk.heading = look.x
		model.walk.elevation = clampf(look.y, -1.35, 1.35)
	var doors: int = _read("doors", 0)
	for i in 3:
		model.open_panel(i, bool(doors & (1 << i)))


func _save() -> void:
	if profile_path.is_empty():
		return
	var doors := 0
	for i in 3:
		if fault < 0 and model.doors[i].get_meta("open", false):
			doors |= 1 << i
	var values := {"chapter": chapter, "quiz": passed, "record": record, "missions": missions,
		"awards": awards, "doors": doors, "room": model.room_enabled,
		"year": year, "walk_position": model.walk.position,
		"look": Vector2(model.walk.heading, model.walk.elevation),
		"camera": Vector3(model.yaw, model.pitch, model.distance)}
	for key in values:
		profile.set_value("museum", key, values[key])
	var error := profile.save(profile_path)
	if error != OK:
		push_warning("Sauvegarde du musée impossible (%s)" % error_string(error))


func _exit_tree() -> void:
	_save()


func _preferences() -> void:
	_page("Préférences du musée")
	paragraph("Image", 17, GOLD)
	_option("Éclairage de nuit", "night", false)
	_option("Pluie aux fenêtres", "rain", false)
	_option("Ombres portées", "shadows", true)
	_option("Gravures et numéros", "details", true)
	_option("Réduire les mouvements", "reduced", false)
	paragraph("Pellicule", 17, GOLD)
	_option("Noir et blanc", "monochrome", false)
	_option("Grain argentique", "grain", false)
	_option("Poussières", "dust", false)
	_option("Profondeur de champ", "depth_blur", false)
	paragraph("La mise au point suit le centre de la vue.", 14)
	paragraph("Volumes", 17, GOLD)
	_slider("Moteur", "motor_gain")
	_slider("Commandes", "click_gain")
	_slider("Téléimprimeur", "print_gain")
	_slider("Ambiance", "room_gain")
	_slider("Radio", "radio_gain")
	paragraph("Visite   ·   %d / 6 quiz validés" % passed.size(), 17, GOLD)
	if chapter >= 0:
		button(page, "Reprendre le chapitre %d" % (chapter + 1), _chapter.bind(chapter))
	if record >= 0:
		button(page, "Revoir le dernier dossier", _document.bind(record))
	button(page, "Recommencer la visite…", _confirm_reset)


func _confirm_reset() -> void:
	_page("Recommencer la visite ?")
	paragraph("La progression, les quiz, les missions et les distinctions seront effacés. Les préférences et la session Enigma seront conservées.")
	button(page, "Annuler", _preferences)
	button(page, "Effacer la progression", _reset_visit)


func _reset_visit() -> void:
	passed.clear()
	missions.clear()
	awards.clear()
	chapter = -1
	record = -1
	_save()
	_preferences()


func _option(caption: String, key: String, fallback: bool) -> void:
	var box := CheckBox.new()
	box.text = caption
	box.button_pressed = _read(key, fallback)
	box.toggled.connect(func(active):
		profile.set_value("museum", key, active)
		_apply_graphics()
		_save())
	page.add_child(box)


func _apply_graphics() -> void:
	model.graphics(_read("shadows", true), _read("details", true), _read("reduced", false))
	model.film_effects(_read("monochrome", false), _read("grain", false),
		_read("dust", false), _read("depth_blur", false))
	model.room.weather(_read("night", false), _read("rain", false), model.reduced)
	guided.disabled = model.reduced
	if model.reduced:
		_manual()


var walk_button: Button
var hint: Label
var orbit_help: String


func _walk() -> void:
	if model.walk.active:
		model.walking(false)
		return
	_manual()
	side.hide()
	model.separate(false)
	split.set_pressed_no_signal(false)
	model.visit(true)
	visit.set_pressed_no_signal(true)
	model.walking(true)
	walk_button.text = "Quitter la marche"
	hint.text = "ZQSD ou flèches pour marcher   ·   Glisser pour regarder   ·   Clic pour examiner   ·   Échap pour revenir"



const Broadcasts := preload("res://scripts/museum/broadcasts.gd")
const OBJECTS := ["Téléphone rouge", "Radio", "Calendrier", "Carte de l’Europe"]
var radio := AudioStreamPlayer.new()
var year := 0
var listen: Button


func _objects() -> void:
	_page("Objets de la salle")
	for i in OBJECTS.size():
		button(page, OBJECTS[i], _object.bind(i))


func _object(index: int) -> void:
	_page(OBJECTS[index])
	button(page, "Tous les objets", _objects)
	match index:
		0:
			paragraph("Décrochez pour recevoir une consigne fictive de la salle des archives.")
			var message := paragraph("")
			button(page, "Décrocher", func():
				model.room.receiver.position.y = 0.31
				_click()
				message.text = "Ici les archives. Pouvez-vous consulter le dossier de juillet 1941 et vérifier la transcription ?")
			button(page, "Raccrocher", func():
				_hang_up()
				message.text = "")
			button(page, "Ouvrir le dossier", _document.bind(0))
		1, 2:
			paragraph("Année   ·   %d" % (1940 + year), 20, GOLD)
			var options := HFlowContainer.new()
			page.add_child(options)
			for i in 6:
				button(options, str(1940 + i), _year.bind(i, index))
			if index == 1:
				paragraph("Bulletin reconstitué   ·   Voix de synthèse", 14)
				paragraph(Broadcasts.NEWS[year][0])
				listen = button(page, "Écouter le bulletin", _listen)
				listen.disabled = not audio_on
				paragraph("La lecture nécessite le son du musée.", 14)
				button(page, "Arrêter", radio.stop)
			else:
				button(page, "Bulletin de l’année", _object.bind(1))
				paragraph("Sélectionnez un mois pour consulter le calendrier.")
				var month := OptionButton.new()
				for name in ["Janvier", "Février", "Mars", "Avril", "Mai", "Juin", "Juillet", "Août", "Septembre", "Octobre", "Novembre", "Décembre"]:
					month.add_item(name)
				page.add_child(month)
				var grid := GridContainer.new()
				grid.columns = 7
				page.add_child(grid)
				month.item_selected.connect(_month.bind(grid))
				_month(0, grid)
		3:
			var map := TextureRect.new()
			map.texture = model.room.EUROPE
			map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			map.custom_minimum_size.y = 245
			map.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			page.add_child(map)
			paragraph("Repères d’ouest en est   ·   Bletchley Park, Paris, Rome, Berlin, Varsovie.")
			paragraph("Littoral simplifié, sans frontières. Fond de carte Natural Earth.", 14)


func _year(i: int, index: int) -> void:
	year = i
	model.room.year_label.text = str(1940 + i)
	_object(index)


func _month(index: int, grid: GridContainer) -> void:
	for cell in grid.get_children():
		grid.remove_child(cell)
		cell.queue_free()
	for day in ["Lu", "Ma", "Me", "Je", "Ve", "Sa", "Di"]:
		label(grid, day, 16, GOLD).custom_minimum_size.x = 29
	var date := Time.get_unix_time_from_datetime_dict({"year": 1940 + year, "month": index + 1, "day": 1})
	var first := Time.get_date_dict_from_unix_time(date)
	for i in (first.weekday + 6) % 7:
		label(grid, "")
	for i in 31:
		if Time.get_date_dict_from_unix_time(date + i * 86400).month != index + 1: break
		label(grid, str(i + 1))


func _listen() -> void:
	if audio_on and _gain("radio_gain") > 0:
		radio.stream = Broadcasts.NEWS[year][1]
		radio.play()


func _hang_up() -> void:
	model.room.receiver.position.y = 0.118
	radio.stop()


func _timeline() -> void:
	_page("Frise   ·   1932 – 1945")
	page.add_child(preload("res://scripts/museum/timeline.gd").new())


const Marker := preload("res://scripts/museum/part_marker.gd")
const Comparison := preload("res://scripts/museum/comparison.gd")
var bombe_marker: Marker
var enigma_marker: Marker
var twin_toggle: Button
var comparing := false
var twin_before := false


func _compare() -> void:
	_page("Bombe   /   Enigma I")
	twin_before = twin.visible
	comparing = true
	twin.show()
	twin_toggle.set_pressed_no_signal(true)
	twin_toggle.disabled = true
	var table := Comparison.new()
	table.chosen.connect(_highlight)
	page.add_child(table)


func _highlight(index: int) -> void:
	var ctrl: Node = host.controller
	var a: AABB
	var pieces: Array[AABB] = []
	_view(0)
	model.separate(false)
	if model.movement.is_valid(): model.movement.custom_step(1)
	model.yaw = PI if index == 2 else -0.12
	model.frame()
	split.set_pressed_no_signal(false)
	match index:
		0:
			a = AABB(Vector3(-0.385, -0.312, 0.35), Vector3(0.205, 0.624, 0.17))
			for i in 3:
				var center: Vector3 = ctrl.model_center(i)
				var rotor := AABB(center - Vector3(0.012, 0.045, 0.045), Vector3(0.024, 0.09, 0.09))
				pieces.append(rotor)
		1:
			a = AABB(Vector3(-1.92, -1.21, -0.33), Vector3(3.84, 2.42, 0.66))
			var box = ctrl.machine_root.find_child("Box Assembly", true, false)
			if box:
				for mesh in box.find_children("*", "MeshInstance3D", true, false):
					pieces.append(mesh.global_transform * mesh.get_aabb())
		2:
			a = AABB(Vector3(-1.74, -1.06, -0.60), Vector3(3.48, 2.12, 0.26))
			for socket in ctrl.machine_root.find_children("Banana Jack Socket*", "MeshInstance3D", true, false):
				pieces.append(socket.global_transform * socket.get_aabb())
	var area: Array[AABB] = [a]
	bombe_marker.mark(model.camera, Comparison.PAIRS[index][0], area)
	enigma_marker.mark(twin.get_child(0).get_camera_3d(), Comparison.PAIRS[index][1], pieces)


func _end_comparison() -> void:
	if not comparing: return
	comparing = false
	bombe_marker.hide()
	enigma_marker.hide()
	twin.visible = twin_before
	twin_toggle.set_pressed_no_signal(twin_before)
	twin_toggle.disabled = false
