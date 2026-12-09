class_name Otter

extends Animal3D

enum Direction { NORTH, EAST, SOUTH, WEST }
enum Axis { Vertical, Horizontal }

@export var forward_direction := Direction.NORTH

@export var control_axis := Axis.Horizontal

@export var speed := 1.5

@export var freq_move_speed := 1.0

@export var is_moving := true

var _freq_direction := 0.0

func _ready() -> void:
	super()
	sprite.flip_h = forward_direction == Direction.EAST

func _play_frequency_action(freq: float) -> void:
	match freq:
		0.0:
			_freq_direction = 1.0
		1.0:
			_freq_direction = -1.0

func _physics_process(delta: float) -> void:
	var forward = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][forward_direction]
	var move = Vector3.ZERO
	if is_moving:
		var axis = Vector3.RIGHT if control_axis == Axis.Horizontal else Vector3.FORWARD
		move = forward * speed + axis * _freq_direction * freq_move_speed
	velocity.x = move.x
	velocity.z = move.z
	_freq_direction = 0.0
	super(delta)

	if is_moving:
		check_collisions(forward)

func check_collisions(forward: Vector3) -> void:
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var normal = collision.get_normal()
		var other = collision.get_collider()
		if other is Otter and abs(normal.y) < 0.7 and normal.dot(forward) < 0.5:
			is_moving = false
			snap_next_to(other, normal)
			return
		elif normal.dot(forward) < -0.7:
			is_moving = false
			return

func snap_next_to(other: Otter, normal: Vector3) -> void:
	var side = Vector3(sign(normal.x), 0, 0) if abs(normal.x) > abs(normal.z) else Vector3(0, 0, sign(normal.z))
	var distance = (global_position - other.global_position).dot(side)
	global_position.x = other.global_position.x + side.x * distance
	global_position.z = other.global_position.z + side.z * distance
