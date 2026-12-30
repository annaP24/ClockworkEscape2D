extends StaticBody2D
## A solid warning phase followed by falling brass pieces, cooldown and reassembly.
## The two existing timeout names keep the overrides in older levels intact.

@export_group("Break timing")
## Time from landing until the warning starts. The impact is immediate.
@export_range(0, 10, 0.01, "or_greater", "suffix:s") var timeout_start_dissolve := 0.30
## Last safe interval. The platform is solid until this countdown finishes.
@export_range(0, 10, 0.01, "or_greater", "suffix:s") var warning_duration := 1.73
## How long the broken pieces fall, starting on the tick collision turns off.
@export_range(0.01, 5, 0.01, "or_greater", "suffix:s") var break_duration := 0.32
## Cooldown between the last fragments disappearing and the return.
@export_range(0, 30, 0.01, "or_greater", "suffix:s") var timeout_appear := 0.30
## How long the pieces take to return. The final lock restores collision.
@export_range(0.01, 5, 0.01, "or_greater", "suffix:s") var rebuild_duration := 0.55

@export_group("Effects")
@export_range(0, 2, 0.05) var shake_strength := 1.0
@export var sparks_enabled := true

enum Phase { IDLE, IMPACT, WARNING, FALL, COOLDOWN, REBUILD }
var phase := Phase.IDLE
var elapsed := 0.0
var landing_x := 0.0
@onready var plate: Sprite2D = $Sprite2D
@onready var solid: CollisionShape2D = $CollisionShape2D
@onready var detector: Area2D = $DetectionArea

func _ready() -> void:
	set_physics_process(false)

func _on_detection_area_body_entered(body: Node2D) -> void:
	if phase != Phase.IDLE or !body.is_in_group("player"):
		return
	var contact := to_local(body.global_position)
	if contact.y > -30.0 or (body is CharacterBody2D and body.velocity.y < -1.0):
		return
	landing_x = clampf(contact.x, -58.0, 58.0)
	phase = Phase.IMPACT
	elapsed = 0.0
	set_physics_process(true)
	queue_redraw()

func _duration() -> float:
	match phase:
		Phase.IMPACT: return timeout_start_dissolve
		Phase.WARNING: return warning_duration
		Phase.FALL: return maxf(0.01, break_duration)
		Phase.COOLDOWN: return timeout_appear
		Phase.REBUILD: return maxf(0.01, rebuild_duration)
	return 0.0

func _physics_process(delta: float) -> void:
	elapsed += delta
	# Carry surplus time through transitions, including zero delay / cooldown.
	while phase != Phase.IDLE and elapsed >= _duration():
		if phase == Phase.REBUILD and _player_in_gap():
			elapsed = _duration()
			break
		elapsed -= _duration()
		match phase:
			Phase.IMPACT:
				phase = Phase.WARNING
			Phase.WARNING:
				phase = Phase.FALL
				AudioManager.play_sfx("fracture", 0.06)
				solid.disabled = true
				plate.hide()
			Phase.FALL:
				phase = Phase.COOLDOWN
			Phase.COOLDOWN:
				phase = Phase.REBUILD
			Phase.REBUILD:
				phase = Phase.IDLE
				elapsed = 0.0
				plate.position = Vector2.ZERO
				plate.show()
				solid.disabled = false
				set_physics_process(false)
				# A player can land in the detector in the exact frame of return.
				for body in detector.get_overlapping_bodies():
					_on_detection_area_body_entered(body)
					if phase != Phase.IDLE: break
				break
	if phase == Phase.IMPACT or phase == Phase.WARNING:
		var age := elapsed if phase == Phase.IMPACT else timeout_start_dissolve + elapsed
		var strength := _progress() if phase == Phase.WARNING else 0.0
		var tap := sin(minf(age * 20.0, PI)) * 3.2 * shake_strength
		var rattle := strength * strength * shake_strength
		plate.position = Vector2(sin(age*63.0)*1.8*rattle, tap + cos(age*78.0)*2.1*rattle)
	queue_redraw()

func _player_in_gap() -> bool:
	# Leave the pieces parted if a player is crossing through the missing platform.
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = solid.shape
	query.transform = solid.global_transform
	query.collision_mask = 1 << 4
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider.is_in_group("player"):
			return true
	return false

func _progress() -> float:
	return clampf(elapsed / maxf(0.0001, _duration()), 0.0, 1.0)

# Share every fracture edge between its two fragments. Coordinates match the 128x64 plate.
const HALF := Vector2(64, 32)
const LEFT := [Vector2(0,15), Vector2(12,17), Vector2(25,23), Vector2(33,24),
	Vector2(36,27), Vector2(44,28), Vector2(51,33)]
const VALLEY := [Vector2(55,38), Vector2(65,43), Vector2(70,51)]
const RISE := [Vector2(72,42), Vector2(79,36), Vector2(86,31), Vector2(98,29)]
const TIP := [Vector2(101,18), Vector2(114,0)]
const RIGHT := [Vector2(106,37), Vector2(114,45), Vector2(128,50)]
const TOP := [Vector2(45,20), Vector2(49,13), Vector2(44,9), Vector2(46,0)]
const BASE := [Vector2(75,56), Vector2(73,64)]

class Shard:
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var pivot := Vector2.ZERO
	var impulse: Vector2
	var spin: float
	func _init(path: Array, velocity: Vector2, angle: float) -> void:
		impulse = velocity
		spin = angle
		for point: Vector2 in path: pivot += point
		pivot /= path.size()
		for point: Vector2 in path:
			points.append(point - pivot)
			uv.append(point / Vector2(128,64))

var pieces: Array[Shard] = []

func _make_fragments() -> void:
	var top_reverse := TOP.duplicate()
	top_reverse.reverse()
	var tip_reverse := TIP.duplicate()
	tip_reverse.reverse()
	var rise_reverse := RISE.duplicate()
	rise_reverse.reverse()
	pieces = [
		Shard.new([Vector2.ZERO] + LEFT + TOP, Vector2(-49,-54), -1.25),
		Shard.new(top_reverse + [LEFT[-1]] + VALLEY + RISE + TIP, Vector2(14,-80), 0.82),
		Shard.new(tip_reverse + [RISE[-1]] + RIGHT + [Vector2(128,0)], Vector2(53,-39), 1.47),
		Shard.new(LEFT + VALLEY + BASE + [Vector2(0,64)], Vector2(-27,4), 0.71),
		Shard.new(rise_reverse + [VALLEY[-1]] + BASE + [Vector2(128,64)] + [RIGHT[-1], RIGHT[1], RIGHT[0]], Vector2(34,-12), -1.09),
	]

func _draw() -> void:
	var t := _progress()
	match phase:
		Phase.IMPACT, Phase.WARNING:
			var age := elapsed if phase == Phase.IMPACT else timeout_start_dissolve + elapsed
			draw_set_transform(plate.position - HALF)
			_sparks(Vector2(64+landing_x, 1), age/0.24, 6, 0.7)
			if phase == Phase.WARNING:
				_warning(t)
		Phase.FALL, Phase.REBUILD:
			if pieces.is_empty(): _make_fragments()
			var returning := phase == Phase.REBUILD
			for piece in pieces: _draw_piece(piece, t, returning)
			draw_set_transform(Vector2.ZERO)
			if returning:
				_sparks(Vector2(0,0), (t-0.7)/0.3, 8, 0.65)
			else:
				_sparks(Vector2(6,15), t, 14, 1.4)
				_sparks(Vector2(34,-4), t, 7, 0.85)

func _warning(t: float) -> void:
	# Accelerating, warm pulses travel along the painted seam.
	var pulse := 0.5 - 0.5*cos(TAU*(t + 2.5*t*t))
	var hot := 0.28 + 0.50*t + 0.22*pulse
	var crack := PackedVector2Array(LEFT + VALLEY + RISE + TIP)
	_glow(crack, hot)
	_glow(PackedVector2Array([RISE[-1]] + RIGHT), hot*smoothstep(0.18,0.45,t))
	_glow(PackedVector2Array([LEFT[-1]] + TOP), smoothstep(0.60,0.94,t))
	_glow(PackedVector2Array([VALLEY[-1]] + BASE), smoothstep(0.72,0.95,t))
	draw_line(Vector2(3,3), Vector2(125,3), Color(1.0,0.92,0.57,hot*pulse), 2.5, true)
	_sparks(LEFT[-1], (t-0.36)/0.18, 5, 0.62)
	_sparks(RISE[-1], (t-0.68)/0.16, 5, 0.72)
	_sparks(VALLEY[-1], (t-0.87)/0.13, 7, 0.85)

func _glow(path: PackedVector2Array, power: float) -> void:
	if power <= 0.0: return
	draw_polyline(path, Color(1.0,0.54,0.07,0.32*power), 9.0, true)
	draw_polyline(path, Color(1.0,0.80,0.30,0.86*power), 4.5, true)
	draw_polyline(path, Color(1.0,1.0,0.85,power), 2.2, true)

func _draw_piece(piece: Shard, t: float, returning: bool) -> void:
	var travel := piece.impulse*t + Vector2(0,145*t*t)
	var turn := piece.spin*t
	var alpha := 1.0 - smoothstep(0.45,0.97,t)
	if returning:
		var left := 1.0 - smoothstep(0.02,1.0,t)
		var gap := 0.12 + 0.88*left
		travel = Vector2(piece.impulse.x*gap, (piece.impulse.y+35)*gap + 30.0*left)
		turn = piece.spin*gap*0.68
		alpha = 0.76*smoothstep(0.0,0.55,t)
	draw_set_transform(piece.pivot - HALF + travel, turn)
	draw_colored_polygon(piece.points, Color(1,1,1,alpha), piece.uv, plate.texture)
	var edge := Color(1,0.81,0.38, alpha*(t*t if returning else 1.0-t))
	draw_polyline(piece.points, edge, 1.8, true)

func _sparks(at: Vector2, t: float, count: int, size: float) -> void:
	if !sparks_enabled or t <= 0.0 or t >= 1.0: return
	for i in count:
		var angle := -PI + 0.19 + fmod(1.71*i, PI-0.38)
		var speed := 32.0 + fmod(i*23.0, 51.0)
		var velocity := Vector2.from_angle(angle)*speed
		var pos := at + (velocity*t + Vector2(0,58*t*t))*size
		var tail := pos - (velocity+Vector2(0,116*t)).normalized()*size*(6.5-4*t)
		draw_line(tail, pos, Color(1,0.63,0.15,1-t*t), 2.4, true)
		draw_circle(pos, 1.4, Color(1,1,0.81,1-t*t))
