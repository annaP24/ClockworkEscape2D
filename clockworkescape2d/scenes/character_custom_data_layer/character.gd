## Player character controller with FSM-based state management.
##
## DAMAGE FLOW (Bottom-to-Top):
##   1. Obstacle.Comp2dHitbox hits area → emits hit_something signal
##   2. Hurtbox.Comp2dHurtbox receives → calls take_damage()
##   3. Hurtbox emits hurt(damage_amount) signal
##   4. Character listens to hurt signal → calls FSM state for handling
##   5. FSM state can trigger death, knockback, or damage animation
##   6. On death: emit player_died → world.gd receives via EventBus
##
## This bottom-to-top flow keeps damage logic local while propagating
## death events globally via EventBus for UI/level management.

extends CharacterBody2D

class_name PlayerFsmCustomDataLayer

signal player_died

const GEAR_BREAK := preload("res://scenes/character_custom_data_layer/gear_break.gd")

var golden_trail: CPUParticles2D

@export var move_speed : float = 300.0
var debug_dash : bool = false
var debug_double_jump : bool = false
@export var debug_unlock_all_abilities : bool = false # testing only: ignored in release builds
@export var max_jump_count : int = 1
@export var jump_height : float = 192 # 3*64px
@export var jump_gravity : float = 2000.0
@export var fall_gravity : float = 3600.0
@export var jump_buffer_timeout : float = 0.3
@export var coyote_timeout : float = 0.1
@export var idle_fall_coyote_timeout : float = 0.5
@export var wall_coyote_timeout : float = 0.1
@export var gravity_coef : float = 5.0
@export var move_acc : float = 50.0
@export var move_dec : float = 100.0
@export var wall_jump_count_max : int = 1
@export var dash_enabled : bool = true
@export var dash_speed : float = 900.0
@export var dash_duration : float = 0.18
@export var dash_cooldown : float = 0.3

@onready var fsm: CompFsmNode = $FSM
@onready var animation_player_rotate: AnimationPlayer = $AnimationPlayer
@onready var jump_buffer_timer: Timer = $JumpBuffer
@onready var coyote_timer: Timer = $CoyoteTimer
@onready var wall_jump_coyote_timer: Timer = $WallJumpCoyoteTimer
@onready var grab_timer: Timer = $GrabTimer
@onready var squash_marker: Marker2D = $SquashMarker
@onready var gear_with_animation: AnimatedSprite2D = $SquashMarker/CharacterAnimated
@onready var shape_cast_2d: ShapeCast2D = $ShapeCast2D
@onready var sparks: GPUParticles2D = $Sparks
@onready var ray_cast_right: RayCast2D = $JumpRayCasts/RayCastRight
@onready var ray_cast_left: RayCast2D = $JumpRayCasts/RayCastLeft
@onready var point_light_2d: PointLight2D = $PointLight2D

enum animations {RUN_LEFT, RUN_RIGHT, JUMP, IDLE, DIE, SPAWN}

var gravity : float = 0.0
var jump_buffer : bool = false
var jump_count : int = 0
var can_wall_coyote_jump : bool = false
var is_movable : bool = false
var coil_push_active : bool = false
var coil_jump_pressed : bool = false
var jump_velocity : float = 0.0
var player_died_received : bool = false
var wall_jump_count : int
var can_grab : bool = true
var fall_velocity : float = 1200.0
var is_player_moving : bool = false
var last_wall_direction : WallSide = WallSide.NONE
var dash_available : bool = true # one dash per ground/wall contact
var dash_cooldown_left : float = 0.0
var facing_direction : float = 1.0

var wall_kick_acceleration = 500
var wall_kick_deceleration = 100
var wall_jump_y_speed_peak = 0 # y-speeed at witchh the wall jump will end and chage to fall state
var wall_jump_velocity = -800
var wall_jump_h_speed = 300
enum WallSide {LEFT = -1, RIGHT = 1, NONE = 0, DOWN = 2, UP = -2}

# TODO Spawn State und Die State hinzufügen

#--------------- DEBUG -------------------

func _unhandled_input(event):
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_O:
			debug_dash = not debug_dash
			apply_abilities()
			print("DEBUG dash: ", debug_dash)
		elif event.keycode == KEY_P:
			debug_double_jump = not debug_double_jump
			apply_abilities()
			print("DEBUG double jump: ", debug_double_jump)
	if OS.is_debug_build() and event.is_action_pressed("ui_debug_1"):
		CutSceneManager.start_cutscene(MidPointCutScene.Stage.FIRST)
	if OS.is_debug_build() and event.is_action_pressed("ui_debug_2"):
		CutSceneManager.start_cutscene(MidPointCutScene.Stage.SECOND)

func apply_abilities() -> void:
	var debug : bool = OS.is_debug_build()
	dash_enabled = (debug and (debug_unlock_all_abilities or debug_dash)) or GameSaveManager.has_ability(GameSaveManager.ABILITY_DASH)
	var double_jump : bool = (debug and (debug_unlock_all_abilities or debug_double_jump)) or GameSaveManager.has_ability(GameSaveManager.ABILITY_DOUBLE_JUMP)
	if double_jump:
		max_jump_count = 2
	else:
		max_jump_count = 1

func _on_ability_unlocked(ability: String) -> void:
	var previous_max_jump_count : int = max_jump_count
	apply_abilities()
	if ability == GameSaveManager.ABILITY_DOUBLE_JUMP and max_jump_count > previous_max_jump_count:
		jump_count = maxi(jump_count, 0) + max_jump_count - previous_max_jump_count

func _ready() -> void:
	is_movable = true
	apply_abilities()
	EventBus.ability_unlocked.connect(_on_ability_unlocked)
	jump_count = max_jump_count
	player_died_received = false
	wall_jump_count = wall_jump_count_max
	update_animation(animations.SPAWN)		#TODO Ins den spawn state schieben
	jump_velocity = -(sqrt(2 * jump_gravity * jump_height))
	wall_jump_velocity = jump_velocity
	if GameSaveManager.is_scene_seen(GameSaveManager.MASTERY_TAG):
		gear_with_animation.material = preload("res://scenes/character_custom_data_layer/golden_gear.tres")
		golden_trail = preload("res://scenes/character_custom_data_layer/golden_trail.tscn").instantiate()
		add_child(golden_trail)
		fsm.fsm_state_changed.connect(_on_golden_state)
	fsm.start()

func _on_golden_state(state: String) -> void:
	if state in ["jumpstate", "dashstate"]:
		golden_trail.get_node("Burst").restart()

func _process(delta: float) -> void:
	if golden_trail:
		golden_trail.emitting = not player_died_received and velocity.length_squared() > 900.0
	if player_died_received:
		return
	dash_cooldown_left = max(dash_cooldown_left - delta, 0.0)
	# Debug.print_value("State: ", fsm.current_state)
	# ruecksetzen wenn keine berüehrung mehr vorhanden
	if not get_can_grab() and get_collision_points().size() == 0:
		set_can_grab(true)
	check_is_on_wall()
	point_light_2d.energy = lerp(point_light_2d.energy, randf_range(1.2, 1.8), 0.1)

func apply_gravity(new_gravity : float, delta : float):
	velocity.y += new_gravity * delta
	velocity.y = min(velocity.y, fall_velocity)

func can_start_dash() -> bool:
	return dash_enabled and dash_available and dash_cooldown_left <= 0.0 and is_movable

func reset_ground_moves() -> void:
	coyote_timer.stop()
	jump_count = max_jump_count
	wall_jump_count = wall_jump_count_max
	reset_dash()

func reset_dash():
	dash_available = true

func move_player_x(directionX : float, acc : float = move_acc, dec : float = move_dec):
	if directionX != 0:
		facing_direction = sign(directionX)
		velocity.x = move_toward(velocity.x, move_speed * directionX, acc)  #speed * directionX
	else:
		velocity.x = move_toward(velocity.x, 0, dec)

func move_player_y(directionY : float,  speed : float = move_speed):
	velocity.y = speed * directionY

func move_player_position(move_delta):
	global_position += move_delta

func update_animation(new_animation : animations):
	match new_animation:
		animations.RUN_LEFT:
			animation_player_rotate.play("rotate_left")
		animations.RUN_RIGHT:
			animation_player_rotate.play("rotate_right")
		animations.IDLE:
			animation_player_rotate.stop()
		animations.DIE:
			animation_player_rotate.stop(true)
			var fragments := GEAR_BREAK.new()
			add_child(fragments)
			fragments.finished.connect(_on_die_animation_finished, CONNECT_ONE_SHOT)
			fragments.play(gear_with_animation, velocity)
			create_tween().tween_property(point_light_2d, "energy", 0.0, 0.29)
		animations.SPAWN:
			is_movable = true

func normalize_movement(direction : float) -> float:
	if direction < 0.0:
		return -1.0
	elif direction > 0.0:
		return 1.0
	else:
		return 0.0

func check_is_on_wall():
	if is_on_wall():
		wall_jump_coyote_timer.start(wall_coyote_timeout)
		can_wall_coyote_jump = true

func turn_off_light():
	point_light_2d.enabled = false
func turn_on_light():
	point_light_2d.enabled = true
#------------------------RayCast management -----------------------------
func get_walkable_wall_side() -> WallSide:
	if not shape_cast_2d.is_colliding():
		return WallSide.NONE

	# Prefer the surface touching the wheel over the wider grab sensor.
	var on_plain_floor := false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var tiles := hit.get_collider() as TileMapLayer
		if not tiles:
			continue
		var normal := hit.get_normal()
		# Sample inside the tile so a point on the edge resolves to the solid cell.
		var pos := tiles.to_local(hit.get_position() - normal * 4.0)
		var tile := tiles.get_cell_tile_data(tiles.local_to_map(pos))
		if not tile:
			continue
		if tile.get_custom_data("tile_id") == "walkable":
			return get_wall_side_from_normal(normal)
		if normal.is_equal_approx(Vector2.UP):
			on_plain_floor = true

	for i in shape_cast_2d.get_collision_count():
		if shape_cast_2d.get_collider(i) is TileMapLayer:
			var side := get_wall_side_from_normal(shape_cast_2d.get_collision_normal(i))
			# The sensor can still reach the last tooth behind us. Ignore
			# that floor contact while keeping nearby walls climbable.
			if on_plain_floor and side == WallSide.DOWN:
				continue
			return side
	return WallSide.NONE


func get_wall_direction():
	if ray_cast_right.is_colliding():
		last_wall_direction = WallSide.RIGHT
	elif ray_cast_left.is_colliding():
		last_wall_direction = WallSide.LEFT
	else:
		last_wall_direction = WallSide.NONE

func set_can_grab(grab : bool):
	# rücksetzen des states nach einer gewissen zeit
	can_grab = grab

func get_can_grab() -> bool:
	return can_grab

func get_collision_points() -> Array:
	var collision_points : Array = []
	for point_number in range(shape_cast_2d.get_collision_count()):
		var point = shape_cast_2d.get_collision_point(point_number)
		collision_points.append(point)
	return collision_points

func get_movable_wall_side() -> WallSide:
	for collision_point in range(shape_cast_2d.get_collision_count()):
		var collider = shape_cast_2d.get_collider(collision_point)
		if collider is PlatformDetectionArea:
			# Get collision normal from ShapeCast
			var normal = shape_cast_2d.get_collision_normal(collision_point)
			return get_wall_side_from_normal(normal)
	return WallSide.NONE

func get_movable_wall_collider():
	for collision_point in range(shape_cast_2d.get_collision_count()):
		var collider = shape_cast_2d.get_collider(collision_point)
		if collider is PlatformDetectionArea:
			return collider

func get_wall_side_from_normal(normal) -> WallSide:
	# If normal.x is positive, wall is on the left
	# If normal.x is negative, wall is on the right
	# If normal.y is positive, wall is on the up
	# If normal.y is negative, wall is on the down
	if abs(normal.x) > abs(normal.y):
		if abs(normal.x) > 0.1:
			if normal.x > 0.1:
				return WallSide.LEFT
			elif normal.x < -0.1:
				return WallSide.RIGHT
	else:
		if abs(normal.y) > 0.1:
			if normal.y > 0.1:
				return WallSide.UP
			elif normal.y < -0.1:
				return WallSide.DOWN
	return WallSide.NONE
# -------------------- Timers -------------------------------------------------
func _on_jump_buffer_timeout() -> void:
	jump_buffer = false

func _on_coyote_timer_timeout() -> void:
	# Running off a ledge spends the ground jump once the grace period ends.
	# Jumping, landing or grabbing a wall cancels this timer first.
	jump_count = mini(jump_count, max_jump_count - 1)

func _on_wall_jump_coyote_timer_timeout() -> void:
	can_wall_coyote_jump = false

# -------------------- On Signal Received -------------------------------------
func _on_comp_2d_hurtbox_hurt(_damage: Variant) -> void:
	_die()


func _on_hurt_detection_area_body_entered(_body: Node2D) -> void:
	_die()


func _die() -> void:
	# Adjacent hazards can reach both damage sensors in one physics step.
	if player_died_received:
		return
	is_movable = false
	player_died_received = true
	fsm.change_state(fsm.current_state, "DieState")


func _on_die_animation_finished() -> void:
	if player_died_received:
		#If root node's name is not "Game" then we are in debug mode and need restarting
		if get_tree().current_scene.name != "Game":
			get_tree().reload_current_scene()
		else:
			player_died.emit()
