# Vignettes originales, dessinées dans un cadre de 300 × 126.
extends Control

const PAPER := Color("e6d5aa")
const INK := Color("233c3c")
const RED := Color("a13f2e")
var year := 1932


func _ready() -> void:
	custom_minimum_size.y = 126


func box(x: float, y: float, w: float, h: float, color := INK) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func caption(x: float, y: float, text: String) -> void:
	draw_string(get_theme_default_font(), Vector2(x, y), text, HORIZONTAL_ALIGNMENT_CENTER, 84, 13, INK)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(size.x / 300, 1))
	box(0, 0, 300, 126, PAPER)
	box(12, 9, 276, 2, RED)
	box(12, 115, 276, 2, RED)
	match year:
		1932:
			for i in 3:
				var x := 60 + i * 90
				draw_circle(Vector2(x, 44), 16, INK)
				draw_arc(Vector2(x, 85), 22, PI, TAU, 30, INK, 10)
				caption(x - 42, 105, ["Rejewski", "Różycki", "Zygalski"][i])
		1938:
			for i in 6:
				var x := 22 + i * 44
				box(x, 32, 36, 62)
				for j in 3:
					draw_circle(Vector2(x + 18, 45 + 18 * j), 7, PAPER)
					draw_circle(Vector2(x + 18, 45 + 18 * j), 3, RED)
		1939:
			for x in [65, 235]:
				draw_line(Vector2(150, 43), Vector2(x, 79), INK, 3)
				draw_circle(Vector2(x, 79), 6, RED)
			draw_circle(Vector2(150, 43), 6, RED)
			caption(108, 31, "Pologne")
			caption(23, 102, "France")
			caption(193, 102, "Royaume-Uni")
		1940, 1943:
			box(40, 54, 220, 40)
			if year == 1940:
				draw_colored_polygon(PackedVector2Array([Vector2(29,54),Vector2(150,21),Vector2(271,54)]), RED)
			else:
				for x in [40,110,180]:
					draw_colored_polygon(PackedVector2Array([Vector2(x,54),Vector2(x+60,28),Vector2(x+60,54)]), RED)
			for i in 8: box(51 + i * 26, 64, 15, 17, PAPER)
			caption(108, 109, "HUT 1" if year == 1940 else "DAYTON")
		1941:
			for i in 3:
				caption(11 + i * 96, 38, ["Hut 11", "Adstock", "Wavendon"][i])
				for j in [6,5,5][i]:
					box(28 + i * 96 + j % 3 * 18, 51 + floori(j / 3.0) * 23, 14, 19, RED if i == 0 else INK)
		1942:
			box(34, 59, 232, 9)
			for i in 4:
				box(56 + i * 50, 26, 37, 76, RED if i == 0 else INK)
				for j in 7: box(61 + i * 50, 33 + j * 10, 27, 2, PAPER)
		1944:
			box(20, 80, 260, 3)
			for x in [29,116,203]:
				box(x, 65, 68, 13)
				box(x + 14, 49, 26, 17)
				box(x + 24, 33, 3, 18)
				box(x + 27, 33, 15, 8, RED)
			caption(108, 104, "6 JUIN")
		1945:
			draw_polyline(PackedVector2Array([Vector2(104,25),Vector2(150,80),Vector2(196,25)]), RED, 12, true)
			caption(108, 105, "8 MAI")
