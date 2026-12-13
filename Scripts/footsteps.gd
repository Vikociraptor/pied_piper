class_name Footsteps
extends AudioStreamPlayer3D

## Metres walked per step
@export var stride := 0.8

## Slower than this (metres per second) counts as standing still.
const MIN_SPEED := 0.05

@onready var _body: CharacterBody3D = get_parent()
@onready var _last_position: Vector3 = _body.global_position
# Starts half a stride in, so the first step comes soon after setting off.
@onready var _walked := stride / 2.0

func _physics_process(delta: float) -> void:
	var move := _body.global_position - _last_position
	_last_position = _body.global_position
	move.y = 0.0
	var distance := move.length()

	if distance < MIN_SPEED * delta or distance > stride or not _body.is_on_floor():
		_walked = stride / 2.0
		return

	_walked += distance
	if _walked >= stride:
		_walked -= stride
		play()
