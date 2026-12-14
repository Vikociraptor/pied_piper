class_name OtterSpawner
extends Marker3D
## Sends out otters from here, one at a time: each time the latest one stops,
## or swims out of the area through an OtterSink, the next sets off. Stops once
## a stopped otter is sitting on this spot, and clears its otters once the
## player has walked away, so a jammed puzzle is fresh when they come back.
## Place it in the water, at the bank or stream end the otters swim away from.

const OTTER := preload("res://Scenes/Animals/otter_3d.tscn")
const OTTER_LAYER := 3

@export var forward_direction := Otter.Direction.EAST
## Seconds between an otter stopping and the next one setting off.
@export var spawn_delay := 0.5
## The first otter sets off once the player is this close to the otters' path,
## in metres, measured across the way they swim. Keeps a puzzle from being
## played out before the player gets there. Set it high to start straight away.
@export var wake_distance := 3.5

var _otters: Array[Otter] = []
# Bumped on each clear, so a spawn that was waiting from before it is dropped.
var _round := 0

var _awake := false
# A stopped otter is sitting on this spot, so no more can set off.
var _jammed := false

func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var near := _distance_across(player.global_position) <= wake_distance
	if not _awake and near:
		_awake = true
		_spawn_next(_round, 0.0)
	elif _jammed and not near:
		# Blocked solid, and the player has walked away: start fresh, ready
		# for when they come back.
		_clear()

## Sends every otter from this spawner away and waits for the player again.
func _clear() -> void:
	_round += 1
	for otter in _otters:
		if is_instance_valid(otter):
			otter.queue_free()
	_otters.clear()
	_jammed = false
	_awake = false

func _spawn_next(round_started: int, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	# Let freed otters leave the physics world before checking the spot.
	await get_tree().physics_frame
	if round_started != _round:
		return
	if _spot_taken():
		_jammed = true
		return
	var otter: Otter = OTTER.instantiate()
	otter.forward_direction = forward_direction
	# Steered across the way it swims.
	var swims_north_south := forward_direction == Otter.Direction.NORTH or forward_direction == Otter.Direction.SOUTH
	otter.control_axis = Otter.Axis.Horizontal if swims_north_south else Otter.Axis.Vertical
	get_parent().add_child(otter)
	otter.global_position = global_position
	otter.stopped.connect(func(_otter): _spawn_next(round_started, spawn_delay))
	# Swam out through a sink. (Clearing frees otters too, but the round check drops that.)
	otter.tree_exited.connect(func():
		if otter.is_moving and is_inside_tree():
			_spawn_next(round_started, spawn_delay))
	_otters.assign(_otters.filter(func(o): return is_instance_valid(o)))
	_otters.append(otter)

## True when an otter is already where the next one would appear.
func _spot_taken() -> bool:
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, 0.4, 0.45)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis(), global_position + Vector3.UP * 0.2)
	query.collision_mask = 1 << (OTTER_LAYER - 1)
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _distance_across(point: Vector3) -> float:
	var offset := point - global_position
	var swims_north_south := forward_direction == Otter.Direction.NORTH or forward_direction == Otter.Direction.SOUTH
	return absf(offset.x) if swims_north_south else absf(offset.z)
