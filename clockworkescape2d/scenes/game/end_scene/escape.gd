extends Control
## The two shutters part over the running clock, revealing the city outside.
signal chosen(main_menu: bool)

const DAWN := preload("res://scenes/game/end_scene/assets/dawn.png")
const PLAYER := preload("res://scenes/character_custom_data_layer/assets/dark/gear_luminous_warm_brass.png")
const GOLD := preload("res://scenes/character_custom_data_layer/golden_gear.tres")
const TYPE := preload("res://scenes/game/assets/Bangers-Regular.ttf")
const BUTTON := preload("res://scenes/ui/standard_button/standard_button.tscn")
const PLATE := preload("res://scenes/game/assets/menu_plate_warm_brass.png")
const LIT_PLATE := preload("res://scenes/game/assets/menu_plate_lit_warm_brass.png")
const GEAR := preload("res://scenes/collectables/assets/collectable_new_warm_brass.png")
const SKULL := preload("res://scenes/game/statistics/assets/skull_warm_brass.png")
const WATCH := preload("res://scenes/game/statistics/assets/watch_warm_brass.png")
const BRASS := Color("#ba783a")
const CREAM := Color("#ffe4a3")
const FLOOR_Y := 472.0
const RADIUS := 40.0
var aperture := 0.0
var lettering := 0.0
var seconds := 0.0
var perfect := false
var stats: Array[String] = []
var hero := Sprite2D.new()


func show_results(total: int) -> bool:
	size = Vector2(1280, 830)
	perfect = total == GameSaveManager.TOTAL_COLLECTABLES
	stats = ["%d / %d" % [total, GameSaveManager.TOTAL_COLLECTABLES],
		str(GameSaveManager.max_deaths_for_slot),
		GameSaveManager.format_play_time(GameSaveManager.get_total_play_time())]
	hero.texture = PLAYER
	if perfect:
		hero.material = GOLD
	hero.position = Vector2(-RADIUS, FLOOR_Y - RADIUS)
	hero.scale = Vector2.ONE * (RADIUS * 2.0 / PLAYER.get_width())
	add_child(hero)
	var reveal := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_property(self, "aperture", 640.0, 1.2)
	reveal.tween_property(hero, "position:x", 640.0, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reveal.tween_property(self, "lettering", 1.0, 0.48)
	await reveal.finished
	GameSaveManager.update_mouse_visibility()
	var explore := _button("Continue exploring", 305, false)
	var menu := _button("Main menu", 655, true)
	explore.focus_neighbor_right = menu.get_path()
	menu.focus_neighbor_left = explore.get_path()
	explore.grab_focus()
	var to_menu: bool = await chosen
	return to_menu


func _button(text: String, x: float, main_menu: bool) -> StandardButton:
	var button := BUTTON.instantiate() as StandardButton
	button.brass_plate = true
	button.texture_normal = PLATE
	button.texture_pressed = LIT_PLATE
	button.texture_hover = LIT_PLATE
	button.texture_focused = LIT_PLATE
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.position = Vector2(x, 727)
	button.size = Vector2(320, 68)
	button.focus_mode = Control.FOCUS_ALL
	var label: Label = button.get_node("Label")
	label.text = text
	label.add_theme_font_size_override("font_size", 32)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.pressed.connect(func(): chosen.emit(main_menu))
	add_child(button)
	return button


func _process(delta: float) -> void:
	seconds += delta
	hero.rotation = (hero.position.x - 640.0) / RADIUS
	queue_redraw()


func _draw() -> void:
	if aperture <= 0.0:
		return
	var edge := 640.0 - aperture
	var sky := Rect2(edge, 0, aperture * 2.0, FLOOR_Y)
	var source := Rect2(edge / 1280.0 * DAWN.get_width(), 0, aperture / 640.0 * DAWN.get_width(), DAWN.get_height())
	draw_texture_rect_region(DAWN, sky, source)
	draw_rect(Rect2(edge, FLOOR_Y, aperture * 2.0, 830 - FLOOR_Y), Color("#22130d"))
	for dy in [0, 5, 14]:
		draw_line(Vector2(edge, FLOOR_Y + dy), Vector2(1280 - edge, FLOOR_Y + dy), CREAM if dy == 0 else BRASS, 3.0)
	if aperture < 640.0:
		for x in [edge, 1280.0 - edge]:
			draw_line(Vector2(x, 0), Vector2(x, 830), Color("#341a10"), 16)
			draw_line(Vector2(x, 0), Vector2(x, 830), BRASS, 7)
			draw_line(Vector2(x, 0), Vector2(x, 830), CREAM, 2)
		return

	# A small flock crosses above the river. Its silhouette stays clear of the text.
	for i in 6:
		var x := fmod(seconds * 49.0 + i * 36.0 + 140.0, 1550.0) - 140.0
		var point := Vector2(x, 192.0 + 28 * sin(i * 1.34) + 32 * sin(x * 0.008))
		var wing := sin(seconds * 5.2 + i * 0.77) * 4.0
		draw_polyline(PackedVector2Array([point + Vector2(-8, wing), point + Vector2(-3, -1), point + Vector2(0, 1), point + Vector2(4, -2), point + Vector2(8, wing)]), Color("#572a1cce"), 1.8, true)
	draw_set_transform(Vector2(hero.position.x, FLOOR_Y), 0.0, Vector2(1.0, 0.08))
	draw_circle(Vector2.ZERO, 39, Color("#411c09bc"))
	draw_set_transform(Vector2.ZERO)
	if lettering <= 0.0:
		return
	var title := "Master of Clockwork" if perfect else "You escaped!"
	var subtitle := "Golden Gear unlocked" if perfect else "The clock is ticking again"
	var light := Color(CREAM, lettering)
	var brass := Color(BRASS, lettering)
	draw_string(TYPE, Vector2(0, 568), title, HORIZONTAL_ALIGNMENT_CENTER, 1280, 74, light)
	draw_string(TYPE, Vector2(0, 611), subtitle, HORIZONTAL_ALIGNMENT_CENTER, 1280, 34, Color("#efb66f", lettering))
	var half := TYPE.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, 74).x * 0.5
	if lettering > 0.9:
		VisualsManager.draw_title_wings(self, half + 32, 542)
	for i in 3:
		var center := 640.0 + 225.0 * (i - 1)
		var width := TYPE.get_string_size(stats[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 35).x
		var x := roundf(center - (54.0 + width) * 0.5)
		var icon: Texture2D = [GEAR, SKULL, WATCH][i]
		draw_texture_rect(icon, Rect2(x, 647, 42, 42), false, Color(Color.WHITE, lettering))
		draw_string(TYPE, Vector2(x + 54, 680), stats[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 35, light)
		if i < 2:
			draw_line(Vector2(center + 112, 652), Vector2(center + 112, 684), brass, 2)
