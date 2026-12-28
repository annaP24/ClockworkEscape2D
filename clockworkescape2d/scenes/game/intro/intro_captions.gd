extends CanvasLayer

const TYPE := preload("res://scenes/game/assets/Bangers-Regular.ttf")
const INK := Color("#140902")
const CREAM := Color("#ffe4a3")
var title_alpha := 0.0
var line_alpha := 0.0
var hint_alpha := 0.0
var pad := false
var ink := Control.new()


func _ready() -> void:
	layer = 5
	pad = GameSession.is_joypad_connected
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ink.draw.connect(_lettering)


func animate(t: float, drop: float, landing: float) -> void:
	var fade := 1.0 - smoothstep(drop - 0.05, drop + 0.46, t)
	title_alpha = smoothstep(3.82, 4.22, t) * fade
	line_alpha = smoothstep(4.84, 5.26, t) * fade
	hint_alpha = smoothstep(0.45, 0.9, t) * (1.0 - smoothstep(landing - 0.75, landing - 0.2, t))
	ink.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false


func _lettering() -> void:
	if title_alpha > 0.0:
		_line("Time has stopped.", 732, 60, title_alpha)
		_line("Only you can set it in motion again.", 780, 36, line_alpha)
	if hint_alpha > 0.0:
		var key := "A" if pad else "Space"
		var w := 30 if pad else 64
		var face := Color(CREAM, hint_alpha * 0.94)
		var shadow := Color(INK, hint_alpha * 0.86)
		var cap := Rect2(1170 - w, 757, w, 29)
		ink.draw_rect(cap.grow(2), shadow)
		ink.draw_rect(cap, face, false, 1.5)
		ink.draw_string(TYPE, Vector2(1170 - w, 779), key, HORIZONTAL_ALIGNMENT_CENTER, w, 20, face)
		ink.draw_string_outline(TYPE, Vector2(1181, 779), "Skip", HORIZONTAL_ALIGNMENT_LEFT, 58, 21, 5, shadow)
		ink.draw_string(TYPE, Vector2(1181, 779), "Skip", HORIZONTAL_ALIGNMENT_LEFT, 58, 21, face)


func _line(words: String, y: float, size: int, opacity: float) -> void:
	var p := Vector2(0, y + 8.0 * (1.0 - opacity))
	ink.draw_string(TYPE, p + Vector2(0, 4), words, HORIZONTAL_ALIGNMENT_CENTER, 1280, size, Color(INK, opacity))
	ink.draw_string(TYPE, p, words, HORIZONTAL_ALIGNMENT_CENTER, 1280, size, Color(CREAM, opacity))


func fade_out() -> void:
	var cover := ColorRect.new()
	cover.color = Color(INK, 0)
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await create_tween().tween_property(cover, "color:a", 1.0, 0.16).finished
