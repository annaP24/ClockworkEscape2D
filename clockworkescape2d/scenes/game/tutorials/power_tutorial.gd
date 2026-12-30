extends Node2D
## Only active the first time this room's power is unlocked.

const Collectable := preload("res://scenes/collectables/collectable.gd")
@export var pickup: Collectable
@onready var level := get_parent() as Level
@onready var banner: TutorialBanner = $TutorialBanner

var showing := false
var previous_mode: ProcessMode
var was_paused: bool

func _ready() -> void:
	set_process_input(false)
	if not pickup or pickup.is_queued_for_deletion():
		queue_free()
		return
	pickup.collected.connect(_on_collected, CONNECT_ONE_SHOT)

func _on_collected() -> void:
	$Pop.global_position = pickup.global_position
	$Pop.restart()
	var icon: Texture2D = pickup.get_node("Sprite2D").texture
	if pickup.collectable_type == Collectable.CollectableTypes.DOUBLE_JUMP:
		banner.show_hint("You collected Double Jump!", "Press", &"jump", "again in midair.", icon)
	else:
		banner.show_hint("You collected Dash!", "Press", &"dash", "to dash forward.", icon)

	# Level normally processes even when paused. Only this prompt and its
	# burst should keep running while the player reads.
	previous_mode = level.process_mode
	GameSaveManager.save_stats_progress()
	was_paused = get_tree().paused
	showing = true
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	get_tree().paused = true
	set_process_input(true)

func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	var click: bool = event is InputEventMouseButton and event.button_index in [
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2
	]
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch or click):
		return
	set_process_input(false)
	# Let the confirmation press expire before the character polls input.
	await banner.hide_hint().finished
	_resume_level()

func _resume_level() -> void:
	if showing:
		showing = false
		level.process_mode = previous_mode
		get_tree().paused = was_paused
		if level.campaign and not level.is_queued_for_deletion():
			GameSaveManager.start_play_session()

func _exit_tree() -> void:
	_resume_level()
