extends Node2D
class_name MidPointCutScene

## Each side of the movement represents twenty completed rooms, not bonus items.
const DIAL := Vector2(992, 568)
const HALF := 20
const TYPEFACE := preload("res://scenes/game/assets/Bangers-Regular.ttf")
const COG := preload("res://scenes/collectables/end_scene_collectable.tscn")
const BRASS := Color("#cb914f")
const INK := Color("#251509")
const LIGHT := Color("#ffde97")
@export_range(0.0, 6.0, 0.1) var timeout := 2.2
@export_range(0.02, 0.4, 0.01) var gear_interval := 0.075
var is_finale := false
var lit := 0
var complete := false


func _ready() -> void:
	if is_finale:
		for i in HALF:
			_make_cog(i)
		lit = HALF
	$ClockFace/ClockPointerHour.rotation = PI if is_finale else -PI / 3
	$ClockFace/ClockPointerMinutes.rotation = -PI * 0.5
	$ClockFace/ClockPointerSeconds.rotation = PI * 0.5


func _process(delta: float) -> void:
	$Node/Bg_E1_1.rotation += delta * 0.035
	$Node/Bg_E3.rotation -= delta * 0.045
	if is_finale:
		$Node/Bg_E2.rotation += delta * 0.055
		$Node/Bg_E1_2.rotation -= delta * 0.035


# Mirrored trains, with adjacent gears turning in opposite directions.
func _seat(index: int) -> Vector2:
	var n := index % HALF
	var row := n / 4
	var column := n % 4 if row % 2 == 0 else 3 - n % 4
	var x := 150.0 + column * 98.0 + absf(row - 2) * 25
	return Vector2(x if index < HALF else 1984 - x, 364 + row * 102)


func _make_cog(index: int) -> EndSceneCollectable:
	var cog := COG.instantiate() as EndSceneCollectable
	add_child(cog)
	cog.z_index = 2
	cog.position = _seat(index)
	cog.rotation = PI / 10 if index % 2 else 0.0
	cog.rotation_speed = 0.45
	cog.set_rotation_direction(EndSceneCollectable.Direction.LEFT if index % 2 else EndSceneCollectable.Direction.RIGHT)
	var face: Sprite2D = cog.get_node("Sprite2D")
	cog.scale = Vector2.ONE * (104.0 / face.texture.get_width())
	return cog


func _light() -> void:
	lit += 1
	queue_redraw()


func play() -> void:
	var sequence := create_tween().set_parallel()
	for i in HALF:
		var slot := i + (HALF if is_finale else 0)
		var cog := _make_cog(slot)
		var target := cog.position
		var delay := i * gear_interval
		cog.position = DIAL + Vector2(310 if is_finale else -310, 160)
		cog.modulate.a = 0.0
		sequence.tween_property(cog, "modulate:a", 1.0, 0.18).set_delay(delay)
		sequence.tween_property(cog, "position", target, 0.56).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		sequence.tween_callback(_light).set_delay(delay + 0.56)
	await sequence.finished
	AudioManager.play_sfx("collected")
	for gear in %ClockHands.get_children():
		var direction := 1 if gear.get_index() % 2 else -1
		gear.start_rotation(direction)
	var hands := create_tween().set_parallel().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	hands.tween_property($ClockFace/ClockPointerHour, "rotation", TAU if is_finale else PI, 1.0)
	hands.tween_property($ClockFace/ClockPointerMinutes, "rotation", TAU, 1.0)
	hands.tween_property($ClockFace/ClockPointerSeconds, "rotation", TAU, 1.0)
	await hands.finished
	complete = true
	queue_redraw()
	await get_tree().create_timer(timeout).timeout


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1984, 1280), Color("#190c0499"))
	for edge in [37, 46]:
		draw_rect(Rect2(edge, edge, 1984 - 2 * edge, 1280 - 2 * edge), BRASS.darkened(0.28), false, 3)
	for x in [65, 1919]:
		for y in [65, 1215]:
			draw_circle(Vector2(x, y), 8, BRASS)
	draw_circle(DIAL, 411, INK, true, -1, true)
	draw_arc(DIAL, 418, 0, TAU, 160, BRASS, 5, true)
	draw_circle(DIAL, 295, Color("#482913"), true, -1, true)
	for i in 60:
		var v := Vector2.UP.rotated(TAU * i / 60.0)
		var hour := i % 5 == 0
		draw_line(DIAL + v * (318 if hour else 336), DIAL + v * 351, LIGHT if hour else BRASS, 7 if hour else 3, true)
	for i in 12:
		var p := DIAL + Vector2.UP.rotated(TAU * i / 12.0) * 292 + Vector2(-46, 18)
		draw_string(TYPEFACE, p, str(i if i else 12), HORIZONTAL_ALIGNMENT_CENTER, 92, 54, LIGHT)
	for i in HALF * 2:
		var p := _seat(i)
		draw_circle(p, 46, Color("#130c08"), true, -1, true)
		draw_arc(p, 44, 0, TAU, 36, BRASS.darkened(0.45), 3, true)
		draw_circle(p, 9, BRASS.darkened(0.5))
		var lamp := DIAL + Vector2.DOWN.rotated(TAU * (i + 0.5) / 40.0) * 440
		draw_circle(lamp, 11, INK, true, -1, true)
		draw_circle(lamp, 7, LIGHT if i < lit else BRASS.darkened(0.5), true, -1, true)
	var title := "CLOCKWORK RESTORED" if is_finale else "HALFWAY"
	draw_string(TYPEFACE, Vector2(0, 1128), title, HORIZONTAL_ALIGNMENT_CENTER, 1984, 88, INK)
	draw_string(TYPEFACE, Vector2(0, 1122), title, HORIZONTAL_ALIGNMENT_CENTER, 1984, 88, LIGHT if complete else BRASS)
	var count := "40 / 40" if is_finale else "20 / 40"
	draw_string(TYPEFACE, Vector2(0, 1190), count, HORIZONTAL_ALIGNMENT_CENTER, 1984, 50, LIGHT)
