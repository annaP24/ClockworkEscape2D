extends Node2D
class_name MidPointCutScene

signal wound
signal turn_key
enum Stage { FIRST, SECOND, WIND, MASTERY }

const ESCAPE := preload("res://scenes/game/end_scene/escape.gd")
const KEY := preload("res://scenes/game/end_scene/assets/key_warm_brass.png")
const DIAL := Vector2(992, 568)
const ClockFace := preload("res://scenes/game/end_scene/clock_face.gd")
const HALF := ClockFace.LAMP_COUNT / 2
const TYPEFACE := preload("res://scenes/game/assets/Bangers-Regular.ttf")
const COG := preload("res://scenes/collectables/end_scene_collectable.tscn")
const BRASS := Color("#cb914f")
const INK := Color("#251509")
const LIGHT := Color("#ffde97")
@export_range(0.0, 6.0, 0.1) var timeout := 2.2
@export_range(1.0, 12.0, 0.1) var finale_hold := 3.8
@export_range(0.02, 0.4, 0.01) var gear_interval := 0.075
var stage := Stage.FIRST
var total := 0
var in_last_level := false
var carrying_key := false
var waiting_for_key := false
var running := false
var title := ""
var caption := ""
var cogs: Array[EndSceneCollectable] = []
@onready var clock: ClockFace = $ClockFace


func _ready() -> void:
	set_process_input(false)
	var installed := 0 if stage == Stage.FIRST else HALF
	if stage in [Stage.WIND, Stage.MASTERY]:
		installed = ClockFace.LAMP_COUNT
		clock.jewels = total - GameSaveManager.GEARS_TO_WIND
	for i in installed:
		_make_cog(i)
	clock.lit = installed
	if stage == Stage.MASTERY:
		clock.jewels -= 1
		_start_movement()


func _process(delta: float) -> void:
	if not running:
		return
	$Node/Bg_E1_1.rotation += delta * 0.035
	$Node/Bg_E3.rotation -= delta * 0.045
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
	cog.rotation_speed = 0.0
	cogs.append(cog)
	cog.set_rotation_direction(EndSceneCollectable.Direction.LEFT if index % 2 else EndSceneCollectable.Direction.RIGHT)
	var face: Sprite2D = cog.get_node("Sprite2D")
	cog.scale = Vector2.ONE * (104.0 / face.texture.get_width())
	return cog


## The prologue uses this chamber before any of the repair scenes.
func prepare_intro() -> void:
	for i in ClockFace.LAMP_COUNT:
		_make_cog(i).rotation_speed = 0.6
	clock.lit = ClockFace.LAMP_COUNT
	running = true


func _light() -> void:
	# Two collected gears power each of the 40 stations on the dial.
	clock.lit += 1
	caption = "%d / %d gears" % [clock.lit * 2, GameSaveManager.GEARS_TO_WIND]
	queue_redraw()


func play(replaying := false) -> bool:
	match stage:
		Stage.FIRST, Stage.SECOND:
			await _repair()
			return false
		Stage.WIND:
			await _wind()
		Stage.MASTERY:
			await _finish_collection()
	var curtain := CanvasLayer.new()
	curtain.layer = 15
	add_child(curtain)
	var ending := ESCAPE.new()
	curtain.add_child(ending)
	return await ending.show_results(total, replaying)


func _repair() -> void:
	var second := stage == Stage.SECOND
	title = "Repairing the clock"
	var sequence := create_tween().set_parallel()
	for i in HALF:
		var slot := i + (HALF if second else 0)
		var cog := _make_cog(slot)
		var target := cog.position
		var delay := i * gear_interval
		cog.position = DIAL + Vector2(310 if second else -310, 160)
		cog.modulate.a = 0.0
		sequence.tween_property(cog, "modulate:a", 1.0, 0.18).set_delay(delay)
		sequence.tween_property(cog, "position", target, 0.56).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		sequence.tween_callback(_light).set_delay(delay + 0.56)
	await sequence.finished
	AudioManager.play_sfx("collected")
	title = "Clock repaired" if second else "Halfway there"
	if second:
		var hint := "Find the key in Level 40"
		if in_last_level:
			hint = "Climb the far right wall" if carrying_key else "Find the key, then climb the far right wall"
		caption += "    •    " + hint
	queue_redraw()
	await get_tree().create_timer(timeout).timeout


func _input(event: InputEvent) -> void:
	if not waiting_for_key:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		waiting_for_key = false
		set_process_input(false)
		turn_key.emit()


func _wind() -> void:
	var key := Sprite2D.new()
	key.texture = KEY
	key.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	key.material = clock.material
	key.z_index = 14
	key.position = DIAL + Vector2(-30, -50)
	key.rotation = 1.05
	key.offset.x = -KEY.get_width() * 0.42
	key.scale = Vector2.ONE * (48.0 / KEY.get_width())
	add_child(key)
	var insert := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	insert.tween_property(key, "position", DIAL, 0.55)
	insert.tween_property(key, "rotation", PI / 2, 0.55)
	insert.tween_property(key, "scale", Vector2.ONE * (182.0 / KEY.get_width()), 0.55)
	await insert.finished
	AudioManager.play_sfx("click")
	title = "Wind the clock"
	caption = "Press A to turn the key" if GameSession.is_joypad_connected else "Press Space to turn the key"
	queue_redraw()
	waiting_for_key = true
	set_process_input(true)
	await turn_key
	caption = ""
	queue_redraw()
	var turn := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for step in 4:
		turn.tween_property(key, "rotation", PI / 2 * (step + 2), 0.29)
		turn.tween_callback(AudioManager.play_sfx.bind("click"))
	turn.tween_property(key, "scale", Vector2.ZERO, 0.18)
	await turn.finished
	key.queue_free()
	AudioManager.play_sfx("ground_reached")
	_start_movement()
	wound.emit()
	title = "Clockwork restored"
	caption = "Time flows again"
	queue_redraw()
	await get_tree().create_timer(finale_hold).timeout
	if total == GameSaveManager.TOTAL_COLLECTABLES:
		await _finish_collection()


func _start_movement() -> void:
	running = true
	clock.start_clock()
	for cog in cogs:
		cog.rotation_speed = 0.45
	var flash := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	flash.tween_property(self, "modulate", Color(1.65, 1.42, 1.05), 0.14)
	flash.tween_property(self, "modulate", Color.WHITE, 0.85)


func _finish_collection() -> void:
	clock.jewels = ClockFace.LAMP_COUNT
	title = "Master of Clockwork"
	caption = "Every gear has found its place"
	queue_redraw()
	AudioManager.play_sfx("collected")
	for cog in cogs:
		var shine := create_tween()
		shine.tween_property(cog, "modulate", Color(1.8, 1.65, 1.15), 0.38).set_delay(cog.position.y * 0.001)
	await get_tree().create_timer(2.6).timeout


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1984, 1280), Color("#190c0499"))
	for edge in [37, 46]:
		draw_rect(Rect2(edge, edge, 1984 - 2 * edge, 1280 - 2 * edge), BRASS.darkened(0.28), false, 3)
	for x in [65, 1919]:
		for y in [65, 1215]:
			draw_circle(Vector2(x, y), 8, BRASS)
	for i in HALF * 2:
		var p := _seat(i)
		draw_circle(p, 46, Color("#130c08"), true, -1, true)
		draw_arc(p, 44, 0, TAU, 36, BRASS.darkened(0.45), 3, true)
		draw_circle(p, 9, BRASS.darkened(0.5))
	draw_string(TYPEFACE, Vector2(0, 1128), title, HORIZONTAL_ALIGNMENT_CENTER, 1984, 88, INK)
	draw_string(TYPEFACE, Vector2(0, 1122), title, HORIZONTAL_ALIGNMENT_CENTER, 1984, 88, LIGHT)
	draw_string(TYPEFACE, Vector2(0, 1190), caption, HORIZONTAL_ALIGNMENT_CENTER, 1984, 48, LIGHT)
