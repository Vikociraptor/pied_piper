extends Animal3D

## Emitted after the warthog turns, with its new forward direction.
signal turned(new_direction: Direction)
## Emitted when frequency 4 hits. Whatever owns the warthog picks where the
## charge stops and calls charge_to.
signal charge_requested

enum Direction { NORTH, EAST, SOUTH, WEST }

@export var forward_direction := Direction.NORTH
## Size of the warthog's square footprint, in metres.
@export var move_amount := 1.0
## How long one 90 degree turn takes, in seconds.
@export var turn_time := 0.15
## How fast the warthog charges, in metres per second.
@export var charge_speed := 3.0

# The radio calls _play_frequency_action every physics frame while it's held,
# so only the first frame of each hit counts as a turn.
var _last_hit_frame := -2

## The yaw the warthog is turning towards. Never wrapped, so each turn
## animates the short way round.
var _target_yaw: float

var _turn_tween: Tween

var _charging := false

func _ready() -> void:
	super()
	var box := BoxShape3D.new()
	box.size = Vector3(move_amount * 0.9, 0.4, move_amount * 0.9)
	$CollisionShape3D.shape = box
	_target_yaw = _yaw_for(forward_direction)
	rotation.y = _target_yaw
	_update_sprite()

func _play_frequency_action(freq: float) -> void:
	var frame := Engine.get_physics_frames()
	var new_hit := frame > _last_hit_frame + 1
	_last_hit_frame = frame
	# A charging warthog won't turn or charge again until it stops.
	if not new_hit or _charging:
		return

	match freq:
		1.0:
			_turn(1)   # clockwise
		2.0:
			_turn(-1)  # anticlockwise
		4.0:
			charge_requested.emit()

## Runs in a straight line to target (a local position) at charge_speed.
func charge_to(target: Vector3) -> void:
	var distance := position.distance_to(target)
	if is_zero_approx(distance):
		return
	_charging = true
	var tween := create_tween()
	tween.tween_property(self, "position", target, distance / charge_speed)
	tween.finished.connect(func(): _charging = false)

## Turns 90 degrees: 1 is clockwise seen from above, -1 is anticlockwise.
func _turn(steps: int) -> void:
	forward_direction = posmod(forward_direction + steps, 4) as Direction
	# Positive yaw is anticlockwise seen from above, so clockwise subtracts.
	_target_yaw -= steps * PI / 2
	if _turn_tween:
		_turn_tween.kill()
	_turn_tween = create_tween()
	_turn_tween.tween_property(self, "rotation:y", _target_yaw, turn_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_update_sprite()
	turned.emit(forward_direction)

## The billboarded sprite ignores the body's rotation, so it only flips.
func _update_sprite() -> void:
	if forward_direction == Direction.EAST:
		sprite.flip_h = true
	elif forward_direction == Direction.WEST:
		sprite.flip_h = false

## Yaw that points the body's forward (-Z) at dir. North is -Z, away from the camera.
func _yaw_for(dir: Direction) -> float:
	return -dir * PI / 2
