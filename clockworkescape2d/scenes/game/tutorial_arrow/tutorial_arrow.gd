@tool
extends Node2D
## Space dots along the path and align the chevron with the last visible dot.

var _path := Curve2D.new()

@export var target := Vector2(0, -160):
	set(value):
		target = value
		_rebuild_path()

## Offset from takeoff to the top of the jump. Use the target for a jump
## that ends on a gear wall, or leave zero for a straight guide.
@export var jump_peak := Vector2.ZERO:
	set(value):
		jump_peak = value
		_rebuild_path()

var progress := 0.0

func _ready() -> void:
	_rebuild_path()
	visibility_changed.connect(_refresh)
	_refresh()

func _rebuild_path() -> void:
	_path.clear_points()
	if jump_peak.is_zero_approx():
		_path.add_point(Vector2.ZERO)
		_path.add_point(target)
	else:
		# Cubic handles for two parabolic segments with a horizontal tangent at the peak.
		var rise := jump_peak / 3.0
		var fall := (target - jump_peak) / 3.0
		_path.add_point(Vector2.ZERO, Vector2.ZERO, Vector2(rise.x, 2.0 * rise.y))
		_path.add_point(jump_peak, Vector2(-rise.x, 0), Vector2(fall.x, 0))
		if not fall.is_zero_approx():
			_path.add_point(target, Vector2(-fall.x, -2.0 * fall.y))
	queue_redraw()

func _refresh() -> void:
	progress = 0.0
	set_process(is_visible_in_tree() and not Engine.is_editor_hint())

func _process(delta: float) -> void:
	progress = fmod(progress + delta * 0.72, 1.0)
	queue_redraw()

func _draw() -> void:
	var length := _path.get_baked_length()
	var steps := maxi(2, roundi(length / 24.0))
	var point := Vector2.ZERO
	for i in steps - 1:
		var t := float(i) / steps
		point = _path.sample_baked(length * t)
		var pulse := maxf(0.0, 1.0 - absf(progress - t) * 5.0)
		var radius := 3.0 + 2.0 * t + 2.3 * pulse
		draw_circle(point, radius + 2.5, Color("#4b230b"), true, -1, true)
		draw_circle(point, radius, Color("#ffb834"), true, -1, true)
		draw_circle(point, radius - 1.5, Color("#fff3bc"), true, -1, true)
	var direction := (target - point).normalized()
	var tip := target + direction * (3.0 * sin(TAU * progress))
	var base := tip - direction * 21.0
	var side := direction.orthogonal() * 15.0
	var points := PackedVector2Array([base + side, tip, base - side])
	draw_polyline(points, Color("#421e09"), 18, true)
	draw_polyline(points, Color("#f5a62d"), 12, true)
	draw_polyline(points, Color("#fff6cf"), 7, true)
