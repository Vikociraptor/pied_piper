extends Animal3D

enum Direction { NORTH, EAST, SOUTH, WEST }

@export var forward_direction := Direction.NORTH
## How far one step moves, in metres.
@export var move_amount := 1.0
## How quickly the warthog slides to its target. Higher is snappier.
@export var lerp_speed := 10.0

# The radio calls _play_frequency_action every physics frame while it's held,
# so only the first frame of each hit counts as a step.
var _last_hit_frame := -2

## Where the warthog is heading on the ground. Only x and z are used.
var _target_position: Vector3

func _ready() -> void:
	super()
	_target_position = global_position
	var box := BoxShape3D.new()
	box.size = Vector3(move_amount * 0.9, 0.4, move_amount * 1.8)
	$CollisionShape3D.shape = box
	if forward_direction == Direction.EAST or forward_direction == Direction.WEST:
		$CollisionShape3D.rotation.y = PI / 2
	sprite.flip_h = forward_direction == Direction.EAST

func _play_frequency_action(freq: float) -> void:
	var frame := Engine.get_physics_frames()
	var new_hit := frame > _last_hit_frame + 1
	_last_hit_frame = frame
	if not new_hit:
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

func _is_blocked(step: Vector3) -> bool:
	# Check from where the warthog is heading, so steps taken mid-slide chain correctly.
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
