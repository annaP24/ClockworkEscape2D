extends Control
## Forty two-gear stations around a brass bezel. Only winding starts the hands.
const INK := Color("#321604")
const HONEY := Color("#e59735")
const CREAM := Color("#fff1bb")
var gears := 0
var restored := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_progress(total: int, wound: bool) -> void:
	gears = clampi(total, 0, GameSaveManager.GEARS_TO_WIND)
	restored = wound
	queue_redraw()

func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	if r < 1:
		return
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * r / 24.0)
	draw_circle(Vector2.DOWN, 24, INK, true, -1, true)
	draw_circle(Vector2.ZERO, 23, HONEY, true, -1, true)
	draw_arc(Vector2.ZERO, 22.4, PI, TAU, 48, CREAM, 1.6, true)
	draw_circle(Vector2.ZERO, 20.5, INK, true, -1, true)
	draw_circle(Vector2.ZERO, 18.5, Color("#ffdf86") if restored else Color("#412410"), true, -1, true)
	if restored:
		draw_circle(Vector2(-1, -1), 16.8, CREAM, true, -1, true)
	else:
		var theta := TAU * gears / GameSaveManager.GEARS_TO_WIND
		if gears:
			draw_arc(Vector2.ZERO, 17.0, -PI / 2, -PI / 2 + theta, 80, HONEY, 3.2, true)
	var color := INK if restored else Color("#ffde97")
	for i in 12:
		var u := Vector2.UP.rotated(i * TAU / 12)
		draw_line(u * (12.6 if i % 3 == 0 else 14.1), u * 16.5, color, 1.9 if i % 3 == 0 else 1.12, true)
	draw_line(Vector2.ZERO, Vector2(-8,-5), color, 3.1, true)
	draw_line(Vector2.ZERO, Vector2(9,-9), color, 2.2, true)
	draw_circle(Vector2.ZERO, 3, INK, true, -1, true)
	draw_circle(Vector2.ZERO, 1.6, HONEY, true, -1, true)
