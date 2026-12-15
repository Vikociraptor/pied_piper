extends Animal3D

enum Direction { NORTH, EAST, SOUTH, WEST }

@export var forward_direction := Direction.NORTH
## How far one step moves, in metres.
@export var move_amount := 0.5
## How quickly the deer slides to its target. Higher is snappier.
@export var lerp_speed := 2.0

## How close to the target, in metres, counts as arrived (back to idle).
const ARRIVED_DISTANCE := 0.02

# The radio calls _play_frequency_action every physics frame while it's held,
# so only the first frame of each hit counts as a step.
var _last_hit_frame := -2

## Where the deer is heading on the ground. Only x and z are used.
var _target_position: Vector3

## Set when the deer is part of an unblock_me puzzle. The grid then decides
## where it can step instead of the deer's own blocked check.
var grid: GridManager
## This deer's letter in the puzzle layout.
var grid_id := ""

func _ready() -> void:
	super()
	_target_position = global_position
	_face(forward_direction, false)

func _face(dir: Direction, moving := false) -> void:
	var anim := "walk_" if moving else "idle_"
	match dir:
		Direction.NORTH: anim += "up"
		Direction.SOUTH: anim += "down"
		_: anim += "side"
	sprite.play(anim)
	sprite.flip_h = dir == Direction.EAST
	var sideways := dir == Direction.EAST or dir == Direction.WEST
	$CollisionShape3D.rotation.y = PI / 2 if sideways else 0.0

func _play_frequency_action(freq: float) -> void:
	var frame := Engine.get_physics_frames()
	var new_hit := frame > _last_hit_frame + 1
	_last_hit_frame = frame
	if not new_hit:
		return

	if grid:
		match freq:
			1.0:
				grid.request_step(grid_id, 1)
			2.0:
				grid.request_step(grid_id, -1)
		return

	var step := Vector3.ZERO
	match freq:
		1.0:
			step = _step(forward_direction)
		2.0:
			step = -_step(forward_direction)
	if step != Vector3.ZERO and not _is_blocked(step):
		_target_position += step

func _physics_process(delta: float) -> void:
	# Frame-rate independent ease towards the target; y is left to gravity.
	var weight := 1.0 - exp(-lerp_speed * delta)
	global_position.x = lerpf(global_position.x, _target_position.x, weight)
	global_position.z = lerpf(global_position.z, _target_position.z, weight)
	super(delta)
	# Walk while still sliding towards the target, idle once there.
	var to_target := Vector2(_target_position.x - global_position.x, _target_position.z - global_position.z)
	_face(forward_direction, to_target.length() > ARRIVED_DISTANCE)

## Slide to a point on the ground, used by the puzzle grid.
func slide_to(point: Vector3) -> void:
	_target_position.x = point.x
	_target_position.z = point.z

func _is_blocked(step: Vector3) -> bool:
	# Check from where the deer is heading, so steps taken mid-slide chain correctly.
	var origin := Vector3(_target_position.x, global_position.y, _target_position.z) + Vector3.UP * 0.2
	var query := PhysicsRayQueryParameters3D.create(origin, origin + step * 1.5, collision_mask, [get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()

## One step in world space. North is -Z (away from the camera).
func _step(dir: Direction) -> Vector3:
	match dir:
		Direction.NORTH:
			return Vector3(0, 0, -move_amount)
		Direction.SOUTH:
			return Vector3(0, 0, move_amount)
		Direction.EAST:
			return Vector3(move_amount, 0, 0)
		Direction.WEST:
			return Vector3(-move_amount, 0, 0)
	return Vector3.ZERO
