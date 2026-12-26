extends Window

const GOLD := Color("efc878")
const IVORY := Color("f6efdb")
const STEEL := Color("283938")
var model := preload("res://scripts/museum/exhibit.gd").new()
var host: Node
var column := VBoxContainer.new()
var body := HBoxContainer.new()
var controls := HFlowContainer.new()
var meter := Label.new()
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
	meter.add_theme_stylebox_override("normal", plate(Color("080e0f"), 6))
	meter.add_theme_font_size_override("font_size", 20)
	meter.add_theme_color_override("font_color", IVORY)
	add_child(hum)
	var sound := button(header, "Son", func(): _audio(not audio_on))
	sound.toggle_mode = true
	sound.button_pressed = host != null and host.sfx.enabled
	_audio(sound.button_pressed)
	power = button(header, "Alimentation", _power)
	full = button(header, "Plein écran", _fullscreen)
	button(header, "Fermer", queue_free)
	column.add_child(body)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	model.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(model)
	model.selected.connect(_detail)
	body.add_child(side)
	side.custom_minimum_size.x = 354
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(page)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 12)
	side.hide()
	label(column, "Maquette illustrative   ·   Clic pour la fiche   /   Glisser pour tourner   ·   Molette pour zoomer   ·   Cycle de 24 s", 14, GOLD)
	column.add_child(controls)
	play = button(controls, "Démonstration", _toggle)
	button(controls, "Recommencer", _restart)
	button(controls, "Façade", func(): _view(-0.12))
	button(controls, "Câblage arrière", func(): _view(PI))
	split = button(controls, "Vue éclatée", func(): model.separate(not model.exploded))
	split.toggle_mode = true
	button(controls, "Fiches", _detail.bind(0))
	button(controls, "Visite guidée", _history)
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
	model.animate(elapsed)
	hum.volume_db = -14 if running else -27
	play.disabled = not powered
	play.text = "Pause" if running else ("Reprendre" if elapsed > 0 and elapsed < duration else "Démonstration")
	power.text = "Couper" if powered else "Allumer"
	meter.text = " %02d  ·  %02d  s " % [int(elapsed), int(elapsed * 100) % 100]
	lamps.text = "  ●  " + ("EN MARCHE" if running else ("ARRÊT" if not powered else "VEILLE"))
	lamps.modulate = (Color("95e3af") if int(elapsed * 4) % 2 == 0 else Color("69b88d")) if running else (GOLD if powered else Color.GRAY)


func _view(angle: float) -> void:
	model.yaw = angle
	model.pitch = 0.1
	model.distance = 5.2
	model.frame()


const DETAILS := [
	["01   /   Bâti", "Le coffret métallique porte les trois bancs de tambours. Les montants latéraux et les traverses maintiennent les ensembles en place. La vue éclatée sépare les pièces pour la visite."],
	["02   /   Tambours", "La façade présente trois bancs de douze colonnes. Chaque colonne porte trois tambours amovibles, soit 108 au total. Les repères blancs rendent visible leur rotation. Les vitesses sont illustratives."],
	["03   /   Tableau arrière", "Les opératrices manipulaient des cordons et des prises au dos du meuble. Sur la maquette, les boucles colorées évoquent les faisceaux de câbles. Leur disposition est décorative."],
]
var side := ScrollContainer.new()
var page := VBoxContainer.new()


func _page(heading: String) -> void:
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


func _audio(active: bool) -> void:
	audio_on = active
	if not active:
		hum.stop()
	elif not hum.playing:
		hum.play()
	hum.volume_db = -14 if running else -27


func _click() -> void:
	if audio_on and host:
		host.sfx.play("detent", -3)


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
	var entry: Array = History.VISIT[i]
	_page("%d / 6   ·   %s" % [i + 1, entry[0]])
	split.button_pressed = i == 3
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
		feedback.text = "Bonne réponse !   %d / 6" % passed.size()
	else:
		feedback.text = "Relisez le récit et réessayez."
