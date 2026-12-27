@tool
extends AnimatableBody2D

const UP_DOWN := preload("res://scenes/interactables/platform/assets/small_platform_warm_brass_ud.png")
const LEFT_RIGHT := preload("res://scenes/interactables/platform/assets/small_platform_warm_brass_lr.png")
const HUB_UP_DOWN := preload("res://scenes/interactables/switch/assets/switch_stand2_warm_brass_ud.png")
const HUB_LEFT_RIGHT := preload("res://scenes/interactables/switch/assets/switch_stand2_warm_brass_lr.png")

@export var switch_1: Switch
@export var switch_2: Switch
@export var is_move_vertical : bool = true:
	set(value):
		is_move_vertical = value
		if is_node_ready():
			_update_markings()
@export var is_move_up : bool = false
@export var is_move_right : bool = false

@onready var move_delay_timer: Timer = $MoveDelayTimer

@export var wait_timeout : float = 0.5
@export var max_move_offset : float = 3*64.0
@export var move_speed : float = 150.0
var init_position : Vector2 = Vector2.ZERO
var target_position : Vector2 = Vector2.ZERO
var current_target : Vector2 = Vector2.ZERO

func _update_markings() -> void:
	$Sprite2D.texture = UP_DOWN if is_move_vertical else LEFT_RIGHT
	for wheel: Switch in [switch_1, switch_2]:
		if is_instance_valid(wheel):
			wheel.get_node("Sprite2D2").texture = HUB_UP_DOWN if is_move_vertical else HUB_LEFT_RIGHT


func _ready() -> void:
	_update_markings()
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	move_delay_timer.wait_time = wait_timeout
	init_position = global_position
	var offset : Vector2 = Vector2.ZERO

	if is_move_up and is_move_vertical:
		offset = Vector2(0, max_move_offset * -1)
	elif !is_move_up and is_move_vertical:
		offset = Vector2(0, max_move_offset * 1)
	elif is_move_right and !is_move_vertical:
		offset = Vector2(max_move_offset * 1, 0)
	elif !is_move_right and !is_move_vertical:
		offset = Vector2(max_move_offset * -1, 0)

	target_position = init_position + offset
	current_target = init_position

	for wheel: Switch in [switch_1, switch_2]:
		if is_instance_valid(wheel) and not wheel.is_active.is_connected(_on_switch_is_active):
			wheel.is_active.connect(_on_switch_is_active)
			wheel.is_not_active.connect(_on_switch_is_not_active)

func _physics_process(delta: float) -> void:
	global_position = global_position.move_toward(current_target, move_speed * delta)

func _on_switch_is_active():
	move_delay_timer.stop() # Cancel timers
	current_target = target_position

func _on_switch_is_not_active():
	move_delay_timer.start()

func _on_move_delay_timer_timeout() -> void:
	current_target = init_position
