extends Node
## Room sounds pause with the player and leave with this attempt. The score
## belongs to AudioManager so restarting a room doesn't restart the tune.

const ROLL := preload("res://assets/sounds/clockwork/rolling.ogg")
const AIR := preload("res://assets/sounds/clockwork/shaft.ogg")
const TRAIN := preload("res://assets/sounds/clockwork/gear_train.ogg")
const FLYWHEEL := preload("res://assets/sounds/clockwork/flywheel.ogg")
const CHARGE := preload("res://assets/sounds/clockwork/charge.wav")

var gear: PlayerFsmCustomDataLayer
var rolling: AudioStreamPlayer
var train: AudioStreamPlayer
var flywheel: AudioStreamPlayer
var state := ""
var last_warning := -1


func begin(player: PlayerFsmCustomDataLayer, total: int) -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	gear = player
	gear.fsm.fsm_state_changed.connect(_on_motion)
	EventBus.lightning_charging.connect(_on_charge)
	rolling = _loop(ROLL, -80.0)
	_loop(AIR, -3.0)
	set_repair(total)


func _loop(clip: AudioStreamOggVorbis, db: float) -> AudioStreamPlayer:
	var sound := AudioStreamPlayer.new()
	clip.loop = true
	sound.stream = clip
	sound.bus = &"SFX"
	sound.volume_db = db
	add_child(sound)
	sound.play()
	return sound


func set_repair(total: int) -> void:
	if not train and total >= GameSaveManager.FIRST_REPAIR:
		train = _loop(TRAIN, -65.0)
		create_tween().tween_property(train, "volume_db", -3.0, 1.15)
	if not flywheel and total >= GameSaveManager.GEARS_TO_WIND:
		flywheel = _loop(FLYWHEEL, -65.0)
		create_tween().tween_property(flywheel, "volume_db", -2.0, 1.35)


func _on_motion(next: String) -> void:
	state = next
	match state:
		"dashstate":
			AudioManager.play_sfx("dash", 0.045)
		"wallstate":
			AudioManager.play_sfx("mesh", 0.075)


func _process(delta: float) -> void:
	var ratio := 0.0
	if state == "wallstate" or (state == "runstate" and gear.is_on_floor()):
		ratio = clampf(gear.velocity.length() / gear.move_speed, 0.0, 1.0)
	rolling.pitch_scale = lerpf(0.58, 1.12, ratio)
	rolling.volume_linear = move_toward(rolling.volume_linear, 0.62 * ratio, delta * 8.0)


func _on_charge(seconds: float) -> void:
	# Synchronized banks share one cue. Its crest coincides with the strike.
	var frame := Engine.get_physics_frames()
	if frame == last_warning:
		return
	last_warning = frame
	var warning := AudioStreamPlayer.new()
	warning.stream = CHARGE
	warning.bus = &"SFX"
	warning.pitch_scale = CHARGE.get_length() / maxf(0.1, seconds)
	warning.volume_db = -4.0
	add_child(warning)
	warning.finished.connect(warning.queue_free)
	warning.play()
