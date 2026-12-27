extends TextureButton
class_name StandardButton

## Matte brass plates use dark lettering on focus and cream lettering at rest.
@export var brass_plate := false

var is_toggled : bool = false
var normal_scale : Vector2 = Vector2(1.0, 1.0)

func _ready() -> void:
	normal_scale = scale
	if brass_plate:
		_set_plate_label(has_focus())


func _set_plate_label(active: bool) -> void:
	var label: Label = $Label
	label.add_theme_color_override("font_color", Color("#211305") if active else Color("#ffe6b3"))
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT if active else Color(0.06, 0.03, 0.01, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)


func _on_pressed() -> void:
	AudioManager.play_sfx("click")
	EventBus.button_pressed.emit(self)

func _on_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("click")
	EventBus.button_toggled.emit(self, toggled_on)
	is_toggled = toggled_on

func _on_focus_entered() -> void:
	pivot_offset = size / 2
	if brass_plate:
		_set_plate_label(true)
		return
	scale = normal_scale + Vector2(0.03, 0.03)
	var label = get_child(0)
	label.add_theme_color_override("font_color", Color("#3a240c"))


func _on_focus_exited() -> void:
	if brass_plate:
		scale = normal_scale
		_set_plate_label(false)
		return
	scale = normal_scale
	var label = get_child(0)
	label.add_theme_color_override("font_color", Color("#2b1a07"))

func set_highlighted(active: bool) -> void:
	if active:
		_on_focus_entered()
	else:
		_on_focus_exited()


func _on_mouse_entered() -> void:
	if brass_plate:
		grab_focus()
		return
	_on_focus_entered()


func _on_mouse_exited() -> void:
	if brass_plate:
		return
	# if not is_toggled:
	_on_focus_exited()
