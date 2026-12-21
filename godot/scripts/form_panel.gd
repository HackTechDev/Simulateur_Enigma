# Aperçu du formulaire de message (F1, onglet Texte, « Formulaire ») : champs à compléter, puis
# enregistrement en PNG, une image A4 par page, à imprimer. Voir message_form.gd.
class_name FormPanel
extends PanelContainer

const PREVIEW_HEIGHT := 640.0
const FIELDS := [["office", "Dienststelle (service)"], ["number", "Spruch Nr. (numéro)"], ["by", "durch (opérateur)"],
	["from", "von (indicatif de l'expéditeur)"], ["to", "an (indicatif du destinataire)"],
	["remarks", "Vermerke (remarques)"], ["sender", "Absendende Stelle (unité)"]]

var main: Node
var form: MessageForm
var page := 0
var _viewport: SubViewport
var _edits := {}
var _cipher := ""
var _pager: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", OperatorDay._style())
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(MessageForm.PAGE)
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	form = MessageForm.new()
	_viewport.add_child(form)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	add_child(row)
	var preview := TextureRect.new()
	preview.texture = _viewport.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size = Vector2(PREVIEW_HEIGHT * MessageForm.PAGE.x / MessageForm.PAGE.y, PREVIEW_HEIGHT)
	row.add_child(preview)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	side.custom_minimum_size.x = 300
	row.add_child(side)
	var title := Label.new()
	title.text = "Formulaire de message"
	title.add_theme_font_size_override("font_size", 20)
	side.add_child(title)
	for f in FIELDS:
		var l := Label.new()
		l.text = f[1]
		side.add_child(l)
		var e := LineEdit.new()
		e.max_length = 32
		e.text_changed.connect(func(t: String):
			form.fields[f[0]] = t
			_redraw())
		side.add_child(e)
		_edits[f[0]] = e
	_pager = Label.new()
	side.add_child(_pager)
	var pages := HBoxContainer.new()
	_button(pages, "Page précédente", func(): _go(page - 1))
	_button(pages, "Page suivante", func(): _go(page + 1))
	side.add_child(pages)
	var bottom := HBoxContainer.new()
	_button(bottom, "Enregistrer (PNG)", save)
	_button(bottom, "Fermer", close)
	side.add_child(bottom)
	visible = false


func _button(parent: Node, text: String, on_press: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(on_press)
	parent.add_child(b)


## Remplit le formulaire avec le ruban ; renvoie un message d'erreur, ou "".
func open() -> String:
	var tape: Array = main.hud.get_tape()
	if tape[1] == "":
		return "Le ruban est vide : chiffrez d'abord un texte."
	_cipher = tape[1]
	var now := Time.get_datetime_dict_from_system()
	var time := "%02d%02d" % [now.hour, now.minute]
	form.fields.merge({"date": "%d.%d." % [now.day, now.month], "time": time,
		"header": MessageForm.header_for(main.hud.tape_start, tape[0], tape[1], time)}, true)
	visible = true
	main.controller.typing_enabled = false   # les lettres vont aux champs
	_go(0)
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	return ""


func close() -> void:
	visible = false
	main.controller.typing_enabled = true


func pages() -> int:
	return maxi(1, ceili(_cipher.length() / float(MessageForm.PER_PAGE)))


func _go(p: int) -> void:
	page = clampi(p, 0, pages() - 1)
	form.letters = _cipher.substr(page * MessageForm.PER_PAGE, MessageForm.PER_PAGE)
	form.fields.page = "Blatt %d / %d" % [page + 1, pages()] if pages() > 1 else ""
	_pager.text = "Page %d sur %d · %d lettres" % [page + 1, pages(), _cipher.length()]
	_redraw()


func _redraw() -> void:
	form.queue_redraw()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## Image PNG de chaque page.
func render_pages() -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	var shown := page
	for p in pages():
		_go(p)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		out.append(_viewport.get_texture().get_image().save_png_to_buffer())
	_go(shown)
	return out


## Une image par page ; à partir de la deuxième, le nom du fichier reçoit un numéro.
func save() -> void:
	var images := await render_pages()
	main.save_files("formulaire-enigma", "png", "image/png", images, "Formulaire enregistré")
