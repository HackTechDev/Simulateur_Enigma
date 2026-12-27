extends VBoxContainer

const Art = preload("res://scripts/museum/timeline_art.gd")
const IPN := ["Institut de la mémoire nationale · Pologne", "https://eng.ipn.gov.pl/download/2/24527/Firsttofightenglish.pdf#page=74"]
const TNMOC := ["National Museum of Computing", "https://www.tnmoc.org/bh-1-bombe-historical-background"]
const EVENTS := [
	[1932, "Les mathématiciens polonais", "À l’automne, Marian Rejewski, Jerzy Różycki et Henryk Zygalski commencent à travailler sur Enigma au Bureau du chiffre de l’armée polonaise.", IPN],
	[1938, "La Bomba polonaise", "À Varsovie, les ateliers AVA fabriquent six exemplaires de la Bomba conçue par Marian Rejewski. Chaque silhouette représente une machine.", IPN],
	[1939, "Le partage des travaux", "À la veille de la guerre, les spécialistes polonais présentent leurs travaux sur Enigma à leurs homologues français et britanniques.", ["National Museum of Computing", "https://www.tnmoc.org/news-releases/2018/9/24/job-up-bombe-finds-enigma-key-again"]],
	[1940, "La première Bombe britannique", "Le 14 mars, la première Bombe entre en service à Bletchley Park. L’équipe partage alors la baraque 1 avec l’infirmerie.", TNMOC],
	[1941, "Trois sites, seize machines", "À la fin de l’année, six Bombes fonctionnent dans la baraque 11 à Bletchley Park. Adstock et Wavendon en accueillent cinq chacune.", TNMOC],
	[1942, "Enigma M4", "La marine allemande introduit la M4. Cette variante d’Enigma comporte quatre rotors. Le dessin met en évidence la roue supplémentaire.", ["Crypto Museum · Famille Enigma", "https://www.cryptomuseum.com/crypto/enigma/files/enigma_tree.pdf#page=1"]],
	[1943, "Les Bombes américaines", "En juin, une première Bombe américaine entre en service à Dayton, dans l’Ohio. Les États-Unis disposent désormais de leur propre modèle.", ["NSA · Archives déclassifiées", "https://www.nsa.gov/Portals/75/documents/news-features/declassified-documents/friedman-documents/reports-research/FOLDER_185/41751349079053.pdf#page=10"]],
	[1944, "Le débarquement en Normandie", "Le 6 juin, les Alliés débarquent en Normandie. L’opération Overlord rassemble des forces navales, aériennes et terrestres.", ["Imperial War Museums · D-Day", "https://www.iwm.org.uk/sites/default/files/files/2024-06/iwm_d-day_80_press_release.pdf#page=1"]],
	[1945, "La victoire en Europe", "Le 8 mai, la victoire en Europe est célébrée après la capitulation allemande. La guerre se poursuit encore dans le Pacifique.", ["Imperial War Museums · VE Day", "https://www.iwm.org.uk/sites/default/files/files/2025-04/VEDay%20Learning%20Resource%20%281%29.pdf#page=3"]],
]
var art := Art.new()
var dates := GridContainer.new()
var heading := Label.new()
var story := Label.new()
var source := Button.new()
var index := 0


func _ready() -> void:
	add_theme_constant_override("separation", 9)
	dates.columns = 3
	add_child(dates)
	for i in EVENTS.size():
		var tab := Button.new()
		tab.text = str(EVENTS[i][0])
		tab.toggle_mode = true
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.pressed.connect(select.bind(i))
		dates.add_child(tab)
	add_child(art)
	heading.add_theme_color_override("font_color", Color("efc878"))
	heading.add_theme_font_size_override("font_size", 19)
	for item in [heading, story]:
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(item)
	source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	source.pressed.connect(func(): OS.shell_open(EVENTS[index][3][1]))
	add_child(source)
	select(0)


func select(i: int) -> void:
	index = i
	for j in EVENTS.size():
		dates.get_child(j).set_pressed_no_signal(i == j)
	var entry: Array = EVENTS[i]
	art.year = entry[0]
	art.queue_redraw()
	heading.text = entry[1]
	story.text = entry[2]
	source.text = "Source ↗   " + entry[3][0]
	source.tooltip_text = entry[3][1]
