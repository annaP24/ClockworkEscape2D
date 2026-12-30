extends FsmNodeState

enum RollDirection {CW = 1, CCW = -1, NONE = 0}

var roll_direction : RollDirection = RollDirection.CW
var tangent_coef : int = 30
var pressed_direction : int = 0

func Enter(player_node):
	super(player_node)
	player.can_wall_coyote_jump = true
	player.wall_jump_coyote_timer.start(player.wall_coyote_timeout)
	# cw und ccw detection
	roll_direction = get_roll_direction()
	player.coyote_timer.stop()
	player.jump_count = player.max_jump_count
	if roll_direction == 0:
		player.set_can_grab(false)
		change_state("FallState")

	# Update animation
	if roll_direction < 0:
		player.update_animation(player.animations.RUN_RIGHT)
	else:
		player.update_animation(player.animations.RUN_LEFT)


func Physics_Update(_delta):
	if not player.is_movable:
		return

	var points := player.get_collision_points()
	if not points.is_empty():
		var contact: Vector2 = (points[0] - player.global_position).normalized()
		# A trailing sensor point leans back at the end of the teeth. Follow
		# the flat support here, but use the tangent around a real corner.
		if player.is_on_floor() and player.get_floor_normal().is_equal_approx(Vector2.UP) \
				and contact.y > absf(contact.x):
			contact = Vector2.DOWN
		var tangent := Vector2(-contact.y, contact.x) * roll_direction
		player.velocity = tangent * player.move_speed + contact * tangent_coef
	player.move_and_slide()

	if Input.is_action_just_pressed("jump"):
		player.set_can_grab(false)
		change_state("JumpState")
		return

	var holding_direction := Input.is_action_pressed("left") or Input.is_action_pressed("right") \
			or Input.is_action_pressed("up") or Input.is_action_pressed("down")
	if holding_direction and player.get_walkable_wall_side() != player.WallSide.NONE:
		return

	if player.is_on_floor():
		# Carry the current speed across the seam without a landing event.
		change_state("RunState" if get_input_x() != 0.0 else "IdleState")
	else:
		player.set_can_grab(false)
		player.jump_count = 0
		change_state("FallState")


func get_average_wall_normal() -> Vector2:
	var points = player.get_collision_points()
	if points.is_empty():
		return Vector2.ZERO

	var normal : Vector2 = Vector2.ZERO
	for p in points:
		normal += (player.global_position - p).normalized()

	return normal.normalized()

func get_roll_direction() -> RollDirection:

	var y_axis = Input.get_axis("up", "down")
	var x_axis = Input.get_axis("left", "right")

	if y_axis == 1:
		pressed_direction = 1 #down
	elif y_axis == -1:
		pressed_direction = -1 #up
	elif x_axis == 1:
		pressed_direction = 2 #right
	elif x_axis == -1:
		pressed_direction = -2	#left

	if player.get_walkable_wall_side() == player.WallSide.RIGHT and y_axis > 0:
		return RollDirection.CW
	if player.get_walkable_wall_side() == player.WallSide.RIGHT and y_axis < 0:
		return RollDirection.CCW

	if player.get_walkable_wall_side() == player.WallSide.LEFT and y_axis > 0:
		return RollDirection.CCW
	if player.get_walkable_wall_side() == player.WallSide.LEFT and y_axis < 0:
		return RollDirection.CW

	if player.get_walkable_wall_side() == player.WallSide.UP and x_axis > 0:
		return RollDirection.CW
	if player.get_walkable_wall_side() == player.WallSide.UP and x_axis < 0:
		return RollDirection.CCW

	if player.get_walkable_wall_side() == player.WallSide.DOWN and x_axis > 0:
		return RollDirection.CCW
	if player.get_walkable_wall_side() == player.WallSide.DOWN and x_axis < 0:
		return RollDirection.CW

	return RollDirection.NONE
