extends "res://scenes/game/tutorials/tutorial_manager.gd"

const CRACKED := preload("res://scenes/platforms/dissapearing_platform/assets/breakable_platform_warm_brass.png")

@onready var level := get_parent() as Level

func _ready() -> void:
	super()
	# Detect the device used to skip the opening while the level is paused.
	banner.process_mode = Node.PROCESS_MODE_ALWAYS
	teach(%WallJumpArea, "Wall jump", "Press", &"jump", "again as you touch the wall.")
	teach(%BreakArea, "Cracked platforms", "", &"", "They break shortly after you land.", CRACKED)


func _physics_process(_delta: float) -> void:
	# Wait for the playable gear, whether the opening played or was skipped.
	var player := level.player
	if not is_instance_valid(player) or not player.is_movable:
		return
	if not is_zero_approx(player.velocity.x):
		banner.process_mode = Node.PROCESS_MODE_INHERIT
		set_physics_process(false)
		if banner.action == &"walk":
			banner.hide_hint()
	elif player.is_on_floor() and not banner.visible:
		banner.process_mode = Node.PROCESS_MODE_INHERIT
		banner.show_hint("Move left or right", "Use", &"walk", "", TutorialBanner.PLAYER)
