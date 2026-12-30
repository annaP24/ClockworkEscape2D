extends Node2D
## Break the displayed wheel in its current pose. All pieces share the
## player's texture and material, including the gold completion reward.

signal finished

const DURATION := 0.48 # Same interval as the original 24 frames at 50 fps.
const SNAP := 0.045
const GRAVITY := 1050.0
const HALF := Vector2(32, 32)
const HUB := Vector2(-2, 1)

# Cuts meet between teeth. Two neighboring cuts and the corner between
# them (if any) describe one solid piece of the 64 px sprite.
const CUTS := [
	[HUB, Vector2(-5, -6), Vector2(-1, -11), Vector2(-9, -15), Vector2(-13, -32)],
	[HUB, Vector2(8, -4), Vector2(8, -9), Vector2(16, -8), Vector2(32, -13)],
	[HUB, Vector2(6, 6), Vector2(14, 3), Vector2(19, 9), Vector2(32, 13)],
	[HUB, Vector2(2, 10), Vector2(8, 12), Vector2(7, 18), Vector2(13, 32)],
	[HUB, Vector2(-9, 6), Vector2(-8, 12), Vector2(-13, 15), Vector2(-14, 32)],
	[HUB, Vector2(-10, -5), Vector2(-14, -1), Vector2(-21, -7), Vector2(-32, -12)],
]
const CORNERS := [Vector2(32, -32), null, Vector2(32, 32), null, Vector2(-32, 32), Vector2(-32, -32)]
const SPEED := [216.0, 330.0, 254.0, 298.0, 202.0, 272.0]
const SPIN := [-4.3, 10.1, -7.6, 8.4, -4.8, 6.5]
const FIRE := Color("#ff991f")
const HOT := Color("#fff9bd")

var pieces: Array[Polygon2D] = []
var edges: Array[PackedVector2Array] = []
var velocities := PackedVector2Array()
var probe := PhysicsRayQueryParameters2D.new()
var age := 0.0
var kick: Vector2
var gravity: Vector2


func play(gear: AnimatedSprite2D, velocity: Vector2) -> void:
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow
	# Trace the terrain without adding bodies that could activate switches.
	probe.collision_mask = 1 | 4
	probe.exclude = [(get_parent() as CollisionObject2D).get_rid()]
	global_transform = gear.global_transform
	z_index = 4 # Above the spike tips, behind the tiles.
	kick = (Vector2.UP * 187.0 + velocity.limit_length(380.0) * 0.15).rotated(-global_rotation)
	gravity = Vector2.DOWN.rotated(-global_rotation) * GRAVITY
	var face := gear.sprite_frames.get_frame_texture(gear.animation, gear.frame)
	for i in CUTS.size():
		var a: Array = CUTS[i]
		var b: Array = CUTS[(i + 1) % CUTS.size()]
		var points := PackedVector2Array(a)
		var edge := points.duplicate()
		edge[-1] = edge[-1].limit_length(24.0)
		edges.append(edge)
		if CORNERS[i] != null:
			points.append(CORNERS[i])
		for j in range(b.size() - 1, 0, -1):
			points.append(b[j])
		var pivot: Vector2 = (a[-1] + b[-1]) * 0.27
		var piece := Polygon2D.new()
		piece.texture = face
		piece.material = gear.material
		piece.self_modulate = gear.self_modulate
		piece.polygon = points
		piece.offset = -pivot
		piece.position = pivot
		piece.uv = Transform2D(0.0, HALF) * points
		piece.show_behind_parent = true
		add_child(piece)
		pieces.append(piece)
		velocities.append((pivot.normalized() * SPEED[i] + kick).rotated(global_rotation))
	gear.hide()


func _physics_process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		set_physics_process(false)
		hide()
		finished.emit()
		queue_free()
		return
	if age > SNAP:
		var step := minf(delta, age - SNAP)
		var space := get_world_2d().direct_space_state
		for i in pieces.size():
			var piece := pieces[i]
			var v := velocities[i]
			v += (Vector2.DOWN * GRAVITY - v * 1.25) * step
			var radius := 8.0 * piece.scale.x
			probe.from = piece.global_position
			probe.to = probe.from + v * step + v.normalized() * radius
			var hit := space.intersect_ray(probe)
			if not hit.is_empty() and v.dot(hit.normal) < 0:
				piece.global_position = hit.position + hit.normal * radius
				v = v.bounce(hit.normal) * 0.47
			else:
				piece.global_position += v * step
			velocities[i] = v
			piece.rotation += SPIN[i] * step
			var end := DURATION - 0.018 * (i % 3)
			piece.scale = Vector2.ONE * (1.0 - smoothstep(end - 0.22, end, age))
	queue_redraw()


func _draw() -> void:
	# A brief hot seam follows both broken edges as the brass separates.
	var heat := 1.0 - smoothstep(SNAP, 0.19, age)
	if heat > 0.0:
		for i in pieces.size():
			var piece := pieces[i]
			draw_set_transform_matrix(piece.transform.translated_local(piece.offset))
			for j in [i, (i + 1) % CUTS.size()]:
				draw_polyline(edges[j], Color(FIRE, heat * 0.74), 2.85, true)
				draw_polyline(edges[j], Color(HOT, heat), 1.4, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)

	# Short, staggered trails with the same downward pull as the metal.
	for i in 17:
		var t := age - 0.010 * (i % 5)
		var lifetime := 0.24 + 0.037 * (i % 6)
		if t < 0.0 or t >= lifetime:
			continue
		var direction := Vector2.from_angle(2.4 * i)
		var speed := 300.0 + 51.0 * (i % 5)
		var v := direction * speed + kick * 0.89
		var head := direction * 11.0 + v * t * (1.0 - 0.9 * t) + gravity * 0.5 * t * t
		var trail := (v * (1.0 - 1.8 * t) + gravity * t) * 0.022
		var glow := 1.0 - smoothstep(0.06, lifetime, t)
		draw_line(head - trail, head, Color(FIRE, glow), 2.5, true)
		draw_circle(head, 4.0 * glow, Color(FIRE, 0.32 * glow), true, -1, true)
		draw_circle(head, 1.9 * glow, Color(HOT, glow), true, -1, true)
