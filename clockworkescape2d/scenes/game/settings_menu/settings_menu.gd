extends Control
class_name SettingsMenu

@export_group("Credits")
@export var creator_name := "Ana Pavlovic"
## Leave blank to omit the studio line in the credits.
@export var studio_name := ""

@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var brightness_slider: HSlider = %BrightnessSlider
@onready var music_mute_button: Button = %MusicMuteButton
@onready var sfx_mute_button: Button = %SfxMuteButton
@onready var resolution_list: OptionButton = %MenuButton
@onready var default_button: TextureButton = %DefaultButton
@onready var back_button: TextureButton = %BackButton
@onready var display_note: Label = %DisplayNote

var last_music := 0.5
var last_sfx := 0.5


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN if GameSaveManager.is_joypad_connected else Input.MOUSE_MODE_VISIBLE)
	_fill_sizes()
	_show_values(SettingManager.music_vol, SettingManager.sfx_vol, SettingManager.brightness)
	get_window().size_changed.connect(_update_display_note)
	%Controls.pressed.connect(_show_page.bind("Controls", %Controls))
	%Credits.pressed.connect(_show_page.bind("Credits", %Credits))
	music_slider.grab_focus()


func _show_page(title: String, button: Control) -> void:
	var panel := preload("res://scenes/game/menu_panel.gd").new()
	panel.open(self, title, button, {
		"creator": creator_name.strip_edges(),
		"studio": studio_name.strip_edges(),
	})


func _draw() -> void:
	VisualsManager.draw_title_wings(self, 160, 112)


func _fill_sizes() -> void:
	resolution_list.clear()
	resolution_list.allow_reselect = true
	for id in SettingManager.available_resolutions():
		var size: Vector2i = SettingManager.WINDOW_SIZES[id]
		resolution_list.add_item("%d x %d" % [size.x, size.y], id)
	resolution_list.add_item("Fullscreen", SettingManager.FULLSCREEN_ID)
	resolution_list.select(resolution_list.get_item_index(SettingManager.display_choice()))
	_update_display_note()


func _update_display_note() -> void:
	var window := get_window()
	if Engine.is_embedded_in_editor() or window.is_embedded():
		display_note.text = "Saved for standalone play. Turn off Embed Game to resize."
	elif SettingManager.fullscreen:
		display_note.text = "Select a size to return to windowed mode."
	else:
		var size := window.size
		display_note.text = "" if size == SettingManager.WINDOW_SIZES[SettingManager.resolution] else "Current window   %d x %d" % [size.x, size.y]


func _show_values(music: float, sfx: float, brightness: float) -> void:
	music_slider.set_value_no_signal(music)
	sfx_slider.set_value_no_signal(sfx)
	brightness_slider.set_value_no_signal(brightness)
	_on_music_slider_value_changed(music_slider.value)
	_on_sfx_slider_value_changed(sfx_slider.value)
	_on_brightness_slider_value_changed(brightness_slider.value)


func _on_music_slider_value_changed(value: float) -> void:
	if value > 0.0:
		last_music = value
	music_mute_button.set_pressed_no_signal(value == 0.0)
	music_mute_button.text = "OFF" if value == 0.0 else "ON"
	%MusicValue.text = "%d%%" % roundi(value * 100)
	AudioManager.set_bus_volume("Music", value)


func _on_sfx_slider_value_changed(value: float) -> void:
	if value > 0.0:
		last_sfx = value
	sfx_mute_button.set_pressed_no_signal(value == 0.0)
	sfx_mute_button.text = "OFF" if value == 0.0 else "ON"
	%SfxValue.text = "%d%%" % roundi(value * 100)
	AudioManager.set_bus_volume("SFX", value)


func _on_music_mute_button_toggled(muted: bool) -> void:
	music_slider.value = 0.0 if muted else last_music


func _on_sfx_mute_button_toggled(muted: bool) -> void:
	sfx_slider.value = 0.0 if muted else last_sfx


func _on_brightness_slider_value_changed(value: float) -> void:
	%BrightnessValue.text = "%d%%" % roundi(value * 100)
	EventBus.settings_brightness_changed.emit(value)


func _on_menu_button_item_selected(index: int) -> void:
	_change_display(resolution_list.get_item_id(index))


func _change_display(id: int) -> void:
	var result: Error = SettingManager.apply_resolution(id)
	if result != OK:
		_fill_sizes()
		display_note.text = "That size no longer fits this screen." if result == ERR_INVALID_PARAMETER else "Could not save the display settings."
		return
	await get_tree().process_frame
	_fill_sizes()


func _on_neutral_pressed() -> void:
	brightness_slider.value = SettingManager.default_brightness


func set_defaults() -> void:
	_show_values(SettingManager.default_music_vol, SettingManager.default_sfx_vol, SettingManager.default_brightness)
	var choices: Array[int] = SettingManager.available_resolutions()
	var preferred: int = SettingManager.default_resolution
	_change_display(preferred if choices.has(preferred) else choices.back())


func update_settings() -> bool:
	SettingManager.music_vol = music_slider.value
	SettingManager.sfx_vol = sfx_slider.value
	if SettingManager.save_settings() != OK:
		display_note.text = "Could not save settings. Check the user data folder."
		return false
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("return") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_button.pressed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		update_settings()
