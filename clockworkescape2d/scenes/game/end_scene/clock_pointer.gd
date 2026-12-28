@tool
extends Node2D
## Hands are drawn upright. ClockFace sets their absolute angles together.

enum Kind { HOUR, MINUTE, SECOND }
@export var kind := Kind.HOUR:
	set(value):
		kind = value
		queue_redraw()

const EDGE := Color("#ffce69")
const LEAF_STEPS := 80

func _ready() -> void:
	set_notify_local_transform(true)

func _notification(what: int) -> void:
	# Keep the cast shadow below the hand as the clock changes time.
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != Kind.SECOND:
		queue_redraw()

func _draw() -> void:
	match kind:
		Kind.HOUR:
			_leaf_hand(169.0, 18.0, 2.2)
		Kind.MINUTE:
			_leaf_hand(227.0, 10.0, 1.65)
		Kind.SECOND:
			_second_hand()

func _leaf_hand(reach: float, width: float, ridge: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in LEAF_STEPS + 1:
		var t := float(i) / LEAF_STEPS
		# A narrow neck, a curved blade widest past the midpoint, and a fine tip.
		var leaf := 1.58 * pow(sin(PI * t), 1.18) * pow(t, 0.87)
		var neck := 0.38 * (1.0 - t) * exp(-7.0 * t)
		var radius := maxf(0.42, width * (leaf + neck))
		left.append(Vector2(-radius, -t * reach))
		right.append(Vector2(radius, -t * reach))
	right.reverse()
	var outline := left + right

	draw_set_transform(Vector2(2.6, 4.0).rotated(-rotation))
	draw_colored_polygon(outline, Color("#41220845"))
	draw_polyline(outline + PackedVector2Array([left[0]]), Color("#57320a23"), 4.5, true)
	draw_set_transform(Vector2.ZERO)

	draw_colored_polygon(outline, Color("#28160c"))
	draw_colored_polygon(left + PackedVector2Array([Vector2(0, -reach), Vector2.ZERO]), Color("#704629"))
	draw_polyline(outline, Color("#1b0e06"), 3.8, true)
	draw_polyline(left.slice(5, 72), Color("#c98539"), 1.25, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2.ZERO, Vector2(-ridge, -reach * 0.46),
		Vector2(0, -reach * 0.94), Vector2(ridge, -reach * 0.46)
	]), Color("#ffbe4e"))
	draw_line(Vector2.ZERO, Vector2(0, -reach * 0.72), Color("#ffe4a3"), 1.05, true)

func _second_hand() -> void:
	var tip := Vector2(0, -328)
	var tail := Vector2(0, 64)
	draw_line(tip, tail, Color("#601904"), 6, true)
	draw_line(tip, tail, Color("#ec4b13"), 3, true)
	draw_circle(tail, 13, Color("#681807"), true, -1, true)
	draw_circle(tail, 10.5, Color("#df4713"), true, -1, true)
	draw_circle(tail, 6, EDGE, true, -1, true)
