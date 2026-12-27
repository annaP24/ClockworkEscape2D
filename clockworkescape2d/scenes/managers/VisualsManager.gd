extends Node


func on_mouse_entered(button : TextureButton):
	button.pivot_offset = button.size / 2
	button.scale = Vector2(1.03, 1.03)
	var label = button.get_child(0)
	label.add_theme_color_override("font_color", Color("#3a240c"))

func on_mouse_exited(button : TextureButton):
	button.scale = Vector2(1.0, 1.0)
	var label = button.get_child(0)
	label.add_theme_color_override("font_color", Color("#2b1a07"))


# Small brass rules flanking the menu headings, matching the level picker.
func draw_title_wings(canvas: CanvasItem, half_width: float, height: float) -> void:
	var brass := Color("#c28943")
	var gold := Color("#ffda8d")
	var shadow := Color("#241406")
	for direction in [-1, 1]:
		var origin := Vector2(640 + direction * half_width, height)
		for index in 3:
			var start := origin + Vector2(0, (index - 1) * 7)
			var end := start + Vector2(direction * (122 - index * 28), 0)
			canvas.draw_line(start + Vector2.DOWN * 2, end + Vector2.DOWN * 2, shadow, 2.0)
			canvas.draw_line(start, end, gold if index == 0 else brass, 2.0)
		var pin := origin - Vector2(direction * 13, 0)
		canvas.draw_circle(pin, 6, shadow, true, -1, true)
		canvas.draw_circle(pin, 4, brass, true, -1, true)
		canvas.draw_circle(pin - Vector2.ONE, 2, gold, true, -1, true)
