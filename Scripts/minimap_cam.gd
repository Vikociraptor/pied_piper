extends Camera3D
## Follows the player at whatever angle this camera is rotated to in the editor.

## How far back from the player the camera sits, along its view direction.
@export var distance := 50.0

var player: Player

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

func _physics_process(_delta: float) -> void:
	if player == null:
		return
	# Step back from the player along the camera's own facing, so the player
	# stays in the centre even when the camera is tilted.
	global_position = player.global_position + global_basis.z * distance
