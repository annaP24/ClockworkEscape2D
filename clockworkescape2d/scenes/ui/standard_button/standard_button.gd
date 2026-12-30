extends TextureButton
class_name StandardButton

const EnamelPlate := preload("res://scenes/ui/standard_button/enamel_plate.gd")

# Only rectangular actions have this child. Level Select uses its own arrow textures.
@onready var enamel := get_node_or_null("Enamel") as EnamelPlate
@onready var label: Label = $Label

var is_toggled := false
var normal_scale := Vector2.ONE


func _ready() -> void:
	normal_scale = scale
	if enamel:
		_set_enamel_focus(has_focus())
		button_down.connect(_set_pressed_offset.bind(2.0))
		button_up.connect(_set_pressed_offset.bind(0.0))


func _set_enamel_focus(active: bool) -> void:
	enamel.lit = active and not disabled
	label.add_theme_color_override("font_color", EnamelPlate.GOLD if enamel.lit else EnamelPlate.CREAM)


func _set_pressed_offset(amount: float) -> void:
	# Leave the input rectangle and focus neighbors in place.
	enamel.position.y = amount
	label.position.y = amount - 2.0


func _on_pressed() -> void:
	AudioManager.play_sfx("click")
	EventBus.button_pressed.emit(self)


func _on_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("click")
	EventBus.button_toggled.emit(self, toggled_on)
	is_toggled = toggled_on


func _on_focus_entered() -> void:
	if enamel:
		_set_enamel_focus(true)
		return
	pivot_offset = size / 2
	scale = normal_scale + Vector2(0.03, 0.03)
	label.add_theme_color_override("font_color", Color("#3a240c"))


func _on_focus_exited() -> void:
	if enamel:
		_set_pressed_offset(0.0)
		_set_enamel_focus(false)
		return
	scale = normal_scale
	label.add_theme_color_override("font_color", Color("#2b1a07"))


func set_highlighted(active: bool) -> void:
	if active:
		_on_focus_entered()
	else:
		_on_focus_exited()


func _on_mouse_entered() -> void:
	if disabled:
		return
	if enamel:
		grab_focus()
	else:
		_on_focus_entered()


func _on_mouse_exited() -> void:
	if not enamel:
		_on_focus_exited()
