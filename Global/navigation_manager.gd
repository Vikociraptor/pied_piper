extends Node

const area_0 = preload("res://Scenes/Stages/Area0.tscn")
const area_1 = preload("res://Scenes/Stages/Area1.tscn")
const area_2 = preload("res://Scenes/Stages/Area2.tscn")
const area_3 = preload("res://Scenes/Stages/WaterArea.tscn")

signal on_trigger_player_spawn

var spawn_door_tag

var fade = preload("res://Scenes/fade.tscn").instantiate()

func _ready() -> void:
	add_child(fade)

func go_to_area(area_tag, destination_tag):
	var scene_to_load
	
	match area_tag:
		"area_0":
			scene_to_load = area_0
		"area_1":
			scene_to_load = area_1
		"area_2":
			scene_to_load = area_2
		"area_3":
			scene_to_load = area_3
	
	if scene_to_load != null:
		spawn_door_tag = destination_tag
		await fade.fade(1.0, 0.5).finished
		get_tree().change_scene_to_packed(scene_to_load)

func trigger_player_spawn(position: Vector3, direction: String):
	on_trigger_player_spawn.emit(position, direction)
