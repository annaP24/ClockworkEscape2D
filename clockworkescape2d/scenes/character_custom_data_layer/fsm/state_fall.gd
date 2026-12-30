extends FsmNodeState

func Physics_Update(delta):
	if not player.is_movable:
		return

	player.move_player_x(get_input_x())

	if player.velocity.y < 0: # Still rising
		player.apply_gravity(player.fall_gravity * player.gravity_coef, delta)
	else:
		player.apply_gravity(player.fall_gravity, delta)

	player.get_wall_direction()
	player.move_and_slide()

	var jump_pressed := Input.is_action_just_pressed("jump")
	# Resolve contact before spending any airborne move on this tick.
	if player.is_on_floor():
		player.reset_ground_moves()
		squash_on_land()
		AudioManager.play_sfx("landing", 0.045)
		if not try_dash():
			change_state("JumpState" if jump_pressed or player.jump_buffer else "IdleState")
		return

	if try_dash():
		return
	if jump_pressed:
		if player.can_wall_coyote_jump and player.wall_jump_count > 0:
			player.wall_jump_count = 0
			change_state("JumpState")
			return
		if player.jump_count > 0:
			change_state("JumpState")
			return
		# Save only a press that wasn't already spent on an air jump.
		player.jump_buffer = true
		player.jump_buffer_timer.start(player.jump_buffer_timeout)

	if _can_attach():
		change_state("WallContactState")


func _can_attach() -> bool:
	var side := player.get_walkable_wall_side()
	if player.get_can_grab():
		return side != player.WallSide.NONE or player.get_movable_wall_side() != player.WallSide.NONE
	# A release must survive entry into Fall. The sensor clears the lock once
	# the gear moves away. A fresh direction can reattach sooner.
	if side == player.WallSide.LEFT or side == player.WallSide.RIGHT:
		return Input.is_action_just_pressed("up") or Input.is_action_just_pressed("down")
	if side == player.WallSide.UP or side == player.WallSide.DOWN:
		return Input.is_action_just_pressed("left") or Input.is_action_just_pressed("right")
	return false


func squash_on_land():
	var tween = get_parent().create_tween()
	tween.set_trans(Tween.TRANS_BOUNCE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(player.squash_marker, "scale", Vector2(1.3, 0.7), 0.1)
	tween.tween_property(player.squash_marker, "scale", Vector2(1.0, 1.0), 0.2)
