extends CanvasLayer

const GEAR := preload("res://scenes/collectables/assets/collectable_new_warm_brass.png")
const EMPTY_GEAR := preload("res://scenes/collectables/assets/star_disabled_warm_brass.png")

@onready var level := get_parent() as Level
@onready var panel: Panel = $Shade/Panel
@onready var resume: StandardButton = %Resume
@onready var leave: StandardButton = %Quit

var previous_mode: ProcessMode
var previous_mouse: Input.MouseMode
var closing := false
var room_gears := 0


func _ready() -> void:
	previous_mode = level.process_mode
	previous_mouse = Input.mouse_mode
	GameSaveManager.save_stats_progress()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	get_tree().paused = true
	GameSaveManager.update_mouse_visibility()

	room_gears = GameSaveManager.get_collected_mask(level.level_id) | level.run_mask
	$Shade/Panel/Level.text = "Level %02d" % level.level_id
	if not level.campaign:
		%Quit/Label.text = "Quit practice"
		$Shade/Panel/Note.text = "Practice runs are not saved"
	elif level.run_mask:
		$Shade/Panel/Note.text = "Quitting will discard new gears"
	elif level.has_node("LastExit"):
		$Shade/Panel/Note.text = "Wind the clock to save new gears"

	panel.draw.connect(_draw_details)
	resume.pressed.connect(_close.bind(false))
	leave.pressed.connect(_close.bind(true))
	resume.grab_focus()
	$Shade.modulate.a = 0.0
	create_tween().tween_property($Shade, "modulate:a", 1.0, 0.12)


func _draw_details() -> void:
	# The same brass wings as the level picker, centered on the panel.
	var center := panel.size.x * 0.5
	panel.draw_set_transform(Vector2(center - 640.0, 0))
	VisualsManager.draw_title_wings(panel, 116.0, 64.0)
	panel.draw_set_transform(Vector2.ZERO)
	panel.draw_line(Vector2(267, 110), Vector2(267, 136), Color("#a46934"), 2.0)
	for i in GameSaveManager.GEARS_PER_LEVEL:
		var icon := GEAR if room_gears & (1 << i) else EMPTY_GEAR
		panel.draw_texture_rect(icon, Rect2(286 + 37 * i, 107, 32, 32), false, Color(1.33, 1.26, 1.18))


func _input(event: InputEvent) -> void:
	if closing:
		get_viewport().set_input_as_handled()
		return
	var pad_cancel: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
	if pad_cancel or event.is_action_pressed("pause") or event.is_action_pressed("return") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close(false)
	elif event is InputEventKey and event.is_action_pressed("up"):
		resume.grab_focus()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.is_action_pressed("down"):
		leave.grab_focus()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close(quit_level: bool) -> void:
	if closing:
		return
	closing = true
	# Allow the menu's Space/A confirmation to expire before polling Jump.
	await create_tween().tween_property($Shade, "modulate:a", 0.0, 0.10).finished
	level.process_mode = previous_mode
	get_tree().paused = false
	Input.mouse_mode = previous_mouse
	queue_free()
	if not quit_level:
		GameSaveManager.start_play_session()
	elif level.campaign:
		EventBus.level_quit_requested.emit()
	else:
		AudioManager.quit_game()
