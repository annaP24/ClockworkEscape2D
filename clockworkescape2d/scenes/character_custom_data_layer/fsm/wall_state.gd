extends FsmNodeState

enum RollDirection {CW = 1, CCW = -1, NONE = 0}

var roll_direction : RollDirection = RollDirection.CW
var tangent_coef : int = 30
var previous_input_x := 0.0

func Enter(player_node):
	super(player_node)
	previous_input_x = get_input_x()
	roll_direction = get_roll_direction()
	if roll_direction == RollDirection.NONE:
		player.set_can_grab(false)
		change_state("FallState")
		return

	# A new grip, including on the same wall, earns one new push-off.
	player.wall_jump_count = player.wall_jump_count_max
	player.can_wall_coyote_jump = true
	player.wall_jump_coyote_timer.start(player.wall_coyote_timeout)
	player.coyote_timer.stop()
	player.jump_count = player.max_jump_count
	_update_roll_animation()


func _update_roll_animation() -> void:
	if roll_direction < 0:
		player.update_animation(player.animations.RUN_RIGHT)
	else:
		player.update_animation(player.animations.RUN_LEFT)


func Physics_Update(_delta):
	if not player.is_movable:
		return

	# A held key follows the whole loop. Only a new horizontal input can turn
	# the gear around, including a key swap that briefly holds both directions.
	var input_x := get_input_x()
	var steering := input_x != previous_input_x or Input.is_action_just_pressed("left") \
			or Input.is_action_just_pressed("right")
	previous_input_x = input_x
	var points := player.get_collision_points()
	if not points.is_empty():
		var contact: Vector2 = (points[0] - player.global_position).normalized()
		# A trailing sensor point leans back at the end of the teeth. Follow
		# the flat support here, but use the tangent around a real corner.
		if player.is_on_floor() and player.get_floor_normal().is_equal_approx(Vector2.UP) \
				and contact.y > absf(contact.x):
			contact = Vector2.DOWN
		var tangent := Vector2(-contact.y, contact.x) * roll_direction
		var horizontal := absf(tangent.x) > absf(tangent.y) and (player.is_on_floor() or player.is_on_ceiling())
		if horizontal and steering and input_x * tangent.x < 0.0:
			_reverse_roll()
			tangent = -tangent
			player.facing_direction = input_x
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
		change_state("RunState" if input_x != 0.0 else "IdleState")
	else:
		player.set_can_grab(false)
		player.jump_count = 0
		change_state("FallState")


func _reverse_roll() -> void:
	# The two clips travel through the same angles in opposite directions.
	# Mirror the playback time so the teeth stay in place at the turn.
	var spin := player.animation_player_rotate
	var time := spin.current_animation_length - spin.current_animation_position
	roll_direction = RollDirection.CCW if roll_direction == RollDirection.CW else RollDirection.CW
	_update_roll_animation()
	spin.seek(time, true)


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
