extends Area3D

class_name Door

@export var destination_area_tag: String
@export var destination_door_tag: String
@export var spawn_drection = "up"

@onready var spawn = $Spawn


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		body.set_physics_process(false)
		NavigationManager.go_to_area(destination_area_tag, destination_door_tag)
