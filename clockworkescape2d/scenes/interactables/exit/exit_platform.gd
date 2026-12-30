extends Node2D
## Board on solid footing. Once the exit commits, the deck and gear travel together.

@export var move_range := 3 * 64.0

const BOARDING_DELAY := 0.5
const MOVE_SPEED := 300.0
const ARRIVAL_DELAY := 0.3

@onready var sprite_arrow: Sprite2D = $SpriteArrow
@onready var platform: AnimatableBody2D = $Platform
@onready var boarding_spot: CollisionShape2D = $ExitArea/ExitAreaCollision
@onready var activation_timer: Timer = $ActivationTimer

var player: PlayerFsmCustomDataLayer
var departing := false


func _ready() -> void:
	var start := sprite_arrow.position
	var tween := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sprite_arrow, "position", start + Vector2.UP * 15.0, 1.5)
	tween.tween_property(sprite_arrow, "position", start, 1.5)


func _on_exit_area_body_entered(body: Node2D) -> void:
	if not departing and body is PlayerFsmCustomDataLayer:
		player = body


func _on_exit_area_body_exited(body: Node2D) -> void:
	if not departing and body == player:
		activation_timer.stop()
		player = null


func _can_board() -> bool:
	return is_instance_valid(player) and player.is_movable and not player.player_died_received \
		and player.is_on_floor() and player.velocity.y >= 0.0


func _physics_process(_delta: float) -> void:
	if departing or not player:
		return
	if not _can_board():
		activation_timer.stop()
	elif activation_timer.is_stopped():
		activation_timer.start(BOARDING_DELAY)


func _on_activation_timer_timeout() -> void:
	if departing or not _can_board():
		return
	departing = true
	sprite_arrow.hide()

	# The player can step off until this point. During the exit animation,
	# input, gravity and damage sensors must no longer move or hit the gear.
	player.velocity = Vector2.ZERO
	player.is_movable = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var center := boarding_spot.global_position
	var travel_time := move_range / MOVE_SPEED
	var ride := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	ride.tween_property(player, "global_position", center, player.global_position.distance_to(center) / MOVE_SPEED)
	ride.tween_property(platform, "position:y", -move_range, travel_time).as_relative()
	ride.parallel().tween_property(player, "global_position:y", -move_range, travel_time).as_relative()
	ride.tween_callback(player.turn_off_light)
	ride.tween_interval(ARRIVAL_DELAY)
	ride.tween_callback(EventBus.exit_animation_finished.emit)
