class_name OtterSink
extends Area3D
## Where a stream leaves the area. Otters that swim into it are gone, and
## their spawner sends the next one.

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << (OtterSpawner.OTTER_LAYER - 1)
	body_entered.connect(func(body):
		if body is Otter:
			body.queue_free())
