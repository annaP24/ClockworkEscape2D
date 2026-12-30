extends FsmNodeState

func Enter(player_node):
	super(player_node)
	player.is_player_moving = false
	player.reset_ground_moves()
	player.set_can_grab(true)
	player.update_animation(player.animations.IDLE)

func Physics_Update(_delta):
	if not player.is_movable:
		return
	var input_x := get_input_x()
	player.move_player_x(0.0)
	player.move_and_slide()

	# Start the grace period even if a platform disappears on a dash press.
	if not player.is_on_floor():
		player.coyote_timer.start(player.idle_fall_coyote_timeout)
	if try_dash():
		return
	if Input.is_action_just_pressed("jump") or player.jump_buffer:
		change_state("JumpState")
		return
	if not player.is_on_floor():
		change_state("FallState")
		return

	var side := player.get_walkable_wall_side()
	if side == player.WallSide.LEFT or side == player.WallSide.RIGHT:
		var moving_away := (side == player.WallSide.LEFT and input_x > 0.0) \
				or (side == player.WallSide.RIGHT and input_x < 0.0)
		if moving_away:
			change_state("RunState")
		elif Input.is_action_pressed("up"):
			change_state("WallContactState")
	elif side == player.WallSide.DOWN:
		if input_x != 0.0 or Input.is_action_just_pressed("down"):
			change_state("WallContactState")
	elif input_x != 0.0:
		change_state("RunState")
