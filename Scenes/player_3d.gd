extends CharacterBody3D

@export var max_speed: float = 3.0 # meters per second
@export var acceleration: float = 10.0
const friction: float = 8.0
var direction: String = "front"

@onready var sprite: AnimatedSprite3D = $AnimatedSprite3D

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("left", "right", "up", "down")

	if input:
		_update_direction(input)

	# Turn the 2D input into a direction on the ground (XZ), relative to the
	# camera, so "up" always walks away from the camera.
	var move_dir := _camera_relative(input)
	var target := move_dir * max_speed
	var lerp_weight := delta * (acceleration if input else friction)
	# Only the horizontal part is smoothed; y is left to gravity.
	velocity.x = lerpf(velocity.x, target.x, lerp_weight)
	velocity.z = lerpf(velocity.z, target.z, lerp_weight)

	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()

	_update_animation(input)

func _camera_relative(input: Vector2) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3(input.x, 0, input.y).normalized()
	var cam_basis := cam.global_basis
	var forward := Vector3(cam_basis.z.x, 0, cam_basis.z.z).normalized()
	var right := Vector3(cam_basis.x.x, 0, cam_basis.x.z).normalized()
	return (right * input.x + forward * input.y).normalized()

func _update_direction(input: Vector2) -> void:
	# Diagonals favour the side animation.
	if abs(input.x) >= abs(input.y):
		direction = "side"
		sprite.flip_h = input.x < 0
	elif input.y < 0:
		direction = "back"
	else:
		direction = "front"

func _update_animation(input: Vector2) -> void:
	var state := "walk" if input else "idle"
	sprite.play(state + "_" + direction)
