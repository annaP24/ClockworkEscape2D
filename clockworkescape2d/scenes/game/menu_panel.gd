extends Control
## Shared matte panel for the Settings pages and the selected slot's story.
const TYPE := preload("res://scenes/game/assets/Bangers-Regular.ttf")
const BUTTON := preload("res://scenes/ui/standard_button/enamel_button.tscn")
const CREAM := Color("#ffe4ac")
const BRASS := Color("#e8a84f")
const MOVIES := ["Time stands still", "Halfway there", "Clock repaired", "Wind the clock", "Master of Clockwork"]
const CONTROLS := [
	["Move", "A / D  or  Left / Right", "Stick or D-pad"],
	["Jump", "Space", "A"],
	["Wall jump", "Space at the wall", "A at the wall"],
	["Climb", "W / S  or  Up / Down", "Stick or D-pad"],
	["Double jump", "Space in midair", "A in midair"],
	["Dash", "Shift", "X"],
	["Pause", "Esc", "Start"],
]
const CREDITS := [
	["Engine", "Godot Engine"],
	["Lettering", "Bangers  •  Google Fonts"],
	["Music", "Quiet Hours"],
	["Sound effects", "mediasaur  •  1love"],
	["Original audio", "OpenAI Sound"]
]

var page: String
var previous: Control
var mode: ProcessMode
var actions: Array[Control] = []
var slot_data: Dictionary
var credits: Array = []
var playback: Control
var replay_index := -1

func open(host: Control, heading: String, origin: Control, data: Dictionary = {}) -> void:
	name = "MenuPanel"
	page = heading
	slot_data = data
	previous = origin
	mode = host.process_mode
	host.process_mode = Node.PROCESS_MODE_DISABLED
	process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if page == "Credits":
		if not data.get("creator", "").is_empty():
			credits.append(["Creator", data.creator])
		if not data.get("studio", "").is_empty():
			credits.append(["Studio", data.studio])
		credits.append_array(CREDITS)
	elif page == "Story":
		for i in MOVIES.size():
			var unlocked: bool = slot_data.story[i]
			var title: String = MOVIES[i] if unlocked else "Locked"
			var row := _button(title, Rect2(376, 212 + 76 * i, 528, 62))
			row.name = "Chapter%d" % i
			row.disabled = not unlocked
			if unlocked:
				row.pressed.connect(_watch.bind(i))
			else:
				row.modulate = Color(0.65, 0.62, 0.58, 0.69)
				row.focus_mode = Control.FOCUS_NONE
				row.mouse_filter = Control.MOUSE_FILTER_IGNORE
				actions.pop_back()
	var back := _button("Back", Rect2(517, 641, 246, 60))
	back.name = "Close"
	back.pressed.connect(_close)
	for i in actions.size():
		var item := actions[i]
		item.focus_neighbor_top = item.get_path_to(actions[i-1])
		item.focus_neighbor_bottom = item.get_path_to(actions[(i+1) % actions.size()])
	actions[0].grab_focus()

func _button(title: String, area: Rect2) -> StandardButton:
	var button := BUTTON.instantiate() as StandardButton
	button.position = area.position
	button.size = area.size
	var label := button.get_node("Label") as Label
	label.text = title
	add_child(button)
	actions.append(button)
	return button

func _input(event: InputEvent) -> void:
	var cancel: bool = event.is_action_pressed("return") or event.is_action_pressed("ui_cancel") or (
		event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B)
	if cancel:
		get_viewport().set_input_as_handled()
		if playback:
			_finish_replay()
		else:
			_close()

func _close() -> void:
	if playback or is_queued_for_deletion():
		return
	get_parent().process_mode = mode
	previous.grab_focus()
	queue_free()

func _watch(index: int) -> void:
	if playback or not slot_data.story[index]:
		return
	replay_index = index
	for action in actions:
		action.focus_mode = Control.FOCUS_NONE
		action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	playback = preload("res://scenes/game/story_view.gd").new()
	add_child(playback)
	playback.finished.connect(_finish_replay, CONNECT_ONE_SHOT)
	playback.begin(index)

func _finish_replay() -> void:
	if not playback:
		return
	playback.queue_free()
	playback = null
	for action in actions:
		action.focus_mode = Control.FOCUS_ALL
		action.mouse_filter = Control.MOUSE_FILTER_STOP
	get_node("Chapter%d" % replay_index).grab_focus()

func _line(words: String, x: int, y: int, px: int, color: Color = CREAM) -> void:
	draw_string(TYPE, Vector2(x, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#120902e8"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#24150e")
	panel.border_color = Color("#995d2c")
	panel.set_border_width_all(3)
	panel.set_corner_radius_all(20)
	draw_style_box(panel, Rect2(188, 80, 904, 663))
	panel.bg_color = Color.TRANSPARENT
	panel.border_color = Color("#5d381d")
	panel.set_border_width_all(1)
	draw_style_box(panel, Rect2(198, 90, 884, 643))
	draw_string(TYPE, Vector2(0, 164), page, HORIZONTAL_ALIGNMENT_CENTER, 1280, 58, CREAM)
	VisualsManager.draw_title_wings(self, 148, 143)
	if page == "Controls":
		_line("Action", 277, 222, 24, BRASS)
		_line("Keyboard", 517, 222, 24, BRASS)
		_line("Controller", 813, 222, 24, BRASS)
		for i in CONTROLS.size():
			var y := 263 + 46 * i
			draw_line(Vector2(265, y - 28), Vector2(1015, y - 28), Color("#664123"))
			for col in 3:
				_line(CONTROLS[i][col], [277,517,813][col], y, 26)
		draw_string(TYPE, Vector2(0, 594), "Double jump and dash unlock as you explore.", HORIZONTAL_ALIGNMENT_CENTER, 1280, 24, BRASS)
	elif page == "Credits":
		var spacing := 50 if credits.size() > 6 else 55
		var first_y := 375 - roundi(0.5 * (credits.size() - 1) * spacing)
		for i in credits.size():
			var y := first_y + spacing * i
			_line(credits[i][0], 300, y, 27, BRASS)
			var value: String = credits[i][1]
			var px := 30
			while px > 16 and TYPE.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 430:
				px -= 1
			_line(value, 595, y, px)
		draw_string(TYPE, Vector2(0, 597), "Thank you for playing Clockwork Escape", HORIZONTAL_ALIGNMENT_CENTER, 1280, 28, BRASS)
