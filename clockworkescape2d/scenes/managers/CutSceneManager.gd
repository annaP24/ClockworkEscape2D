extends Node2D
class_name CutsceneManager

const CLOCK_ROOM := preload("res://scenes/game/end_scene/end_scene.tscn")
const PAN_SECONDS := 1.65
var is_playing := false


## The level owns completion. This also supports non-saving debug previews.
func start_cutscene(is_midpoint: bool, climber: Node2D = null) -> void:
	if is_playing:
		return
	var world := get_tree().current_scene
	if not world or not world.has_method("get_camera"):
		return
	var camera: Camera2D = world.get_camera()
	if not camera:
		return
	var level := camera.get_parent() as Level
	if not level:
		return
	is_playing = true
	var previous_mode := level.process_mode
	level.process_mode = Node.PROCESS_MODE_DISABLED
	var origin := camera.global_position
	var room := CLOCK_ROOM.instantiate() as MidPointCutScene
	room.is_finale = not is_midpoint
	add_child(room)
	room.global_position = origin - Vector2(0, 1280)
	# The camera belongs to the frozen level. Keep only the camera updating.
	var camera_mode := camera.process_mode
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	var pan := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pan.tween_property(camera, "global_position", room.global_position, PAN_SECONDS)
	if is_instance_valid(climber):
		var key := level.get_node_or_null("Key")
		if key:
			key.hide()
		climber.z_index = 12
		climber.rotation = 0.0
		pan.tween_property(climber, "global_position:y", room.global_position.y + 572, PAN_SECONDS)
		pan.tween_property(climber, "rotation", -TAU * 3, PAN_SECONDS)
	await pan.finished
	if is_instance_valid(climber):
		var dock := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		dock.tween_property(climber, "global_position", room.global_position + room.DIAL, 0.9)
		dock.tween_property(climber, "rotation", -TAU * 6, 0.9)
		await dock.finished
	await room.play()
	if not level.finishing:
		var back := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		back.tween_property(camera, "global_position", origin, PAN_SECONDS)
		await back.finished
	room.queue_free()
	camera.global_position = origin
	camera.process_mode = camera_mode
	level.process_mode = previous_mode
	is_playing = false
