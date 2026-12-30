extends Node2D
class_name LevelPick

signal load_level(path_to_level: String, level_id: int)
const LEVELS_PER_PAGE := 4
const PAGE_WIDTH := 1280.0
const TOTAL_LEVELS := GameSaveManager.MAX_NUM_OF_LEVELS
const TOTAL_PAGES := ceili(float(TOTAL_LEVELS) / LEVELS_PER_PAGE)
const PAGE_STEP := 32.0
const STICK_PRESS := 0.55
const STICK_RELEASE := 0.30
const REPEAT_DELAY := 0.42
const REPEAT_INTERVAL := 0.16
const PAGE_ROW := Vector2(640, 665)

@onready var levels_root: Node2D = %Levels
@onready var left_button: TextureButton = %ButtonLeft
@onready var right_button: TextureButton = %ButtonRight
@onready var control_button_left: Control = %ControlButtonLeft
@onready var control_button_right: Control = %ControlButtonRight
@onready var navigation_layer: CanvasLayer = $NavigationLayer

var current_focused_level: Node = null
var is_joypad_connected : bool= false
var current_page := 0
var all_levels: Array = []
var is_transitioning := false
var initial_levels_position := Vector2.ZERO
var gears_to_unlock := 0
var requirement_tween: Tween
var stick_direction := 0
var repeat_left := 0.0

func _ready() -> void:
	_collect_levels()
	initial_levels_position = levels_root.position
	if GameSaveManager.all_level_paths.is_empty():
		GameSaveManager.set_level_paths()
	_connect_nav_buttons()
	var unlocked := clampi(GameSaveManager.load_progress() + 1, 1, TOTAL_LEVELS)
	AudioManager.set_clock_restored(GameSaveManager.is_scene_seen(GameSaveManager.CLOCK_WOUND_TAG))
	gears_to_unlock = GameSaveManager.gears_needed_to_enter_final()
	var next_level_id := unlocked
	if GameSession.current_level_id > 0:
		next_level_id = mini(GameSession.current_level_id + int(GameSession.level_completed), unlocked)
	current_page = (next_level_id - 1) / LEVELS_PER_PAGE
	unlock_levels()
	_focus_edge_level(1)
	for level in _get_visible_levels():
		if level.level_id == next_level_id:
			_focus_level(level)
			break
	_update_page_buttons()
	if GameSaveManager.is_joypad_connected:
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func show_navigation() -> void:
	visible = true
	levels_root.visible = true
	navigation_layer.visible = true
	set_process_input(true)
	set_process_unhandled_input(true)
	_update_page_buttons()

func _collect_levels() -> void:
	all_levels.clear()
	for child in levels_root.get_children():
		if child.has_method("trigger_button") and child.get("level_id") != null:
			all_levels.append(child)

func _connect_nav_buttons() -> void:
	if is_instance_valid(left_button):
		left_button.pressed.connect(_on_previous_page_pressed)
	if is_instance_valid(right_button):
		right_button.pressed.connect(_on_next_page_pressed)

func _on_previous_page_pressed() -> void:
	if !visible:
		return
	_change_page(-1)

func _on_next_page_pressed() -> void:
	if !visible:
		return
	_change_page(1)

func _change_page(offset: int) -> void:
	if !visible:
		return
	if is_transitioning:
		return
	var previous_page = current_page
	var direction = 1 if offset > 0 else -1
	current_page = clamp(current_page + offset, 0, TOTAL_PAGES - 1)
	if current_page == previous_page:
		return
	_apply_page()
	_focus_edge_level(direction)
	_animate_page_transition(direction)
	_update_page_buttons()

func _animate_page_transition(direction: int) -> void:
	is_transitioning = true
	_update_page_buttons()
	var slide_distance = 105.0 * direction
	var visible_levels: Array = []
	for level in all_levels:
		if is_instance_valid(level) and level.visible:
			visible_levels.append(level)

	for index in range(visible_levels.size()):
		var level = visible_levels[index]
		if !is_instance_valid(level):
			continue
		var start_x = level.position.x + slide_distance
		var start_rotation = -10.0 if index % 2 == 0 else 10.0
		level.position.x = start_x
		level.rotation_degrees = start_rotation
		level.modulate.a = 0.25
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(level, "position:x", level.position.x - slide_distance, 0.34)
		tween.parallel().tween_property(level, "rotation_degrees", 0.0, 0.34)
		tween.parallel().tween_property(level, "modulate:a", 1.0, 0.34)
		tween.finished.connect(func():
			if is_transitioning:
				is_transitioning = false
				_update_page_buttons()
		)

func _apply_page() -> void:
	%GearRequirement.hide()
	queue_redraw()
	var max_level_unlocked: int = min(
		GameSaveManager.max_level_reached + 1,
		min(GameSaveManager.MAX_NUM_OF_LEVELS, GameSaveManager.all_level_paths.size())
	)
	var page_start_index := current_page * LEVELS_PER_PAGE + 1
	var page_end_index : int= min(page_start_index + LEVELS_PER_PAGE - 1, TOTAL_LEVELS)
	levels_root.position = initial_levels_position - Vector2(PAGE_WIDTH * current_page, 0)

	for level in all_levels:
		var actual_level_id: int = level.level_id
		var is_valid_level := actual_level_id >= 1 and actual_level_id <= TOTAL_LEVELS
		var is_in_page: bool = (
			is_valid_level
			and actual_level_id >= page_start_index
			and actual_level_id <= page_end_index
		)
		level.visible = is_in_page
		if !is_in_page:
			if level.is_selected:
				level.set_highlight(false)
			if current_focused_level == level:
				current_focused_level = null
			level.is_unlocked = false
			continue
		level.parent = self
		level.is_unlocked = actual_level_id <= max_level_unlocked and ResourceLoader.exists(GameSaveManager.all_level_paths[actual_level_id - 1])
		level.gear_locked = actual_level_id == TOTAL_LEVELS and level.is_unlocked and gears_to_unlock > 0
		if level.gear_locked:
			level.is_unlocked = false
		level.update_id(actual_level_id)
		level.set_highlight(level == current_focused_level)
		if !level.level_selected.is_connected(_on_level_selected):
			level.level_selected.connect(_on_level_selected)
			level.locked_pressed.connect(_show_requirement)

func _show_requirement(level_id: int) -> void:
	if level_id != TOTAL_LEVELS or gears_to_unlock == 0:
		return
	var hint: Label = %GearRequirement
	var count := "1 more gear" if gears_to_unlock == 1 else "%d more gears" % gears_to_unlock
	var inside := GameSaveManager.GEARS_PER_LEVEL - GameSaveManager.get_collected_count_for_level(TOTAL_LEVELS)
	hint.text = "%d gears needed to wind the clock    •    Find %s to enter" % [GameSaveManager.GEARS_TO_WIND, count]
	if inside > 0:
		hint.text += "    •    %d inside" % inside
	if requirement_tween:
		requirement_tween.kill()
	hint.show()
	hint.modulate.a = 1.0
	requirement_tween = create_tween()
	requirement_tween.tween_interval(4.0)
	requirement_tween.tween_property(hint, "modulate:a", 0.0, 0.25)
	requirement_tween.tween_callback(hint.hide)

func _update_page_buttons() -> void:
	var can_go_left = current_page > 0 and !is_transitioning
	var can_go_right = current_page < TOTAL_PAGES - 1 and !is_transitioning

	if is_instance_valid(left_button):
		left_button.visible = current_page > 0
		control_button_left.visible = current_page == 0
		left_button.disabled = !can_go_left
		left_button.set_process_input(can_go_left)
		left_button.set_process_unhandled_input(can_go_left)
	if is_instance_valid(right_button):
		right_button.visible = current_page < TOTAL_PAGES - 1
		control_button_right.visible = current_page == TOTAL_PAGES - 1
		right_button.disabled = !can_go_right
		right_button.set_process_input(can_go_right)
		right_button.set_process_unhandled_input(can_go_right)

func unlock_levels() -> void:
	_apply_page()

func focus_first_level() -> void:
	if current_page != 0:
		current_page = 0
		_apply_page()
		_update_page_buttons()
	_focus_edge_level(1)

func set_joypad_connected(connected: bool) -> void:
	is_joypad_connected = connected

# A single tilt sends many motion events. Step once, then repeat only on
# a deliberate hold. Accept neutral events even while a page is sliding.
func _move_stick(value: float) -> void:
	if absf(value) <= STICK_RELEASE or value * stick_direction < 0.0:
		stick_direction = 0
	if stick_direction != 0 or absf(value) < STICK_PRESS:
		return
	stick_direction = 1 if value > 0.0 else -1
	repeat_left = REPEAT_DELAY
	_navigate_horizontal(stick_direction)


func _process(delta: float) -> void:
	if stick_direction == 0:
		return
	var action := &"ui_left" if stick_direction < 0 else &"ui_right"
	if not is_visible_in_tree() or Input.get_action_raw_strength(action) <= STICK_RELEASE:
		stick_direction = 0
		return
	if is_transitioning:
		return
	repeat_left -= delta
	if repeat_left <= 0.0 and Input.is_action_pressed(action):
		_navigate_horizontal(stick_direction)
		repeat_left = REPEAT_INTERVAL


func _unhandled_input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		_move_stick(event.axis_value)
		get_viewport().set_input_as_handled()
		return
	if is_transitioning:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse: Vector2 = event.position - PAGE_ROW
		var page := roundi(mouse.x / PAGE_STEP + (TOTAL_PAGES - 1) * 0.5)
		if absf(mouse.y) <= 16 and page >= 0 and page < TOTAL_PAGES:
			_change_page(page - current_page)
			get_viewport().set_input_as_handled()
			return
	if (event.is_action_pressed("select_level") or event.is_action_pressed("ui_accept")) and current_focused_level != null:
		current_focused_level.trigger_button()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_left"):
		_navigate_horizontal(-1)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_right"):
		_navigate_horizontal(1)
		get_viewport().set_input_as_handled()
		return
	if current_focused_level == null:
		return
	var next_node: Node = null
	if event.is_action_pressed("level_up"):
		next_node = current_focused_level.neighbour_up
	elif event.is_action_pressed("level_down"):
		next_node = current_focused_level.neighbour_down
	if next_node:
		_focus_level(next_node)
		get_viewport().set_input_as_handled()

func _focus_level(level: Node) -> void:
	if not (level.is_unlocked or level.gear_locked) or level == current_focused_level:
		return
	if current_focused_level:
		current_focused_level.set_highlight(false)
	current_focused_level = level
	level.set_highlight(true)

func _navigate_horizontal(direction: int) -> void:
	if is_transitioning:
		return
	var visible_levels = _get_visible_levels()
	if visible_levels.is_empty():
		return
	var index = visible_levels.find(current_focused_level)
	if index == -1:
		_focus_edge_level(direction)
		# A page of locked gears must still allow navigation back.
		if current_focused_level == null:
			_change_page(direction)
		return
	var next_index = index + direction
	if next_index >= 0 and next_index < visible_levels.size():
		var next_level: Node = visible_levels[next_index]
		if next_level.is_unlocked or next_level.gear_locked:
			_focus_level(next_level)
		else:
			_change_page(direction)
	else:
		# At edge, change page directly
		_change_page(direction)

func _focus_edge_level(direction: int) -> void:
	var visible_levels := _get_visible_levels()
	if direction < 0:
		visible_levels.reverse()
	for level in visible_levels:
		if level.is_unlocked or level.gear_locked:
			_focus_level(level)
			return
	current_focused_level = null

func _get_visible_levels() -> Array:
	var visible_levels: Array = []
	var page_start_id := current_page * LEVELS_PER_PAGE + 1
	var page_end_id: int = min(page_start_id + LEVELS_PER_PAGE - 1, TOTAL_LEVELS)
	for level in all_levels:
		if is_instance_valid(level) and level.visible and level.level_id >= page_start_id and level.level_id <= page_end_id:
			visible_levels.append(level)
	return visible_levels

func _on_level_selected(level_id: int) -> void:
	if is_transitioning or level_id < 1 or level_id > mini(TOTAL_LEVELS, GameSaveManager.max_level_reached + 1):
		return
	if level_id == TOTAL_LEVELS and gears_to_unlock > 0:
		_show_requirement(level_id)
		return
	GameSaveManager.current_level = level_id - 1
	GameSaveManager.current_level_id = level_id
	GameSaveManager.set_level_paths()
	var target_path := GameSaveManager.get_level_path()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	if target_path == "":
		push_error("No level path found for level %d" % level_id)
		return
	load_level.emit(target_path, level_id)

func hide_level_buttons(is_hidden: bool)-> void:
	levels_root.visible = not is_hidden
	if is_instance_valid(left_button):
		left_button.visible = not is_hidden
		left_button.disabled = is_hidden
	if is_instance_valid(right_button):
		right_button.visible = not is_hidden
		right_button.disabled = is_hidden

# The dial lamps follow the same page index as the arrow buttons.
func _draw() -> void:
	var brass := Color("#c28943")
	var gold := Color("#ffda8d")
	var shadow := Color("#241406")
	for direction in [-1, 1]:
		var origin := Vector2(640 + direction * 205, 112)
		for index in 3:
			var start := origin + Vector2(0, (index - 1) * 7)
			var end := start + Vector2(direction * (122 - index * 28), 0)
			draw_line(start + Vector2.DOWN * 2, end + Vector2.DOWN * 2, shadow, 2.0)
			draw_line(start, end, gold if index == 0 else brass, 2.0)
		var pin := origin - Vector2(direction * 13, 0)
		draw_circle(pin, 6, shadow, true, -1, true)
		draw_circle(pin, 4, brass, true, -1, true)
		draw_circle(pin - Vector2.ONE, 2, gold, true, -1, true)

	var spacing := PAGE_STEP
	var left := PAGE_ROW - Vector2((TOTAL_PAGES - 1) * spacing / 2.0, 0)
	var right := left + Vector2((TOTAL_PAGES - 1) * spacing, 0)
	draw_line(left, right, shadow, 5)
	draw_line(left, right, Color("#896033"), 1.5)
	for page in TOTAL_PAGES:
		var pos := left + Vector2(page * spacing, 0)
		var active := page == current_page
		var radius := 8 if active else 5
		draw_circle(pos, radius + 2, shadow, true, -1, true)
		draw_circle(pos, radius, gold if active else brass, true, -1, true)
		draw_circle(pos, radius - 1.5, Color("#ffac29") if active else Color("#392718"), true, -1, true)
		if active:
			draw_circle(pos, 4.5, Color("#fff7bf"), true, -1, true)
