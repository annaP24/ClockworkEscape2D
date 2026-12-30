extends FsmNodeState

@export var falldown_time = 0.05

@onready var falldown_timer = $falldown_timer

func Enter(player_node):
	super(player_node)
	player.reset_dash()
	falldown_timer.start(falldown_time)

	player.update_animation(player.animations.IDLE)

func Physics_Update(_delta):
	if not player.is_movable:
		return

	player.move_and_slide()

	# The final contact tick is still a valid time to jump or start a climb.
	var side := player.get_walkable_wall_side()
	if Input.is_action_just_pressed("jump") or player.jump_buffer:
		player.set_can_grab(false)
		change_state("JumpState")
	elif (side == player.WallSide.LEFT or side == player.WallSide.RIGHT) and Input.get_axis("up", "down") != 0.0:
		change_state("WallState")
	elif (side == player.WallSide.UP or side == player.WallSide.DOWN) and get_input_x() != 0.0:
		change_state("WallState")
	elif player.get_movable_wall_side() != player.WallSide.NONE:
		change_state("WallMovableState")
	elif falldown_timer.is_stopped():
		player.set_can_grab(false)
		change_state("FallState")
