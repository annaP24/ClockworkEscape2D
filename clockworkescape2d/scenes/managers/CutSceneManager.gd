extends Node2D
class_name CutsceneManager

const CLOCK_ROOM := preload("res://scenes/game/end_scene/end_scene.tscn")
const OPENING := preload("res://scenes/game/intro/opening.gd")
const Stage := MidPointCutScene.Stage
const PAN_SECONDS := 1.45
var is_playing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Run above the real first room. The player spawns only after the camera returns.
func play_intro(level: Level) -> void:
	is_playing = true
	GameSaveManager.save_stats_progress()
	var camera := level.get_camera()
	var previous_mode := level.process_mode
	var camera_mode := camera.process_mode
	var was_paused := get_tree().paused
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true

	var opening := OPENING.new()
	add_child(opening)
	opening.begin(CLOCK_ROOM.instantiate(), camera, level.spawn_marker.global_position)
	FadeScreen.fade_in()
	await opening.finished
	opening.queue_free()
	camera.process_mode = camera_mode
	level.process_mode = previous_mode
	get_tree().paused = was_paused
	is_playing = false
	GameSaveManager.start_play_session()


## Returns true only when the player chooses Main Menu at the ending.
func start_cutscene(stage: MidPointCutScene.Stage) -> bool:
	var world := get_tree().current_scene
	if is_playing or not world or not world.has_method("get_camera"):
		return false
	var camera: Camera2D = world.get_camera()
	if not camera:
		return false
	var level := camera.get_parent() as Level
	if not level:
		return false
	if stage == Stage.WIND and (not level.finishing or not level.has_node("LastExit") or not level.get_node("LastExit").unlocked):
		return false

	is_playing = true
	if not level.finishing:
		GameSaveManager.save_stats_progress()
	# Freeze the landing platform and its timers while the camera visits the clock.
	var previous_mode := level.process_mode
	var camera_mode := camera.process_mode
	var was_paused := get_tree().paused
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	await get_tree().process_frame

	var origin := camera.global_position
	var room := CLOCK_ROOM.instantiate() as MidPointCutScene
	room.stage = stage
	room.total = level.gears_held
	room.in_last_level = level.has_node("LastExit")
	room.carrying_key = room.in_last_level and level.get_node("LastExit").has_key
	if stage == Stage.WIND:
		room.wound.connect(level.on_clock_wound, CONNECT_ONE_SHOT)
	add_child(room)
	room.global_position = origin - Vector2(0, 1280)
	var pan := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pan.tween_property(camera, "global_position", room.global_position, PAN_SECONDS)
	if stage == Stage.WIND:
		var player := level.player
		player.z_index = 12
		player.rotation = 0.0
		# Carry the key up the shaft and into the hub with the player.
		var key: Node2D = level.get_node("Key")
		var lift := room.global_position.y + room.DIAL.y
		pan.tween_property(player, "global_position:y", lift, PAN_SECONDS)
		pan.tween_property(player, "rotation", -TAU * 3, PAN_SECONDS)
		pan.tween_property(key, "global_position:y", lift - 28, PAN_SECONDS)
	await pan.finished
	if stage == Stage.WIND:
		var hub := room.global_position + room.DIAL
		var dock := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		dock.tween_property(level.player, "global_position", hub, 0.9)
		dock.tween_property(level.player, "rotation", -TAU * 6, 0.9)
		dock.tween_property(level.get_node("Key"), "global_position", hub + Vector2(-30, -28), 0.9)
		await dock.finished
		level.get_node("Key").hide()
		level.player.hide()

	var main_menu := await room.play()
	if not level.finishing:
		var back := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		back.tween_property(camera, "global_position", origin, PAN_SECONDS)
		await back.finished
	room.queue_free()
	camera.global_position = origin
	camera.process_mode = camera_mode
	level.process_mode = previous_mode
	get_tree().paused = was_paused
	is_playing = false
	if not level.finishing:
		GameSaveManager.start_play_session()
	return main_menu
