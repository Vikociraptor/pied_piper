extends Animal3D

@export var drop_frequency := 0.0
@export var listen_time := 2.0

var _heard_frame := -1
var _heard_time := 0.0
var _dead := false

func _play_frequency_action(freq: float) -> void:
	if is_equal_approx(freq, drop_frequency):
		sprite.stop()
		_heard_frame = Engine.get_physics_frames()

func _physics_process(delta: float) -> void:
	super(delta)
	if _dead:
		return

	# Heard this frame or last: the radio is still on it.
	if Engine.get_physics_frames() - _heard_frame <= 1:
		_heard_time += delta
		if _heard_time >= listen_time:
			drop_metal()
			_die()
	else:
		_heard_time = 0.0
		if not sprite.is_playing():
			sprite.play("idle")  # back to normal once the radio stops

func _die() -> void:
	_dead = true
	sprite.stop()
	velocity = Vector3.ZERO
