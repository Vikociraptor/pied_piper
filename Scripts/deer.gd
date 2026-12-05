extends Animal3D
## Steps one unit when the radio reaches it: forwards on frequency 0,
## backwards on frequency 1. Ported from the 2D deer (Scenes/2d/deer.gd).

enum Direction { NORTH, EAST, SOUTH, WEST }

@export var forward_direction := Direction.NORTH
## How far one step moves, in metres.
@export var move_amount := 1.0

# The radio calls _play_frequency_action every physics frame while it's held,
# so only the first frame of each hit counts as a step.
var _last_hit_frame := -2

func _play_frequency_action(freq: float) -> void:
	var frame := Engine.get_physics_frames()
	var new_hit := frame > _last_hit_frame + 1
	_last_hit_frame = frame
	if not new_hit:
		return

	match freq:
		0.0:
			global_position += _step(forward_direction)
		1.0:
			global_position -= _step(forward_direction)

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
