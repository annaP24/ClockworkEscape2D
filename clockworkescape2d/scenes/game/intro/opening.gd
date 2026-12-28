extends Node2D
## A short, skippable prologue above the real first level. All cues share the
## same timeline so the shot can be cut at any point without orphaned tweens.
signal finished

const SHAFT := preload("res://scenes/game/intro/clock_shaft.gd")
const CAPTIONS := preload("res://scenes/game/intro/intro_captions.gd")
const HERO := preload("res://scenes/character_custom_data_layer/assets/dark/gear_luminous_warm_brass.png")
const SNAP := preload("res://assets/sounds/mainspring_snap.wav")
const TICK := preload("res://assets/sounds/escapement_tick.wav")
const FALL := preload("res://assets/sounds/gear_fall.wav")
const CLICK := preload("res://assets/sounds/click2.ogg")
const PING := preload("res://assets/sounds/788072__mediasaur__coin_collect.wav")
const BREAK := 2.64
const WAKE := 4.65
const DROP := 6.85
const TILE_SIZE := 64.0
const BOUNCE := 0.36
const LAUNCH := -242.0
const GRAVITY := 2460.0
const TERMINAL := 1760.0
const ACCEL_TIME := (TERMINAL - LAUNCH) / GRAVITY
const ACCEL_DISTANCE := (LAUNCH + TERMINAL) * 0.5 * ACCEL_TIME

var camera: Camera2D
var origin: Vector2
var zoom: Vector2
var spawn: Vector2
var impact: Vector2
var room: MidPointCutScene
var captions := CAPTIONS.new()
var shaft := SHAFT.new()
var sockets: Array[Vector2] = []
var drive: Node2D
var hero: Vector2
var release: Vector2
var glow := GradientTexture2D.new()
var time := 0.0
var landing: float
var skipping := false
var previous_second := 35
var clinks := 0


func begin(chamber: MidPointCutScene, view: Camera2D, destination: Vector2) -> void:
	name = "Opening"
	camera = view
	origin = camera.global_position
	zoom = camera.zoom
	spawn = destination
	# T1's marker is slightly above the ground. Bounce off the tile below,
	# then return to the marker for the final few pixels of playable gravity.
	var floor_y := (floorf(spawn.y / TILE_SIZE) + 1.0) * TILE_SIZE
	impact = Vector2(spawn.x, floor_y - HERO.get_height() * 0.5)
	z_index = 24
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	shaft.position = Vector2(spawn.x, origin.y)
	shaft.z_index = -12
	add_child(shaft)
	room = chamber
	room.position = shaft.position - Vector2(room.DIAL.x, SHAFT.HEIGHT + 1280)
	room.z_index = -8
	add_child(room)
	room.prepare_intro()
	room.clock.set_hands(10, 10, previous_second)
	for cog in room.cogs:
		sockets.append(cog.position)

	drive = room.clock.get_node("Movement/Drive")
	release = drive.global_position
	hero = release
	landing = DROP + ACCEL_TIME + (impact.y - release.y - ACCEL_DISTANCE) / TERMINAL
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	glow.width = 256
	glow.height = 256
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.52, 1.0])
	glow.gradient.colors = PackedColorArray([Color("#fff6c1"), Color("#ffb335a6"), Color("#fc81082b"), Color("#ff720000")])
	add_child(captions)
	_camera_move()


func _process(delta: float) -> void:
	if skipping:
		return
	var before := time
	time += delta
	if time >= landing + BOUNCE:
		_finish()
		return
	if before < BREAK - 0.04 and time >= BREAK - 0.04:
		_sound(SNAP, 0.97, 3.0)
	if before < WAKE + 0.48 and time >= WAKE + 0.48:
		_sound(PING, 0.85, 1.0)
	if before < DROP - 0.12 and time >= DROP - 0.12:
		_sound(FALL, 0.88, 1.0)
	if before < landing and time >= landing:
		_sound(CLICK, 0.72, -6.0)
	_clock_motion(delta)
	_fall()
	_camera_move()
	captions.animate(time, DROP, landing)
	queue_redraw()


func _clock_motion(delta: float) -> void:
	var age := time - BREAK
	if age < 0:
		var second := 35 + clampi(floori(time + 0.63), 0, 3)
		if second != previous_second:
			previous_second = second
			room.clock.set_hands(10, 10, second)
			_sound(TICK, 1.08 if second % 2 == 0 else 0.88, 0.0)
		for wheel in room.clock.get_node("Movement").get_children():
			wheel.rotation += delta * (-1.5 if wheel.name == &"Drive" else 1.5)
		return

	if room.running:
		room.running = false
		room.clock.set_hands(10, 10, 38)
		for cog in room.cogs:
			cog.rotation_speed = 0.0
	if age < 1.8:
		var remaining := roundi(room.cogs.size() * (1.0 - smoothstep(0.02, 0.52, age)))
		if room.clock.lit != remaining:
			room.clock.lit = remaining
		# The two banks let go outwards in a wave. Each gear follows its
		# own ballistic arc rather than sliding to a common destination.
		for i in room.cogs.size():
			var socket := sockets[i]
			var offset := socket.x - room.DIAL.x
			var t := maxf(0.0, age - (absf(offset) - 480) * 0.00052 - (i % 3) * 0.026)
			var speed := Vector2(signf(offset) * (130 + i * 181 % 540), -260 - i * 107 % 570)
			var cog := room.cogs[i]
			cog.position = socket + speed * t + Vector2.DOWN * 1170 * t * t
			cog.rotation += signf(offset) * delta * (4 + i % 9)
			cog.visible = cog.position.y < 1340
		while clinks < 8 and age >= 0.12 + clinks * 0.075 + clinks * clinks * 0.009:
			_sound(SNAP if clinks % 3 == 0 else TICK, 0.78 + (clinks * 7 % 11) * 0.11, -4.0 - clinks * 1.3)
			clinks += 1
	elif time >= WAKE and drive.visible:
		drive.hide()
		for cog in room.cogs:
			cog.hide()


func _fall() -> void:
	var t := maxf(0.0, time - DROP)
	var accelerating := minf(ACCEL_TIME, t)
	var distance := LAUNCH * accelerating + GRAVITY * 0.5 * accelerating * accelerating
	distance += TERMINAL * maxf(0.0, t - ACCEL_TIME)
	hero = release + Vector2((spawn.x - release.x) * smoothstep(0.0, 0.68, t), distance)
	# Pass through the hatch just to the right of T1's corner cobweb.
	hero.x += 64.0 * smoothstep(-1030, -180, hero.y) * (1.0 - smoothstep(165, spawn.y, hero.y))
	if time > landing:
		var bounce := (time - landing) / BOUNCE
		hero = impact.lerp(spawn, bounce) - Vector2.DOWN * (4 * 48 * bounce * (1.0 - bounce))


func _camera_move() -> void:
	var follow := smoothstep(DROP, DROP + 0.62, time)
	var reveal := smoothstep(landing - 1.26, landing + 0.18, time)
	var lens := 1.24 - 0.24 * smoothstep(0.0, BREAK, time)
	lens += 0.61 * smoothstep(DROP, DROP + 1.25, time) * (1.0 - smoothstep(landing - 1.24, landing - 0.13, time))
	camera.zoom = zoom * lens
	var half_view := get_viewport_rect().size * 0.5 / camera.zoom
	var center := room.position + Vector2(room.DIAL.x, 640 - (lens - 1.0) * 300)
	center = center.lerp(Vector2(spawn.x, hero.y), follow)
	var corner := center - half_view
	corner.x = lerpf(corner.x, origin.x, reveal)
	# Ease to the room's upper edge, never showing space under the floor.
	var left := origin.y - corner.y
	if left < 220.0:
		corner.y = origin.y - pow(maxf(0.0, left + 220.0), 2) / 880.0
	var shake := maxf(0.0, time - BREAK)
	corner += Vector2(sin(shake * 96), sin(shake * 72)) * 14 * exp(-6.0 * shake)
	camera.global_position = corner
	camera.force_update_scroll()


func _sound(stream: AudioStream, pitch: float, volume: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.bus = &"SFX"
	sound.stream = stream
	sound.pitch_scale = pitch
	sound.volume_db = volume
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func _input(event: InputEvent) -> void:
	if skipping or time < 0.25 or not event.is_pressed() or event.is_echo():
		return
	var click: bool = event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("pause") or event.is_action_pressed("return") or click:
		get_viewport().set_input_as_handled()
		skipping = true
		# The short blackout also consumes the confirmation press before T1 polls input.
		await captions.fade_out()
		_finish()


func _finish() -> void:
	set_process(false)
	set_process_input(false)
	camera.zoom = zoom
	camera.global_position = origin
	camera.force_update_scroll()
	hide()
	captions.hide()
	finished.emit()


func _draw() -> void:
	var age := time - BREAK
	var awake := time - WAKE
	if age >= 0.0:
		# Dim the mechanism after the flash. Leave the falling gear in the light.
		var dark := 0.46 * smoothstep(0.06, 1.15, age) * (1.0 - smoothstep(DROP, DROP + 1.0, time))
		draw_rect(Rect2(room.position, Vector2(1984, 1280)), Color(0.08, 0.025, 0.015, dark))
		draw_rect(Rect2(room.position, Vector2(1984, 1280)), Color(1.0, 0.83, 0.44, 0.45 * exp(-age * 13.0)))
		_burst(release, age, 62, 940.0)
		for i in range(0, sockets.size(), 4):
			_burst(room.position + sockets[i], age - (i % 3) * 0.07, 9, 405.0)
	if awake < 0:
		return

	_hatch()
	var power := smoothstep(0.0, 0.62, awake)
	var falling := smoothstep(0.0, 0.32, time - DROP)
	var pulse := (1.0 - falling) * (0.5 + 0.5 * sin(awake * 7 - 2))
	var shine := power * (1.0 - smoothstep(landing, landing + BOUNCE, time))
	var radius := 150.0 + 74.0 * pulse
	draw_texture_rect(glow, Rect2(hero - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, Color(Color.WHITE, shine))
	if time < DROP:
		_burst(hero, awake - 0.46, 26, 255.0)
	# Sparks shed upwards relative to the moving camera.
	if time > DROP and time < landing + 0.18:
		for i in 28:
			var u := fposmod((time - DROP) * 2.8 + i * 0.37, 1)
			var p := hero + Vector2(sin(i * 42.0) * (22 + 60 * u), -u * 355.0 * falling)
			draw_line(p, p + Vector2.DOWN * (3 + falling * 23), Color(1, 0.77, 0.26, (1 - u) * shine * falling), 2 + i % 3, true)
	var spin := smoothstep(0.0, 1.0, awake) * TAU
	spin += TAU * 4.0 * clampf((time - DROP) / (landing - DROP), 0.0, 1.0)
	var size := 1.0 + (0.24 + 0.08 * pulse) * power * (1.0 - falling)
	draw_set_transform(hero, spin, Vector2.ONE * size)
	draw_texture(HERO, -HERO.get_size() * 0.5, Color(1 + shine * 0.5, 1 + shine * 0.4, 1, 1))
	draw_set_transform(Vector2.ZERO)
	_burst(impact + Vector2.DOWN * 26, time - landing, 13, 210.0)


func _hatch() -> void:
	var y := hero.y - origin.y
	var open := smoothstep(-750, -150, y) * (1.0 - smoothstep(120, 470, y))
	if open <= 0.0:
		return
	var edge := 64.0 * open
	var top := Vector2(spawn.x + 64, origin.y - 66)
	draw_rect(Rect2(top - Vector2(edge, 0), Vector2(edge * 2, 130)), Color("#211008"))
	for side in [-1, 1]:
		var p := top + Vector2(edge * side, 0)
		draw_line(p, p + Vector2(0, 130), Color("#331909"), 14 * open, true)
		draw_line(p, p + Vector2(0, 130), Color("#b66c29"), 6 * open, true)
		draw_line(p, p + Vector2(0, 130), Color("#ffe395"), 2 * open, true)


func _burst(at: Vector2, age: float, count: int, speed: float) -> void:
	if age < 0 or age > 1.15:
		return
	for i in count:
		var life := 0.33 + fmod(0.137 * i, 0.8)
		if age >= life:
			continue
		var velocity := Vector2.UP.rotated(i * 2.39996) * speed * (0.25 + 0.75 * fmod(i * 0.437, 1))
		if at.y > spawn.y:
			velocity.y = -absf(velocity.y)
		var p := at + velocity * age + Vector2.DOWN * 385 * age * age
		var tint := Color("#ffb834") if i % 3 else Color("#fff9c9")
		tint.a = 1.0 - age / life
		draw_line(p, p - (velocity + Vector2.DOWN * 770 * age) * 0.024, tint, 2 + i % 4, true)
