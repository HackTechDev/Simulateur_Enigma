# Page des préférences (Ctrl+P, ou le bouton « Préférences » du panneau F1). Chaque choix
# s'applique aussitôt et se conserve (voir preferences.gd).
class_name PreferencesPanel
extends PanelContainer

var main: Node
var prefs: Preferences
var _volume: HSlider
var _volume_label: Label
var _checks := {}
var _options := {}


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.95)
	style.set_content_margin_all(18)
	style.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", style)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var title := Label.new()
	title.text = "Préférences"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)

	_caption(grid, "Volume")
	var row := HBoxContainer.new()
	_volume = HSlider.new()
	_volume.custom_minimum_size = Vector2(240, 24)
	_volume.max_value = 100
	_volume.step = 5
	_volume.value_changed.connect(func(v: float): prefs.set_value("volume", int(v)))
	_volume.drag_ended.connect(func(_c): main.sfx.play("key_down"))
	_volume_label = Label.new()
	_volume_label.custom_minimum_size.x = 60
	row.add_child(_volume)
	row.add_child(_volume_label)
	grid.add_child(row)
	_check(grid, "Sons", "key_sounds", "Touches")
	_check(grid, "", "rotor_sounds", "Rotors")
	_choice(grid, "Taille du texte", "text_scale")
	_check(grid, "Ruban", "tape_contrast", "Contraste renforcé")
	_choice(grid, "Qualité graphique", "quality")
	_choice(grid, "Apparition du fil du courant (F12)", "wire_time")
	_choice(grid, "Ouverture au lancement", "intro")

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	var defaults := Button.new()
	defaults.text = "Valeurs par défaut"
	defaults.pressed.connect(func(): prefs.reset())
	var close := Button.new()
	close.text = "Fermer (Ctrl+P)"
	close.pressed.connect(toggle)
	bottom.add_child(defaults)
	bottom.add_child(close)
	box.add_child(bottom)
	prefs.changed.connect(_refresh)
	visible = false
	_refresh()


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh()
		reset_size()


func _refresh() -> void:
	_volume.set_value_no_signal(prefs.values.volume)
	_volume_label.text = "%d %%" % prefs.values.volume
	for key in _checks:
		_checks[key].set_pressed_no_signal(prefs.values[key])
	for key in _options:
		var list: Array = Preferences.CHOICES[key]
		for i in list.size():
			if list[i][0] == prefs.values[key]:
				_options[key].select(i)


func _caption(grid: Node, text: String) -> void:
	var l := Label.new()
	l.text = text
	grid.add_child(l)


# Les boutons ne prennent pas le focus : les lettres vont toujours à la machine.
func _check(grid: Node, caption: String, key: String, text: String) -> void:
	_caption(grid, caption)
	var c := CheckBox.new()
	c.text = text
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_color_override("checkbox_unchecked_color", Color(3, 3, 3))
	c.toggled.connect(func(on: bool): prefs.set_value(key, on))
	grid.add_child(c)
	_checks[key] = c


func _choice(grid: Node, caption: String, key: String) -> void:
	_caption(grid, caption)
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	for c in Preferences.CHOICES[key]:
		o.add_item(c[1])
	o.item_selected.connect(func(i: int): prefs.set_value(key, Preferences.CHOICES[key][i][0]))
	grid.add_child(o)
	_options[key] = o
