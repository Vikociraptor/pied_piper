extends Node3D

func _ready() -> void:
	MusicManager.play_music()
	if NavigationManager.spawn_door_tag != null:
		_on_area_spawn(NavigationManager.spawn_door_tag)

func _on_area_spawn(destination_tag: String):
	var door_path = "Doors/Door_" + destination_tag
	var door = get_node(door_path) as Door
	NavigationManager.trigger_player_spawn(door.spawn.global_position, door.spawn_drection)
	NavigationManager.fade.fade(0.0, 0.5)
