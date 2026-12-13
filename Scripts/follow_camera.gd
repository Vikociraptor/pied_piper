class_name FollowCamera
extends Camera3D

## The furthest the camera itself can go, as global X (left/right) and Z (top/bottom) positions.
@export var limit_left := -10000.0
@export var limit_right := 10000.0
@export var limit_top := -10000.0
@export var limit_bottom := 10000.0

var _target: Node3D
var _offset: Vector3

func _ready() -> void:
	_target = get_parent() as Node3D
	_offset = global_position - _target.global_position
	top_level = true
	_follow()

func _process(_delta: float) -> void:
	_follow()

func _follow() -> void:
	if _target == null:
		return
	var pos := _target.global_position + _offset
	pos.x = clampf(pos.x, limit_left, limit_right)
	pos.z = clampf(pos.z, limit_top, limit_bottom)
	global_position = pos
