extends "res://scenes/game/tutorials/tutorial_manager.gd"

const WHEEL := preload("res://scenes/interactables/switch/assets/Switch_brass_64x64_warm_brass.png")
@onready var level := get_parent() as Level

var learned := false

func _ready() -> void:
	super()
	if GameSaveManager.is_scene_seen(GameSaveManager.SWITCH_TAG):
		queue_free()
		return
	for wheel in level.get_node("Interactables").get_children():
		if wheel is Switch:
			wheel.is_active.connect(_learned, CONNECT_ONE_SHOT)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(level.player) or level.player.position.y < 860:
		return
	set_physics_process(false)
	banner.show_hint("Brass switches", "", &"", "Keep rolling against a wheel to turn it.", WHEEL)

func _learned() -> void:
	if learned or is_queued_for_deletion():
		return
	learned = true
	if level.campaign:
		GameSaveManager.mark_scene_seen(GameSaveManager.SWITCH_TAG)
	set_physics_process(false)
	if banner.visible:
		await banner.hide_hint().finished
	queue_free()
