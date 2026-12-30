extends Node2D
class_name Level

const PAUSE_MENU := preload("res://scenes/game/pause_menu.tscn")
const LEVEL_AUDIO := preload("res://scenes/levels/level_audio.gd")
var room_audio: LEVEL_AUDIO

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
var campaign := false
var gears_held := 0
var pending_repair := 0

func _enter_tree() -> void:
	# F6 bypasses the campaign loader. Set the room before pickups check their powers.
	if GameSaveManager.current_progress_path.is_empty():
		var index := GameSaveManager.all_level_paths.find(scene_file_path)
		if index >= 0:
			level_id = index + 1
			GameSaveManager.practice_level_id = level_id


func _ready() -> void:
	set_physics_process(false)
	get_window().focus_exited.connect(_pause_on_focus_loss)
	camera_2d = %Camera2D
	campaign = get_tree().current_scene != self and not GameSaveManager.current_progress_path.is_empty()
	gears_held = GameSaveManager.get_total_collected()
	if has_node("LastExit"):
		# The final climb replaces the standard lift entirely.
		$ExitPlatform.queue_free()
		# Starting this room directly in the editor previews a repaired clock.
		if not campaign:
			gears_held = GameSaveManager.GEARS_TO_WIND
		$LastExit.set_gear_total(gears_held)
		$LastExit.climbed.connect(_finish_level)
	else:
		EventBus.exit_animation_finished.connect(_finish_level)
		_require_power_pickup()
	_setup_collectables()
	if gears_held >= GameSaveManager.FIRST_REPAIR:
		background.rotate_gears()
	if campaign and level_id == 1 and GameSaveManager.max_level_reached == 0 \
			and not GameSaveManager.is_scene_seen(GameSaveManager.INTRO_TAG):
		await CutSceneManager.play_intro(self)
		GameSaveManager.mark_scene_seen(GameSaveManager.INTRO_TAG)
		_spawn_player()
	else:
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
	if finishing or run_mask & (1 << index):
		return
	run_mask |= 1 << index
	gears_held += 1
	if campaign and gears_held in [GameSaveManager.FIRST_REPAIR, GameSaveManager.GEARS_TO_WIND]:
		# Keep the threshold even if a second gear is picked up in the same jump.
		pending_repair = gears_held
		set_physics_process(true)
		if has_node("LastExit"):
			$LastExit.awaiting_landing = true
	if pending_repair == 0 and has_node("LastExit"):
		$LastExit.set_gear_total(gears_held)


func _physics_process(_delta: float) -> void:
	# The queue belongs to this attempt. Dying or quitting before landing drops it.
	if not pending_repair or finishing or get_tree().paused or CutSceneManager.is_playing:
		return
	if not is_instance_valid(player) or not player.is_movable or player.player_died_received:
		return
	if not player.is_on_floor() or player.velocity.y < 0.0:
		return
	set_physics_process(false)
	var first := pending_repair == GameSaveManager.FIRST_REPAIR
	var tag := GameSaveManager.FIRST_REPAIR_TAG if first else GameSaveManager.SECOND_REPAIR_TAG
	if not GameSaveManager.is_scene_seen(tag):
		var stage := MidPointCutScene.Stage.FIRST if first else MidPointCutScene.Stage.SECOND
		await CutSceneManager.start_cutscene(stage)
		# Seeing the repair and saving the gears are separate. Only an exit saves gears.
		GameSaveManager.mark_scene_seen(tag)
	pending_repair = 0
	room_audio.set_repair(gears_held)
	if first:
		background.rotate_gears()
	if has_node("LastExit"):
		$LastExit.awaiting_landing = false
		$LastExit.set_gear_total(gears_held)

func _spawn_player():
	player = player_scene.instantiate() as PlayerFsmCustomDataLayer
	player.position = spawn_marker.position
	add_child(player)
	room_audio = LEVEL_AUDIO.new()
	add_child(room_audio)
	room_audio.begin(player, gears_held)
	player.player_died.connect(_on_player_died)
	if has_node("TutorialController"):
		var tutorial_controller = get_node("TutorialController") as Node
		tutorial_controller.player = player


func _pause_on_focus_loss() -> void:
	if not is_inside_tree() or is_queued_for_deletion() or AudioManager.quitting:
		return
	if get_tree().paused or CutSceneManager.is_playing or finishing:
		return
	if is_instance_valid(player) and player.is_movable and not player.player_died_received:
		add_child(PAUSE_MENU.instantiate())


func _unhandled_input(event: InputEvent) -> void:
	if finishing or get_tree().paused or CutSceneManager.is_playing:
		return
	if not is_instance_valid(player) or player.player_died_received:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("return"):
		get_viewport().set_input_as_handled()
		add_child(PAUSE_MENU.instantiate())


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
	var finale := level_id == GameSaveManager.MAX_NUM_OF_LEVELS and has_node("LastExit")
	if finale and (not $LastExit.unlocked or gears_held < GameSaveManager.GEARS_TO_WIND):
		return
	finishing = true
	GameSaveManager.save_stats_progress()
	var main_menu := false
	if finale:
		# The winding action is the successful exit, even with 120 gears.
		main_menu = await CutSceneManager.start_cutscene(MidPointCutScene.Stage.WIND)
	elif campaign:
		_save_exit()
		if gears_held == GameSaveManager.TOTAL_COLLECTABLES and GameSaveManager.is_scene_seen(GameSaveManager.CLOCK_WOUND_TAG) and not GameSaveManager.is_scene_seen(GameSaveManager.MASTERY_TAG):
			GameSaveManager.mark_scene_seen(GameSaveManager.MASTERY_TAG)
			main_menu = await CutSceneManager.start_cutscene(MidPointCutScene.Stage.MASTERY)
	if not campaign:
		get_tree().call_deferred("reload_current_scene")
	elif main_menu:
		EventBus.ending_menu_requested.emit()
	else:
		EventBus.level_return_to_map.emit(level_id)


func on_clock_wound() -> void:
	if not campaign:
		return
	_save_exit()
	GameSaveManager.mark_scene_seen(GameSaveManager.CLOCK_WOUND_TAG)
	if gears_held == GameSaveManager.TOTAL_COLLECTABLES:
		GameSaveManager.mark_scene_seen(GameSaveManager.MASTERY_TAG)


func _save_exit() -> void:
	GameSession.level_completed = true
	GameSaveManager.commit_level_collectables(level_id, run_mask)
	if level_id > GameSaveManager.max_level_reached:
		GameSaveManager.save_progress(level_id)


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
