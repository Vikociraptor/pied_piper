extends animal2D

enum direction {
	NORTH,
	EAST,
	SOUTH,
	WEST
}

@export var forward_direction = direction.NORTH

@export var move_amount := 40.0

func _play_frequency_action(freq: float) -> void:
	match freq:
		0.0:
			global_position = direction_new_position(forward_direction)
		1.0:
			match forward_direction:
				direction.NORTH:
					global_position = direction_new_position(direction.SOUTH)
				direction.SOUTH:
					global_position = direction_new_position(direction.NORTH)
				direction.EAST:
					global_position = direction_new_position(direction.WEST)
				direction.WEST:
					global_position = direction_new_position(direction.EAST)


# This should find the target position based on the moving direction
func direction_new_position(dir: direction) -> Vector2:
	match dir:
		direction.NORTH:
			return global_position + Vector2(0, -move_amount)
		direction.SOUTH:
			return global_position + Vector2(0, move_amount)
		direction.EAST:
			return global_position + Vector2(move_amount, 0)
		direction.WEST:
			return global_position + Vector2(-move_amount, 0)
	return Vector2(0, 0)
