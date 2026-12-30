extends FsmNodeState

func Enter(player_node):
	super(player_node)
	AudioManager.play_sfx("unwind", 0.055)
	player.update_animation(player.animations.DIE)
	player.velocity = Vector2.ZERO
