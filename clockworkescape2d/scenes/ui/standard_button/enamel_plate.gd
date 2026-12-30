@tool
extends Control
## Used by rectangular menu actions and the selectable save-card headers.
## The source plates are drawn at twice their intended size.

const SMALL := preload("res://scenes/ui/standard_button/enamel.svg")
const SMALL_LIT := preload("res://scenes/ui/standard_button/enamel_lit.svg")
const LARGE := preload("res://scenes/ui/standard_button/enamel_large.svg")
const LARGE_LIT := preload("res://scenes/ui/standard_button/enamel_large_lit.svg")
const CREAM := Color("#ffe4b2")
const GOLD := Color("#ffe49a")

@export var lit := false:
	set(value):
		lit = value
		queue_redraw()


func _draw() -> void:
	var face := SMALL_LIT if lit else SMALL
	if size.y >= 68:
		face = LARGE_LIT if lit else LARGE

	# Keep the corners, side highlights and diamonds proportional. Only the
	# plain middle stretches for wide labels such as the story chapters.
	var src := face.get_size()
	var edge := roundf(src.x * 0.25)
	var cap := minf(size.x / 2.0, edge * size.y / src.y)
	draw_texture_rect_region(face, Rect2(0, 0, cap, size.y), Rect2(0, 0, edge, src.y))
	draw_texture_rect_region(face, Rect2(cap, 0, size.x - cap * 2, size.y),
			Rect2(edge, 0, src.x - edge * 2, src.y))
	draw_texture_rect_region(face, Rect2(size.x - cap, 0, cap, size.y),
			Rect2(src.x - edge, 0, edge, src.y))
