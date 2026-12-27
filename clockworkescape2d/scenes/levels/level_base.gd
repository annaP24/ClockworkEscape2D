extends Node2D
class_name Level

@export var level_id : int
@onready var collectable_scene = preload("res://scenes/collectables/collectable.tscn")
@onready var player_scene = preload("res://scenes/character_custom_data_layer/character.tscn")
@onready var spawn_marker: Marker2D = $SpawnMarker
@onready var background: Background = %Background
@onready var camera_2d: Camera2D
var finishing := false
var player : PlayerFsmCustomDataLayer
## Collectables picked up in this run; saved only when the exit is reached.
var run_mask : int = 0

func _ready() -> void:
	camera_2d = %Camera2D
	if has_node("LastExit"):
		# The final climb replaces the standard lift entirely.
		$ExitPlatform.queue_free()
		$LastExit.climbed.connect(_finish_level)
	else:
		EventBus.exit_animation_finished.connect(_finish_level)
		_require_power_pickup()
	_setup_collectables()
	if GameSaveManager.max_level_reached >= GameSaveManager.MIDPOINT_LEVEL:
		background.rotate_gears()
	FadeScreen.fade_in_finished.connect(_spawn_player, CONNECT_ONE_SHOT)
	FadeScreen.fade_in()


# An unclaimed power must never be skipped by wall-jumping past the lesson.
func _require_power_pickup() -> void:
	for name_in_room in ["DoubleJump", "Dash"]:
		var pickup := get_node_or_null(name_in_room)
		if not pickup or pickup.is_queued_for_deletion():
			continue
		var sensor: Area2D = $ExitPlatform/ExitArea
		var arrow: Sprite2D = $ExitPlatform/SpriteArrow
		sensor.monitoring = false
		arrow.modulate.a = 0.2
		pickup.tree_exited.connect(func():
			if is_instance_valid(sensor) and sensor.is_inside_tree():
				sensor.set_deferred("monitoring", true)
				arrow.modulate.a = 1.0
		, CONNECT_ONE_SHOT)


func _setup_collectables() -> void:
	var saved_mask := GameSaveManager.get_collected_mask(level_id)
	var index := 0
	for node in get_tree().get_nodes_in_group("collectable"):
		if not is_ancestor_of(node):
			continue
		node.index = index
		if saved_mask & (1 << index):
			# Notify listeners (e.g. tutorials) as if it was picked up, then remove it.
			node.collected.emit()
			node.queue_free()
		else:
			node.collected.connect(_on_collectable_collected.bind(index))
		index += 1

func _on_collectable_collected(index : int) -> void:
	run_mask |= 1 << index

func _spawn_player():
	player = player_scene.instantiate() as PlayerFsmCustomDataLayer
	player.position = spawn_marker.position
	add_child(player)
	player.player_died.connect(_on_player_died)
	if has_node("TutorialController"):
		var tutorial_controller = get_node("TutorialController") as Node
		tutorial_controller.player = player


func _unhandled_input(event: InputEvent) -> void:
	if finishing or CutSceneManager.is_playing:
		return
	if event.is_action_pressed("return"):
		if get_tree().current_scene == self:
			get_tree().quit()
			return
		EventBus.level_quit_requested.emit()
		# Prevents the action propagating to _unhandled_input of world_new and doe not show mainmenu for a moment
		get_viewport().set_input_as_handled()

func _on_player_died():
	if finishing:
		return
	if get_tree().current_scene == self:
		get_tree().call_deferred("reload_current_scene")
		return
	GameSaveManager.update_number_of_deaths()
	EventBus.level_restart_requested.emit()

func _finish_level() -> void:
	if finishing or CutSceneManager.is_playing:
		return
	finishing = true
	var campaign := get_tree().current_scene != self and not GameSaveManager.current_progress_path.is_empty()
	if campaign:
		GameSaveManager.commit_level_collectables(level_id, run_mask)
		if level_id > GameSaveManager.max_level_reached:
			GameSaveManager.save_progress(level_id)
	var midpoint := level_id == GameSaveManager.MIDPOINT_LEVEL
	var finale := level_id == GameSaveManager.MAX_NUM_OF_LEVELS and has_node("LastExit")
	if finale or (midpoint and not GameSaveManager.is_scene_seen(GameSaveManager.MID_SCENE_SEEN_TAG)):
		# Finish the physics callback before moving the character into the clock.
		await get_tree().process_frame
		await CutSceneManager.start_cutscene(midpoint, player if finale else null)
		if campaign:
			var tag := GameSaveManager.MID_SCENE_SEEN_TAG if midpoint else GameSaveManager.END_SCENE_SEEN_TAG
			GameSaveManager.mark_scene_seen(tag)
	if campaign:
		EventBus.level_return_to_map.emit(level_id)
	else:
		get_tree().call_deferred("reload_current_scene")


func get_camera() -> Camera2D:
	return camera_2d

func set_gameplay_frozen(frozen: bool, is_check_player: bool = true) -> void:
	if frozen:
		if is_check_player:
			while not player.is_on_floor():
				await get_tree().physics_frame
		process_mode = Node.PROCESS_MODE_DISABLED
	else:
		process_mode = Node.PROCESS_MODE_INHERIT
