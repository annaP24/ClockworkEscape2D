extends Area2D

signal climbed
const KEY_ICON := preload("res://scenes/game/end_scene/assets/key.png")
var unlocked := false
var finished := false
var travel := 0.0


func _ready() -> void:
	EventBus.key_collected.connect(_open)
	monitoring = false


func _open() -> void:
	if unlocked:
		return
	unlocked = true
	$Gate/CollisionShape2D.set_deferred("disabled", true)
	set_deferred("monitoring", true)
	queue_redraw()


func _process(delta: float) -> void:
	if unlocked:
		travel = fmod(travel + delta * 1.2, 1.0)
		queue_redraw()


func _draw() -> void:
	if not unlocked:
		draw_rect(Rect2(-64, -32, 128, 64), Color("#452914"))
		for y in [-28, 27]:
			draw_line(Vector2(-64, y), Vector2(64, y), Color("#bf8547"), 4)
		draw_texture_rect(KEY_ICON, Rect2(-38, -20, 76, 40), false)
		return
	for i in 3:
		var p := Vector2(29, 65 + i * 58 - travel * 58)
		var ink := Color("#ffd086", sin(PI * (i + 1 - travel) / 4.0))
		draw_polyline(PackedVector2Array([p + Vector2(-18, 12), p, p + Vector2(18, 12)]), ink, 7, true)


func _on_body_entered(body: Node2D) -> void:
	if unlocked and not finished and body.is_in_group("player"):
		finished = true
		climbed.emit()
