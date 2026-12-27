extends Node

const SFX_VOLUME = "sfx_volume"
const MUSIC_VOLUME = "music_volume"
const BRIGHTNESS = "brightness"
const RESOLUTION = "resolution"
const FULLSCREEN = "fullscreen"
# Menu IDs for window sizes are stable indexes into WINDOW_SIZES.
const FULLSCREEN_ID := 1000
const SETTINGS_PATH = "user://settings.cfg"
const LEGACY_PATH = "res://settings.cfg"

# The first three IDs match existing settings.cfg files. Smaller sizes retain
# the 1280 by 830 playfield ratio. Only sizes that fit the desktop are offered.
const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(1280, 830), Vector2i(1920, 1080), Vector2i(2560, 1440),
	Vector2i(640, 415), Vector2i(768, 498), Vector2i(896, 581),
	Vector2i(1024, 664), Vector2i(1152, 747), Vector2i(1408, 913),
	Vector2i(1536, 996), Vector2i(1664, 1079), Vector2i(1920, 1245),
	Vector2i(2048, 1328), Vector2i(2304, 1494), Vector2i(2560, 1660)
]
const BRIGHTNESS_SHADER := preload("res://shaders/brightness.gdshader")

var default_sfx_vol := 0.5
var default_music_vol := 0.5
var default_brightness := 1.0
var default_resolution := 0
var sfx_vol := default_sfx_vol
var music_vol := default_music_vol
var brightness := default_brightness
var resolution := default_resolution
var fullscreen := false
var is_muted := false
var _grade: CanvasLayer
var _material: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_grade = CanvasLayer.new()
	_grade.name = "Brightness"
	_grade.layer = 100
	add_child(_grade)
	var overlay := ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_material = ShaderMaterial.new()
	_material.shader = BRIGHTNESS_SHADER
	overlay.material = _material
	_grade.add_child(overlay)
	EventBus.settings_brightness_changed.connect(apply_brightness)
	load_all_settings()
	AudioManager.set_bus_volume("Music", music_vol)
	AudioManager.set_bus_volume("SFX", sfx_vol)
	apply_brightness(brightness)
	# The editor_hint display override keeps Play in a native window.
	# Only the saved preference controls the game window at runtime.
	apply_saved_display.call_deferred()


func apply_brightness(value: float) -> void:
	brightness = clampf(value, 0.50, 1.50)
	_material.set_shader_parameter("brightness", brightness)
	# Skip the whole screen copy at neutral brightness.
	_grade.visible = not is_equal_approx(brightness, 1.0)


func available_resolutions() -> Array[int]:
	var window := get_window()
	var desktop := DisplayServer.screen_get_usable_rect(window.current_screen)
	var frame := window.get_size_with_decorations() - window.size
	if window.mode != Window.MODE_WINDOWED or Engine.is_embedded_in_editor():
		frame = Vector2i(16, 40)
	var available := desktop.size - frame.max(Vector2i.ZERO)
	var ids: Array[int] = []
	for index in WINDOW_SIZES.size():
		var size := WINDOW_SIZES[index]
		if not desktop.has_area() or (size.x <= available.x and size.y <= available.y):
			ids.append(index)
	ids.sort_custom(func(a, b): return WINDOW_SIZES[a].y < WINDOW_SIZES[b].y)
	if ids.is_empty():
		ids.append(WINDOW_SIZES.find(Vector2i(640, 415)))
	return ids


func display_choice() -> int:
	return FULLSCREEN_ID if fullscreen else resolution


func apply_resolution(index: int) -> Error:
	# Save the two display fields together. Fullscreen keeps the last window size.
	var next_fullscreen := index == FULLSCREEN_ID
	if not next_fullscreen and not available_resolutions().has(index):
		return ERR_INVALID_PARAMETER
	var next_resolution := resolution if next_fullscreen else index
	var cf := _read_settings()
	cf.set_value("settings", RESOLUTION, next_resolution)
	cf.set_value("settings", FULLSCREEN, next_fullscreen)
	var err := cf.save(SETTINGS_PATH)
	if err != OK:
		return err
	resolution = next_resolution
	fullscreen = next_fullscreen
	apply_saved_display()
	return OK


func apply_saved_display() -> void:
	var window := get_window()
	if DisplayServer.get_name() == "headless" or window.is_embedded() or Engine.is_embedded_in_editor():
		return
	if fullscreen:
		if window.mode not in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
			window.mode = Window.MODE_FULLSCREEN
		return
	if window.mode != Window.MODE_WINDOWED:
		window.mode = Window.MODE_WINDOWED
		# Windows ignores size requests while leaving maximized or fullscreen mode.
		await get_tree().process_frame
		if fullscreen or window.mode != Window.MODE_WINDOWED:
			return
	var choices := available_resolutions()
	if not choices.has(resolution):
		resolution = choices.back()
	var target := WINDOW_SIZES[resolution]
	if window.size == target:
		return
	var desktop := DisplayServer.screen_get_usable_rect(window.current_screen)
	window.size = target
	var offset := window.position - window.get_position_with_decorations()
	window.position = desktop.position + (desktop.size - window.get_size_with_decorations()) / 2 + offset


func create_default_settings(cf: ConfigFile) -> void:
	cf.set_value("settings", SFX_VOLUME, default_sfx_vol)
	cf.set_value("settings", MUSIC_VOLUME, default_music_vol)
	cf.set_value("settings", BRIGHTNESS, default_brightness)
	cf.set_value("settings", RESOLUTION, default_resolution)
	cf.set_value("settings", FULLSCREEN, false)


func _read_settings() -> ConfigFile:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) != OK and cf.load(LEGACY_PATH) != OK:
		create_default_settings(cf)
	return cf


func load_all_settings() -> void:
	var cf := _read_settings()
	sfx_vol = clampf(cf.get_value("settings", SFX_VOLUME, default_sfx_vol), 0.0, 1.0)
	music_vol = clampf(cf.get_value("settings", MUSIC_VOLUME, default_music_vol), 0.0, 1.0)
	brightness = clampf(cf.get_value("settings", BRIGHTNESS, default_brightness), 0.50, 1.50)
	var saved_mode = cf.get_value("settings", FULLSCREEN, false)
	fullscreen = saved_mode is bool and saved_mode
	resolution = int(cf.get_value("settings", RESOLUTION, default_resolution))
	if resolution < 0 or resolution >= WINDOW_SIZES.size():
		resolution = default_resolution


func save_settings() -> Error:
	var cf := _read_settings()
	cf.set_value("settings", SFX_VOLUME, sfx_vol)
	cf.set_value("settings", MUSIC_VOLUME, music_vol)
	cf.set_value("settings", BRIGHTNESS, brightness)
	cf.set_value("settings", RESOLUTION, resolution)
	cf.set_value("settings", FULLSCREEN, fullscreen)
	return cf.save(SETTINGS_PATH)


func toggle_mute() -> bool:
	is_muted = not is_muted
	return is_muted
