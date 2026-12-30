extends Node

# Use a pool of players to handle multiple sounds at once
@export var sfx_pool_size: int = 16

var music_player: AudioStreamPlayer
var overtones: AudioStreamPlayer
var blend: Tween
var restored := false
var sfx_players: Array[AudioStreamPlayer] = []
var pool_index: int = 0
var music_volume : float = 0.0
var sfx_volume : float = 0.0
var master_volume : float = 0.0
var quitting := false

# A dictionary to store preloaded sounds or use ResourcePaths
var sounds = {
	"gate": preload("res://assets/sounds/clockwork/gate.wav"),
	"fracture": preload("res://assets/sounds/clockwork/fracture.wav"),
	"unwind": preload("res://assets/sounds/clockwork/unwind.wav"),
	"landing": preload("res://assets/sounds/clockwork/landing.wav"),
	"mesh": preload("res://assets/sounds/clockwork/mesh.wav"),
	"dash": preload("res://assets/sounds/clockwork/dash.wav"),
	"ground_reached": preload("res://assets/sounds/825656__1love__1love_kick_ding.wav"),
	"click": preload("res://assets/sounds/click2.ogg"),
	"collected": preload("res://assets/sounds/788072__mediasaur__coin_collect.wav")
}

var music_tracks = {
	"main_theme": "res://assets/sounds/clockwork/quiet_hours.ogg"
}

func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_tree().root.close_requested.connect(quit_game)
	# Initialize Music Player
	music_player = AudioStreamPlayer.new()
	music_player.bus = &"Music"
	music_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(music_player)
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Initialize SFX Pool
	for i in sfx_pool_size:
		var p = AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		sfx_players.append(p)
	play_music("main_theme")

# An airy upper octave of the existing recording follows a restored save.
# Filter out the high clock ticks before shifting, so the pulse stays single.
func _make_overtones() -> void:
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, &"Clock overtones")
	AudioServer.set_bus_send(bus, &"Music")
	var soft := AudioEffectLowPassFilter.new()
	soft.cutoff_hz = 1080.0
	soft.resonance = 0.1
	AudioServer.add_bus_effect(bus, soft)
	var octave := AudioEffectPitchShift.new()
	octave.pitch_scale = 2.0
	AudioServer.add_bus_effect(bus, octave)
	var space := AudioEffectReverb.new()
	space.wet = 0.55
	space.dry = 0.48
	space.room_size = 0.67
	AudioServer.add_bus_effect(bus, space)
	overtones = AudioStreamPlayer.new()
	overtones.bus = &"Clock overtones"
	overtones.process_mode = Node.PROCESS_MODE_PAUSABLE
	overtones.volume_db = -70.0
	add_child(overtones)


func set_clock_restored(active: bool) -> void:
	if active == restored or quitting:
		return
	restored = active
	if not overtones:
		_make_overtones()
	if blend:
		blend.kill()
	blend = create_tween()
	if active:
		overtones.stream = music_player.stream
		overtones.play(music_player.get_playback_position())
		blend.tween_property(overtones, "volume_db", -20.0, 1.5)
	else:
		blend.tween_property(overtones, "volume_db", -70.0, 0.55)
		blend.tween_callback(overtones.stop)


func quit_game() -> void:
	if quitting:
		return
	quitting = true
	var tree := get_tree()
	# Don't let a hazard start another cue while the last sounds are stopping.
	if tree.current_scene:
		tree.current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	for sound in tree.root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	# Let the mixer retire active voices before the scene tree is destroyed.
	await tree.create_timer(0.1, true, false, true).timeout
	tree.quit()

func _start_track(stream: AudioStream, fade_duration: float) -> void:
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	music_player.stream = stream
	music_player.volume_db = -55.0
	music_player.play()

	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", -6.0, fade_duration)

func play_sfx(sfx_name: String, pitch_variance: float = 0.1) -> void:
	if quitting:
		return
	if not sounds.has(sfx_name):
		push_warning("SFX not found: ", sfx_name)
		return

	var player = sfx_players[pool_index]
	player.stream = sounds[sfx_name]

	# Add slight randomness to pitch to prevent "machine-gun" effect
	player.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)

	player.play()

	# Increment pool index
	pool_index = (pool_index + 1) % sfx_pool_size

func play_music(track_name: String, fade_duration: float = 1.0) -> void:
	if not music_tracks.has(track_name): return

	var stream  = load(music_tracks[track_name])
	# If music is already playing, fade out and switch
	if music_player.playing:
		var tween = create_tween()
		tween.tween_property(music_player, "volume_db", -80.0, fade_duration)
		tween.tween_callback(func(): _start_track(stream, fade_duration))
	else:
		_start_track(stream, fade_duration)


## --- Bus volume control (For Settings Menus) ---
func set_bus_volume(bus_name: String, linear_volume: float) -> void:
	var bus_index = AudioServer.get_bus_index(bus_name)
	# Convert 0.0-1.0 slider value to Decibels
	if bus_name == "Music" or bus_name == "SFX":
		AudioServer.set_bus_mute(bus_index, is_zero_approx(linear_volume))
	var db = linear_to_db(maxf(linear_volume, 0.0001))
	AudioServer.set_bus_volume_db(bus_index, db)
	if linear_volume != 0.0:
		if bus_name == "SFX":
			sfx_volume = db
		elif bus_name == "Music":
			music_volume = db
		elif bus_name == "Master":
			master_volume = db

func mute_all_sound(is_muted: bool) -> void:
	# Keep slider levels intact when toggling the master mute.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), is_muted)
