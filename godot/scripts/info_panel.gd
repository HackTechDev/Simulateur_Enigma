# Panneau des fiches d'information (F7) : texte, images de l'article et sommaire.
extends PanelContainer

var _title: Label
var _choice: OptionButton
var _image: TextureRect
var _caption: Label
var _missing: Label
var _text: RichTextLabel
var _sheet := ""
var _index := 0


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.94)
	style.set_content_margin_all(14)
	style.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", style)
	custom_minimum_size = Vector2(560, 0)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)

	var head := HBoxContainer.new()
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var close := Button.new()
	close.text = "Fermer (F7)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): visible = false)
	head.add_child(close)
	box.add_child(head)

	_choice = OptionButton.new()
	_choice.focus_mode = Control.FOCUS_NONE
	for id in InfoSheets.ORDER:
		_choice.add_item(InfoSheets.SHEETS[id].title)
	_choice.item_selected.connect(func(i): show_sheet(InfoSheets.ORDER[i]))
	box.add_child(_choice)

	_image = TextureRect.new()
	_image.custom_minimum_size = Vector2(530, 300)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(_image)
	_missing = Label.new()
	_missing.text = "Images absentes : lancer tools/copy_info_images.sh puis réimporter le projet."
	_missing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_missing.add_theme_color_override("font_color", Color(1.0, 0.6, 0.4))
	box.add_child(_missing)

	var nav := HBoxContainer.new()
	var prev := Button.new()
	prev.text = " < "
	prev.focus_mode = Control.FOCUS_NONE
	prev.pressed.connect(func(): _show_image(_index - 1))
	var next := Button.new()
	next.text = " > "
	next.focus_mode = Control.FOCUS_NONE
	next.pressed.connect(func(): _show_image(_index + 1))
	_caption = Label.new()
	_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav.add_child(prev)
	nav.add_child(_caption)
	nav.add_child(next)
	box.add_child(nav)

	_text = RichTextLabel.new()
	_text.fit_content = false
	_text.scroll_active = true
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size.y = 120
	box.add_child(_text)

	var source := Label.new()
	source.text = InfoSheets.SOURCE
	source.add_theme_font_size_override("font_size", 13)
	source.add_theme_color_override("font_color", Color(0.7, 0.68, 0.62))
	source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(source)

	visible = false
	show_sheet(InfoSheets.ORDER[0])


## Affiche la fiche `id` (voir InfoSheets.SHEETS) et ouvre le panneau.
func show_sheet(id: String) -> void:
	if not InfoSheets.SHEETS.has(id):
		return
	_sheet = id
	var sheet: Dictionary = InfoSheets.SHEETS[id]
	_title.text = sheet.title
	_choice.select(InfoSheets.ORDER.find(id))
	_text.text = sheet.text
	_text.scroll_to_line(0)
	_show_image(0)


func current_sheet() -> String:
	return _sheet


func _show_image(i: int) -> void:
	var images: Array = InfoSheets.SHEETS[_sheet].images
	_index = posmod(i, images.size())
	var tex := InfoSheets.image(images[_index][0])
	_image.texture = tex
	_image.visible = tex != null
	_missing.visible = tex == null
	_caption.text = "%s  (%d/%d)" % [images[_index][1], _index + 1, images.size()]
