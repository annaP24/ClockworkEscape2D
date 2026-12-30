extends "res://scenes/game/tutorials/tutorial_manager.gd"

const CRACKED := preload("res://scenes/platforms/dissapearing_platform/assets/breakable_platform_warm_brass.png")
const SPIKES := preload("res://scenes/obstacles/spikes/assets/spikes_warm_brass.png")

@onready var level := get_parent() as Level

func _ready() -> void:
	super()
	# Detect the device used to skip the opening while the level is paused.
	banner.process_mode = Node.PROCESS_MODE_ALWAYS
	teach(%WallJumpArea, "Wall jump", "Press", &"jump", "again as you touch the wall.")
	teach(%BreakArea, "Cracked platforms", "", &"", "They break shortly after you land.", CRACKED)
	teach(%SpikeJumpArea, "Deadly spikes", "Run and hold", &"jump", "to jump over them.", SPIKES)


func _physics_process(_delta: float) -> void:
	# Wait for the playable gear, whether the opening played or was skipped.
	var player := level.player
	if not is_instance_valid(player) or not player.is_movable:
		return
	if not player.is_on_floor():
		if player.velocity.y < 0:
			set_physics_process(false)
			if banner.action == &"walk" or banner.action == &"jump":
				banner.hide_hint()
		return
	banner.process_mode = Node.PROCESS_MODE_INHERIT
	if absf(player.position.x - level.spawn_marker.position.x) >= 48:
		set_physics_process(false)
		banner.show_hint("Jump", "Press", &"jump", "to jump. Hold to go higher.", TutorialBanner.PLAYER)
		player.fsm.fsm_state_changed.connect(_on_first_jump)
	elif not banner.visible:
		banner.show_hint("Move left or right", "Use", &"walk", "", TutorialBanner.PLAYER)


func _on_first_jump(state: String) -> void:
	if state != "jumpstate":
		return
	level.player.fsm.fsm_state_changed.disconnect(_on_first_jump)
	if banner.action == &"jump":
		banner.hide_hint()
