extends Node2D
## Service shaft below the clock. Its centre line runs down to the T1 spawn.

const HEIGHT := 2176.0
const INK := Color("#170d0a")
const IRON := Color("#472411")
const BRASS := Color("#a26327")
const GLINT := Color("#f8c46b")
const BACK := preload("res://scenes/ui/assets/bg_gears/BG_E4_warm_brass.png")
const SHADOW := preload("res://scenes/ui/assets/bg_gears/BG_E2_warm_brass.png")


func _draw() -> void:
	# Leave room beyond the left wall while the camera is centred on the falling gear.
	draw_rect(Rect2(-1300, -HEIGHT, 3500, HEIGHT), INK)
	draw_texture_rect(BACK, Rect2(-1300, 0, 1172, 1280), false, Color("#573427"))
	_wheel(Vector2(-520, 378), 320, 24, 0.05)
	_wheel(Vector2(-600, 1095), 400, 30, 0.15)
	draw_rect(Rect2(-184, 0, 56, 1280), INK)
	draw_rect(Rect2(-179, 0, 4, 1280), BRASS)
	for i in 12:
		_bolt(Vector2(-153, 40 + i * 112), 9)
	draw_texture_rect(BACK, Rect2(-1250, -HEIGHT, 3400, HEIGHT), false, Color("#72402c"))
	for i in 5:
		var x := -700.0 + 420 * i
		var y := -HEIGHT + 570 + 460 * (i % 3)
		draw_texture_rect(SHADOW, Rect2(x - 520, y - 520, 1040, 1040), false, Color("#462417ba"))
	for x in [-800, -320, -195, 195, 320, 800, 1420]:
		draw_line(Vector2(x, -HEIGHT), Vector2(x, 0), INK, 18)
		draw_line(Vector2(x - 3, -HEIGHT), Vector2(x - 3, 0), BRASS, 2)
	for y in range(-2112, 0, 512):
		draw_rect(Rect2(-1200, y, 3350, 34), INK)
		draw_line(Vector2(-1200, y), Vector2(2150, y), BRASS, 3)
		for x in [-320, -195, 195, 320]:
			_bolt(Vector2(x, y + 17), 9)

	# Different diameters and tooth counts keep the pairs in mesh.
	_wheel(Vector2(655, -1668), 440, 32, 0.049)
	_wheel(Vector2(487, -996), 258, 19, 0.08)
	_wheel(Vector2(657, -427), 329, 24, 0.082)
	_wheel(Vector2(-494, -1350), 360, 26, 0.17)
	_wheel(Vector2(-636, -532), 470, 34, 0.08)
	for x in [-890, 920]:
		draw_rect(Rect2(x - 26, -HEIGHT, 52, HEIGHT), INK)
		draw_rect(Rect2(x - 22, -HEIGHT, 6, HEIGHT), BRASS)
		for i in 14:
			_bolt(Vector2(x, -HEIGHT + 64 + i * 160), 12)
	for y in [-HEIGHT, -31.0]:
		draw_rect(Rect2(-1280, y, 3400, 31), INK)
		draw_rect(Rect2(-1280, y + 4, 3400, 3), BRASS)
		draw_rect(Rect2(-1280, y + 23, 3400, 2), BRASS)
		for i in range(-8, 15):
			_bolt(Vector2(132 * i + 66, y + 15), 6)


func _wheel(center: Vector2, radius: float, teeth: int, angle: float) -> void:
	draw_set_transform(center, angle)
	var pitch := TAU / teeth
	for i in teeth:
		var direction := Vector2.UP.rotated(i * pitch)
		var tangent := direction.orthogonal()
		var base := direction * (radius - 32)
		var tip := direction * (radius + 18)
		var points := PackedVector2Array([base - tangent * 28, tip - tangent * 17,
				tip + tangent * 17, base + tangent * 28])
		draw_colored_polygon(points, IRON)
		draw_polyline(points, INK, 8, true)
		draw_line(points[1], points[2], BRASS, 4, true)
	for i in 6:
		var arm := Vector2.UP.rotated(TAU * i / 6) * (radius - 64)
		draw_line(Vector2.ZERO, arm, INK, radius * 0.19, true)
		draw_line(Vector2.ZERO, arm, IRON, radius * 0.16, true)
		draw_line(Vector2.ZERO, arm, Color("#643213"), radius * 0.07, true)
	for ring in [[26, 10, INK], [55, 62, INK], [48, 48, IRON], [31, 4, BRASS], [68, 3, BRASS]]:
		draw_arc(Vector2.ZERO, radius - ring[0], 0, TAU, 128, ring[2], ring[1], true)
	for i in 12:
		_bolt(Vector2.UP.rotated(TAU * i / 12) * (radius - 50), 8)
	draw_circle(Vector2.ZERO, radius * 0.31, INK, true, -1, true)
	draw_circle(Vector2.ZERO, radius * 0.28, IRON, true, -1, true)
	draw_arc(Vector2.ZERO, radius * 0.24, 0, TAU, 72, BRASS, 4, true)
	_bolt(Vector2.ZERO, radius * 0.145)
	draw_set_transform(Vector2.ZERO)


func _bolt(p: Vector2, radius: float) -> void:
	draw_circle(p, radius, INK, true, -1, true)
	draw_circle(p, radius * 0.78, BRASS, true, -1, true)
	draw_circle(p - Vector2.ONE * radius * 0.23, radius * 0.31, GLINT, true, -1, true)
