class_name Otter

extends Animal3D

## Emitted once, when the otter stops for good and becomes a bridge piece.
signal stopped(otter: Otter)

enum Direction { NORTH, EAST, SOUTH, WEST }
enum Axis { Vertical, Horizontal }

@export var forward_direction := Direction.NORTH

@export var control_axis := Axis.Horizontal

@export var speed := 1.0

@export var freq_move_speed := 1.0

@export var is_moving := true

## How fast frequency 3 slows the otter, in speed units per second.
@export var slow_rate := 1.0
## How fast the otter gets back to full speed once frequency 3 stops. 0 keeps it slowed.
@export var recover_rate := 0.5

## Footprint the player can walk on once the otter has stopped, in metres:
## x across the way it swims, y along it. About the otter's own body (a touch
## wider, so one pressed against a bank reaches onto it), so you cross on the
## otters themselves; otters touching side by side or nose to tail
## join up into one path.
@export var bridge_size := Vector2(0.6, 0.5)

var _freq_direction := 0.0
var _slowing := false
var _current_speed := 0.0

func _ready() -> void:
	super()
	sprite.flip_h = forward_direction == Direction.EAST
	_current_speed = speed
	# The player shares the world layer with walls and rocks, but must never
	# block or shove an otter: walking over a stopped one would push it out of
	# the water.
	for player in get_tree().get_nodes_in_group("player"):
		add_collision_exception_with(player)

func _play_frequency_action(freq: float) -> void:
	match freq:
		1.0:
			_freq_direction = 1.0
		2.0:
			_freq_direction = -1.0
		3.0:
			_slowing = true

func _physics_process(delta: float) -> void:
	var forward = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][forward_direction]
	var move = Vector3.ZERO
	if is_moving:
		if _slowing:
			_current_speed = move_toward(_current_speed, 0.0, slow_rate * delta)
			# Slowed to a halt: the otter stays put for good, as a bridge piece.
			if _current_speed <= 0.0:
				_stop()
		else:
			_current_speed = move_toward(_current_speed, speed, recover_rate * delta)
	if is_moving:
		var axis = Vector3.RIGHT if control_axis == Axis.Horizontal else Vector3.FORWARD
		move = forward * _current_speed + axis * _freq_direction * freq_move_speed
	velocity.x = move.x
	velocity.z = move.z
	_freq_direction = 0.0
	_slowing = false
	super(delta)

	if is_moving:
		check_collisions(forward)

func check_collisions(forward: Vector3) -> void:
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var normal = collision.get_normal()
		if normal.dot(forward) < -0.7:
			_stop()
			return

func _stop() -> void:
	is_moving = false
	_become_bridge()
	stopped.emit(self)

## Adds the area the player can stand on. See Player's bridge section.
func _become_bridge() -> void:
	var area := Area3D.new()
	area.name = "Bridge"
	area.collision_layer = 0
	area.collision_mask = 1  # the player
	var box := BoxShape3D.new()
	var across_x := forward_direction == Direction.NORTH or forward_direction == Direction.SOUTH
	box.size = Vector3(bridge_size.x, 1.0, bridge_size.y) if across_x else Vector3(bridge_size.y, 1.0, bridge_size.x)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 0.5
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(func(body):
		if body is Player:
			body.enter_bridge(area))
	area.body_exited.connect(func(body):
		if body is Player:
			body.exit_bridge(area))
