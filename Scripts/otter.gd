extends Animal3D

enum Direction { NORTH, EAST, SOUTH, WEST }
enum Axis { Vertical, Horizontal }

@export var forward_direction := Direction.NORTH

@export var control_axis := Axis.Horizontal

@export var speed := 1.5

func _ready() -> void:
	super()
	sprite.flip_h = forward_direction == Direction.EAST

func _physics_process(delta: float) -> void:
	var forward = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][forward_direction]
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	super(delta)
