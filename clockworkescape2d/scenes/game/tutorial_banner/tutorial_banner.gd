extends CanvasLayer
class_name TutorialBanner
## Keycaps follow the active controller, even while a lesson is visible.

const PLAYER := preload("res://scenes/character_custom_data_layer/assets/dark/gear_luminous_warm_brass.png")
const PAD_LABELS := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_DPAD_UP: "Up", JOY_BUTTON_DPAD_LEFT: "Left", JOY_BUTTON_DPAD_RIGHT: "Right",
}

@export var modal := false
@onready var anchor: CenterContainer = $Anchor
@onready var key: Label = %Key
var action: StringName
var using_pad := false
var transition: Tween
var reading_time: SceneTreeTimer

func _ready() -> void:
	hide()
	if modal:
		anchor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		%Icon.custom_minimum_size = Vector2(76, 76)
		%TitleLabel.add_theme_font_size_override("font_size", 36)
		%Continue.show()
		$Shade.show()
	using_pad = GameSession.is_joypad_connected
	Input.joy_connection_changed.connect(_on_joy_connection_changed)

func show_hint(title: String, verb: String, binding: StringName, detail: String, icon: Texture2D) -> void:
	%TitleLabel.text = title
	%Verb.text = verb
	%Verb.visible = not verb.is_empty()
	%TextLabel.text = detail
	%Icon.texture = icon
	action = binding
	_refresh_key()
	if transition:
		transition.kill()
	if not visible:
		anchor.modulate.a = 0.0
		$Shade.modulate.a = 0.0
		show()
	transition = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	transition.tween_property(anchor, "modulate:a", 1.0, 0.15)
	if modal:
		transition.tween_property($Shade, "modulate:a", 1.0, 0.32).set_delay(0.08)
	elif action != &"walk":
		# A quick wall jump can clear the entire trigger in under a second.
		reading_time = get_tree().create_timer(1.8, false)

func hide_hint() -> Tween:
	if transition:
		transition.kill()
	transition = create_tween()
	if reading_time and reading_time.time_left > 0.0:
		transition.tween_interval(reading_time.time_left)
	transition.tween_property(anchor, "modulate:a", 0.0, 0.12)
	if modal:
		transition.parallel().tween_property($Shade, "modulate:a", 0.0, 0.12)
	transition.tween_callback(hide)
	return transition

func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	_set_pad(connected or not Input.get_connected_joypads().is_empty())

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		_set_pad(false)
	elif (event is InputEventJoypadButton and event.pressed) or \
			(event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		_set_pad(true)

func _set_pad(pad: bool) -> void:
	if using_pad != pad:
		using_pad = pad
		_refresh_key()

func _refresh_key() -> void:
	%Keycap.visible = not action.is_empty()
	if action == &"walk":
		%Verb.text = "Use the" if using_pad else "Use"
		key.text = "D-pad" if using_pad else _button(&"left") + " / " + _button(&"right")
		%TextLabel.text = "or the left stick." if using_pad else "or the arrow keys."
	elif action == &"move":
		key.text = _button(&"left") + " / " + _button(&"right")
	elif action == &"jump_left":
		key.text = _button(&"left") + " + " + _button(&"jump")
	elif not action.is_empty():
		key.text = _button(action)

func _button(binding: StringName) -> String:
	var label := ""
	for event in InputMap.action_get_events(binding):
		if using_pad and event is InputEventJoypadButton:
			return PAD_LABELS.get(event.button_index, event.as_text())
		if event is InputEventKey:
			var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
			# Prefer the letter over the arrow when both are mapped.
			if label.is_empty() or (code >= KEY_A and code <= KEY_Z):
				label = OS.get_keycode_string(code)
	return label
