extends "res://scenes/game/tutorials/tutorial_manager.gd"

const SPIKES := preload("res://scenes/obstacles/spikes/assets/spikes_warm_brass.png")

func _ready() -> void:
	super()
	teach(%ClimbArea, "Gear walls", "Hold", &"up", "to climb. Release to drop.")
	teach(%SpikeJumpArea, "Jump over the spikes", "Press", &"jump", "while running.", SPIKES)
	teach(%JumpClimbArea, "Jump and climb", "Jump to the gear wall. Hold", &"up", "to climb.")
	teach(%LoopArea, "Gear loops", "Hold", &"move", "to roll around corners.")
	teach(%WallJumpArea, "Wall jump", "Jump against the wall. Press", &"jump_left", "to push off.")
