@tool
extends Node2D
## The three hands use one sample of local time so they stay in step at rollovers.

const FONT := preload("res://scenes/game/assets/Bangers-Regular.ttf")
const INK := Color("#321907")
const GOLD := Color("#ffc85b")
const LAMP_COUNT := GameSaveManager.TOTAL_COLLECTABLES - GameSaveManager.GEARS_TO_WIND
var jewels := 0:
	set(value):
		jewels = clampi(value, 0, LAMP_COUNT)
		queue_redraw()
var lit := 0:
	set(value):
		lit = value
		queue_redraw()

var last_second := -1

func _ready() -> void:
	set_process(false)
	set_hands(10, 10, 38)

func start_clock() -> void:
	if lit != LAMP_COUNT or is_processing():
		return
	$Movement/Drive.start_rotation(-1)
	$Movement/Upper.start_rotation(1)
	$Movement/Lower.start_rotation(1)
	_sync_time()
	set_process(true)

func _process(_delta: float) -> void:
	_sync_time()

func _sync_time() -> void:
	var now := Time.get_time_dict_from_system()
	if now.second == last_second:
		return
	set_hands(now.hour, now.minute, now.second)
	if last_second >= 0:
		$Tick.play()
	last_second = now.second

func set_hands(hour: int, minute: int, second: int) -> void:
	var minutes := minute + second / 60.0
	$ClockPointerHour.rotation = TAU * (hour % 12 + minutes / 60.0) / 12.0
	$ClockPointerMinutes.rotation = TAU * minutes / 60.0
	$ClockPointerSeconds.rotation = TAU * second / 60.0

func _draw() -> void:
	for i in LAMP_COUNT:
		var lamp := Vector2.DOWN.rotated(TAU * (i + 0.5) / LAMP_COUNT) * 432
		if i < jewels:
			_jewel(lamp)
		else:
			_lamp(lamp, i < lit)
	for r in [209, 215, 307, 339]:
		draw_arc(Vector2.ZERO, r, 0, TAU, 192, Color("#92521a98"), 1.75, true)
	for i in 60:
		var direction := Vector2.UP.rotated(TAU * i / 60.0)
		if i % 5 == 0:
			draw_line(direction * 310, direction * 339, INK, 10, true)
			draw_line(direction * 316, direction * 336, GOLD, 3, true)
		else:
			draw_line(direction * 324, direction * 339, Color("#7d431a"), 3, true)
	for i in 12:
		var direction := Vector2.UP.rotated(TAU * i / 12.0)
		var point := direction * 263 + Vector2(-48, 23)
		var number := str(i if i else 12)
		draw_string(FONT, point + Vector2(1, 3), number, HORIZONTAL_ALIGNMENT_CENTER, 96, 65, Color("#fff5c3"))
		draw_string(FONT, point, number, HORIZONTAL_ALIGNMENT_CENTER, 96, 65, INK)
		_screw(direction * 387, i * PI / 6.0 + PI / 4.0)

func _screw(p: Vector2, angle: float) -> void:
	draw_circle(p + Vector2.DOWN, 13, Color("#562308"), true, -1, true)
	draw_circle(p, 11, Color("#b56a1a"), true, -1, true)
	draw_circle(p - Vector2.ONE * 1.6, 9.5, GOLD, true, -1, true)
	draw_circle(p - Vector2.ONE * 2.3, 7, Color("#ffe998"), true, -1, true)
	var slot := Vector2.RIGHT.rotated(angle) * 9.0
	draw_line(p - slot, p + slot, INK, 3, true)

func _jewel(p: Vector2) -> void:
	draw_circle(p, 20, Color("#ffe64035"), true, -1, true)
	draw_circle(p, 15, INK, true, -1, true)
	var corners := PackedVector2Array([p + Vector2.UP * 16, p + Vector2.RIGHT * 14,
			p + Vector2.DOWN * 16, p + Vector2.LEFT * 14])
	var facets := [Color("#fff798"), Color("#eb8d14"), Color("#ffcd20"), Color("#fffedd")]
	for i in 4:
		draw_colored_polygon(PackedVector2Array([p, corners[i], corners[(i+1) % 4]]), facets[i])
	draw_circle(p, 5, Color("#fffecd"), true, -1, true)

func _lamp(p: Vector2, on: bool) -> void:
	draw_circle(p + Vector2.DOWN, 13, Color("#95501d"), true, -1, true)
	draw_circle(p, 12, Color("#140902"), true, -1, true)
	draw_circle(p, 9, Color("#fe9c13") if on else Color("#5d3214"), true, -1, true)
	if on:
		draw_circle(p, 16, Color("#ffad1921"), true, -1, true)
		draw_circle(p, 6.5, Color("#fff193"), true, -1, true)
		draw_circle(p - Vector2.ONE * 2, 3.5, Color("#fffeec"), true, -1, true)
