extends Control
## A theatre with its own camera. No active Level, save writes or exit signals.
signal finished
const OPENING := preload("res://scenes/game/intro/opening.gd")
const CLOCK := preload("res://scenes/game/end_scene/end_scene.tscn")
const Stage := MidPointCutScene.Stage

var screen: SubViewport
var old_music_pause := false
var old_overtones_pause := false

func begin(index: int) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	old_music_pause = AudioManager.music_player.stream_paused
	AudioManager.music_player.stream_paused = true
	if AudioManager.overtones:
		old_overtones_pause = AudioManager.overtones.stream_paused
		AudioManager.overtones.stream_paused = true
	var display := SubViewportContainer.new()
	add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen = SubViewport.new()
	screen.size = Vector2i(1280,830)
	screen.world_2d = World2D.new()
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	display.add_child(screen)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.zoom = Vector2(0.645,0.65)
	screen.add_child(camera)
	var room := CLOCK.instantiate() as MidPointCutScene
	if index == 0:
		# Borrow just the scenery of the first room, without starting a run.
		var first: Node = load(GameSaveManager.all_level_paths[0]).instantiate()
		var spawn: Vector2 = first.get_node("SpawnMarker").position
		for path in ["Background", "TileMapLayer_2", "Deco"]:
			var part := first.get_node_or_null(path)
			if part:
				part.owner = null
				first.remove_child(part)
				screen.add_child(part)
		first.free()
		var opening := OPENING.new()
		screen.add_child(opening)
		opening.begin(room, camera, spawn)
		await opening.finished
	else:
		room.stage = [Stage.FIRST, Stage.SECOND, Stage.WIND, Stage.MASTERY][index-1]
		room.total = [40,80,80,120][index-1]
		screen.add_child(room)
		await room.play(true)
	finished.emit()

func _exit_tree() -> void:
	AudioManager.music_player.stream_paused = old_music_pause
	if AudioManager.overtones:
		AudioManager.overtones.stream_paused = old_overtones_pause
