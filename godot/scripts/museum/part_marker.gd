# Repère de visite dessiné dans la vue, sans toucher aux matériaux de la machine.
extends Control

var lens: Camera3D
var caption := ""
var bounds: Array[AABB] = []
var last_view := Transform3D()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()


func mark(camera: Camera3D, title: String, area: Array[AABB]) -> void:
	lens = camera
	caption = title
	bounds = area
	visible = not bounds.is_empty()
	queue_redraw()


func _process(_delta: float) -> void:
	if visible and last_view != lens.global_transform:
		last_view = lens.global_transform
		queue_redraw()


func _draw() -> void:
	if bounds.is_empty(): return
	var rect := Rect2(lens.unproject_position(bounds[0].get_center()), Vector2.ZERO)
	for area in bounds:
		for i in 8:
			rect = rect.expand(lens.unproject_position(area.get_endpoint(i)))
	rect = rect.grow(4).intersection(Rect2(Vector2.ZERO, size).grow(-3))
	if not rect.has_area(): return
	var gold := Color("ffce66")
	draw_rect(rect, Color(1, 0.72, 0.15, 0.11))
	draw_rect(rect, Color("192423"), false, 4)
	draw_rect(rect, gold, false, 2)
	var font := get_theme_default_font()
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16
	var pos := Vector2(clampf(rect.get_center().x - width / 2, 0, maxf(0, size.x - width)),
		clampf(rect.position.y - 27, 0, maxf(0, size.y - 25)))
	draw_rect(Rect2(pos, Vector2(width, 25)), Color("142021"))
	draw_string(font, pos + Vector2(8, 18), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, gold)
