extends Animal3D

@export var drop_frequency := 0.0
@export var listen_time := 2.0

var _heard_frame := -1
var _heard_time := 0.0
var _dead := false

func _play_frequency_action(freq: float) -> void:
	if _dead:
		return  # already exploding; don't freeze the animation
	if is_equal_approx(freq, drop_frequency):
		sprite.stop()
		_heard_frame = Engine.get_physics_frames()

func _physics_process(delta: float) -> void:
	if _dead:
		return  # stays put while the explosion plays
	super(delta)

	# Heard this frame or last: the radio is still on it.
	if Engine.get_physics_frames() - _heard_frame <= 1:
		_heard_time += delta
		if _heard_time >= listen_time:
			_explode()
	else:
		_heard_time = 0.0
		if not sprite.is_playing():
			sprite.play("idle")  # back to normal once the radio stops

## Plays the explosion, then drops the metal and removes the frog.
func _explode() -> void:
	_dead = true
	velocity = Vector3.ZERO
	$CollisionShape3D.set_deferred("disabled", true)  # nothing bumps into it while it explodes
	if sprite.sprite_frames.has_animation("explosion"):
		sprite.speed_scale = 1.0  # undo the random idle speed
		sprite.play("explosion")
		await sprite.animation_finished
	drop_metal()
	queue_free()
