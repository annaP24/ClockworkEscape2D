extends Control
class_name StartMenu
@onready var start_button: TextureButton = %StartButton
@onready var settings_button: TextureButton = %SettingsButton
@onready var quit_button: TextureButton = %QuitButton

func _ready() -> void:
	AudioManager.set_clock_restored(false)
	if GameSaveManager.is_joypad_connected:
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	start_button.grab_focus()


func _draw() -> void:
	VisualsManager.draw_title_wings(self, 427, 174)


func _process(delta: float) -> void:
	$Crown/Player.rotate(0.22 * delta)
	$Crown/LeftGear.rotate(-0.43 * delta)
	$Crown/RightGear.rotate(-0.43 * delta)
