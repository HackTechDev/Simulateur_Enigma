# Quatre rouleaux, avec entraînement du chiffre suivant en fin de tour.
extends Control

var seconds := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(130, 40)
	clip_contents = true


func _draw() -> void:
	var ink := Color("ffe9b6")
	var rim := Color("836a45")
	var font := get_theme_default_font()
	draw_rect(Rect2(0, 0, 130, 40), rim)
	draw_rect(Rect2(1, 1, 128, 38), Color("131a18"))
	var ticks := seconds * 100
	for i in 4:
		var step := pow(10, 3 - i)
		var digit := int(ticks / step) % 10
		var carry := clampf(fmod(ticks, step) - step + 1, 0, 1)
		var x := 5 + i * 24 + (7 if i > 1 else 0)
		draw_rect(Rect2(x, 3, 21, 34), Color("313534"))
		draw_rect(Rect2(x, 20, 21, 17), Color("222728"))
		for j in 2:
			var y := 28 + 34 * (j - carry)
			if y > 4 and y < 58:
				draw_string(font, Vector2(x, y), str((digit + j) % 10), HORIZONTAL_ALIGNMENT_CENTER, 21, 22, ink)
		draw_line(Vector2(x, 20), Vector2(x + 21, 20), Color(0, 0, 0, 0.37))
	draw_circle(Vector2(55, 29), 2, ink)
	draw_string(font, Vector2(111, 28), "s", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	draw_rect(Rect2(1, 1, 128, 3), Color("131a18"))
	draw_rect(Rect2(1, 36, 128, 3), Color("131a18"))
