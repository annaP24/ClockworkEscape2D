extends Node2D
class_name LevelPick

signal load_level(path_to_level: String, level_id: int)
const LEVELS_PER_PAGE := 4
const PAGE_WIDTH := 1280.0
const TOTAL_PAGES := 10
const TOTAL_LEVELS := 40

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

func _ready() -> void:
	_collect_levels()
	initial_levels_position = levels_root.position
	if GameSaveManager.all_level_paths.is_empty():
		GameSaveManager.set_level_paths()
	_connect_nav_buttons()
	var next_level_id := clampi(GameSession.current_level_id + 1, 1, TOTAL_LEVELS)
	current_page = (next_level_id - 1) / LEVELS_PER_PAGE
	unlock_levels()
	_focus_edge_level(1)
	for level in _get_visible_levels():
		if level.level_id == next_level_id:
			_focus_level(level)
			break
	_update_page_buttons()
	_apply_page()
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
	_animate_page_transition(direction)
	_update_page_buttons()

func _animate_page_transition(direction: int) -> void:
	is_transitioning = true
	_update_page_buttons()
	var slide_distance = 220.0 * direction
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
		tween.parallel().tween_property(level, "position:x", level.position.x - slide_distance, 0.75)
		tween.parallel().tween_property(level, "rotation_degrees", 0.0, 0.75)
		tween.parallel().tween_property(level, "modulate:a", 1.0, 0.75)
		tween.finished.connect(func():
			if is_transitioning:
				is_transitioning = false
				_update_page_buttons()
		)

func _apply_page() -> void:
	var max_level_unlocked: int = min(
		GameSaveManager.load_progress() + 1,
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
			level.set_highlight(false)
			if current_focused_level == level:
				current_focused_level = null
			level.is_unlocked = false
			continue
		level.update_id(actual_level_id)
		level.parent = self
		level.is_unlocked = actual_level_id <= max_level_unlocked and not GameSaveManager.all_level_paths[actual_level_id - 1].is_empty()
		if level.is_unlocked:
			level.set_sprite_state(level.ButtonState.IDLE)
		else:
			level.set_sprite_state(level.ButtonState.DISABLED)
		if !level.level_selected.is_connected(_on_level_selected):
			level.level_selected.connect(_on_level_selected)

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

func _unhandled_input(event: InputEvent) -> void:
	if !visible:
		return
	if get_tree().paused:
		return
	if event.is_action_pressed("select_level") and current_focused_level != null:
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
	if !level.is_unlocked:
		return
	current_focused_level = level

func _navigate_horizontal(direction: int) -> void:
	if is_transitioning:
		return
	var visible_levels = _get_visible_levels()
	if visible_levels.is_empty():
		return
	var index = visible_levels.find(current_focused_level)
	if index == -1:
		_focus_edge_level(direction)
		return
	var next_index = index + direction
	if next_index >= 0 and next_index < visible_levels.size():
		var next_level: Node = visible_levels[next_index]
		if next_level.is_unlocked:
			_focus_level(next_level)
	else:
		# At edge, change page directly
		_change_page(direction)
		_focus_edge_level(direction)

func _focus_edge_level(direction: int) -> void:
	var visible_levels := _get_visible_levels()
	if direction < 0:
		visible_levels.reverse()
	for level in visible_levels:
		if level.is_unlocked:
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
	if level_id < 1 or level_id > TOTAL_LEVELS:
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
