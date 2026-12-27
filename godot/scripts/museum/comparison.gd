extends VBoxContainer

signal chosen(index: int)

const PAIRS := [["Tambours", "Rotors"], ["Bâti", "Coffret"], ["Panneau arrière", "Tableau avant"]]
const ROWS := [
	["Largeur", "≈ 213 à 225 cm", "27 cm"],
	["Hauteur", "≈ 200 cm", "13,5 cm"],
	["Profondeur", "≈ 60 à 80 cm", "34,5 cm"],
	["Matériaux", "Châssis métallique", "Métal, bois, plastique"],
	["Pièces mobiles", "108 tambours", "3 rotors"],
	["Entraînement", "Motorisé", "Clavier manuel"],
	["Électricité", "Moteur 220 V continu", "Pile 4,5 V pour les lampes"],
]
const SOURCES := [
	["Enigma I · MSPT, inv. 4.0.23443", "https://onlinesammlung.museumsstiftung.de/detail/collection/8c37fd41-2f49-4380-afe5-5264997390fa"],
	["Pile · Chiffriermaschine", "https://www.chiffriermaschine.com/explore/enigma-battery-62c70660d27fe2b3064f4b2a-c0009"],
	["Dimensions · The Turing Bombe", "https://bombe.org.uk/types1/"],
	["Moteur · The Turing Bombe", "https://bombe.org.uk/bombe-description/"],
]
var tabs: Array[Button] = []


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	for i in PAIRS.size():
		var tab := Button.new()
		tab.text = "   /   ".join(PAIRS[i])
		tab.toggle_mode = true
		tab.pressed.connect(select.bind(i))
		add_child(tab)
		tabs.append(tab)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 9)
	add_child(grid)
	for row in [["Repère", "Bombe BTM", "Enigma I"]] + ROWS:
		for col in 3:
			var cell := Label.new()
			cell.text = row[col]
			cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cell.size_flags_horizontal = SIZE_EXPAND_FILL
			cell.add_theme_font_size_override("font_size", 14)
			if col == 0 or row[0] == "Repère":
				cell.add_theme_color_override("font_color", Color("efc878"))
			grid.add_child(cell)
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 14)
	note.text = "Les deux vues ont des échelles différentes. Les repères montrent les emplacements, même sous un couvercle.\n\nDimensions historiques. Enigma I correspond à l’exemplaire du MSPT. Les valeurs ≈ sont arrondies pour les Bombes britanniques. La largeur varie selon la série, hors panneaux saillants. La hauteur inclut les roulettes. La profondeur va du capot aux roulettes. Les tensions concernent des usages différents."
	add_child(note)
	for entry in SOURCES:
		var link := Button.new()
		link.text = entry[0] + " ↗"
		link.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		link.tooltip_text = entry[1]
		link.pressed.connect(OS.shell_open.bind(entry[1]))
		add_child(link)
	select(0)


func select(index: int) -> void:
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == index)
	chosen.emit(index)
