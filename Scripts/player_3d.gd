extends CharacterBody3D

class_name Player

@export var max_speed: float = 2.0 # meters per second
@export var acceleration: float = 5.0
const friction: float = 8.0
var direction: String = "front"

@onready var sprite: AnimatedSprite3D = $AnimatedSprite3D

const radio_texture = preload("res://assets/temp/Items/hand_radio.png")
const magnifying_glass_texture = preload("res://assets/temp/Items/magnifying_glass.png")
@onready var onhand_sprite: Sprite3D = $OnHandSprite

enum Item { GLASS, RADIO }
var equipped: Item = Item.RADIO

## Emitted whenever the held item changes
signal equipped_changed(item: Item)
signal mag_equipped(bool)

@export var selectedFrequency := 0.0
## How far the magnifying glass reaches, in metres. The radio reaches every animal on screen.
@export var frequencyDistance := 2.0
@export var cone_angle_deg := 60.0

@onready var detection_area: Area3D = $DetectionArea
@onready var circle: CollisionShape3D = $DetectionArea/CircleRadius

var _highlighted: Array[Animal3D] = []

const WATER_LAYER := 4
## Bridge areas of the stopped otters the player is standing on.
var _bridges: Array = []
## Where the player goes back to after stepping off a bridge into the water.
var _last_safe_position: Vector3
var _hand_x: float

func _ready() -> void:
	NavigationManager.on_trigger_player_spawn.connect(_on_spawn)
	add_to_group("player")  # how pickups recognise the player
	(circle.shape as CylinderShape3D).radius = frequencyDistance
	_hand_x = onhand_sprite.position.x
	equip(equipped)
	_last_safe_position = global_position

func _on_spawn(position: Vector3, direction: String):
	global_position = position
	sprite.play("walk_" + direction)

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("left", "right", "up", "down")

	if input:
		_update_direction(input)

	var move_dir := _camera_relative(input)
	var target := move_dir * max_speed
	var lerp_weight := delta * (acceleration if input else friction)
	velocity.x = lerpf(velocity.x, target.x, lerp_weight)
	velocity.z = lerpf(velocity.z, target.z, lerp_weight)

	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()
	_update_bridges()

	if _is_using_radio():
		_play_frequency()

	if _is_using_mag_glass():
		for body in _check_cone():
			if body is Animal3D and body.journal_entry:
				Journal.unlock(body.journal_entry.id)

	_update_highlights()
	_update_animation(input)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("equip_radio"):
		equip(Item.RADIO)
		mag_equipped.emit(false)
	elif event.is_action_pressed("equip_glass"):
		equip(Item.GLASS)
		mag_equipped.emit(true)

func equip(item: Item) -> void:
	equipped = item
	onhand_sprite.texture = radio_texture if item == Item.RADIO else magnifying_glass_texture
	equipped_changed.emit(item)

## True while the radio is in hand and the shoot button is held.
func _is_using_radio() -> bool:
	return equipped == Item.RADIO and (Input.is_action_pressed("frequency_1") or Input.is_action_pressed("frequency_2") or Input.is_action_pressed("frequency_3") or Input.is_action_pressed("frequency_4"))

## True while the magnifying glass is in hand and the shoot button is held.
func _is_using_mag_glass() -> bool:
	return equipped == Item.GLASS and Input.is_action_pressed("shoot")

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
	# Keep the held item on the same side as the player's hand.
	onhand_sprite.position.x = -_hand_x if sprite.flip_h else _hand_x
	onhand_sprite.flip_h = sprite.flip_h

func _update_animation(input: Vector2) -> void:
	var state := "walk" if input else "idle"
	sprite.play(state + "_" + direction)

# --- Aiming -------------------------------------------------------------

## Where the mouse points on the ground, at the player's height.
func _mouse_ground_point() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return global_position
	var mouse := get_viewport().get_mouse_position()
	var plane := Plane(Vector3.UP, global_position.y)
	var hit = plane.intersects_ray(cam.project_ray_origin(mouse), cam.project_ray_normal(mouse))
	return hit if hit != null else global_position

## Aim direction on the ground, as a 2D vector of (x, z).
func _aim() -> Vector2:
	var to_mouse := _mouse_ground_point() - global_position
	return Vector2(to_mouse.x, to_mouse.z).normalized()

func _check_cone() -> Array[Node3D]:
	var aim := _aim()
	var half_angle := deg_to_rad(cone_angle_deg) / 2.0
	var hits: Array[Node3D] = []

	for body in detection_area.get_overlapping_bodies():
		if body == self:
			continue
		var to_body := body.global_position - global_position
		if absf(aim.angle_to(Vector2(to_body.x, to_body.z))) <= half_angle:
			hits.append(body)

	return hits

# --- Radio ----------------------------------------------------------------

func _play_frequency() -> void:
	if Input.is_action_just_pressed("frequency_1"):
		selectedFrequency = 1
	if Input.is_action_just_pressed("frequency_2"):
		selectedFrequency = 2
	if Input.is_action_just_pressed("frequency_3"):
		selectedFrequency = 3
	if Input.is_action_just_pressed("frequency_4"):
		selectedFrequency = 4

	# print(selectedFrequency)

	for animal in _animals_on_screen():
		animal._play_frequency_action(selectedFrequency)

## Every animal whose position is inside the camera's view.
func _animals_on_screen() -> Array[Animal3D]:
	var cam := get_viewport().get_camera_3d()
	var hits: Array[Animal3D] = []
	if cam == null:
		return hits
	for node in get_tree().get_nodes_in_group("animals"):
		if node is Animal3D and cam.is_position_in_frustum(node.global_position):
			hits.append(node)
	return hits

# --- Magnifying glass -----------------------------------------------------

## Outlines every animal in range while the glass is equipped, but only the
## ones whose journal entry is still locked.
func _update_highlights() -> void:
	var in_range: Array[Animal3D] = []
	if equipped == Item.GLASS:
		for body in detection_area.get_overlapping_bodies():
			if body is Animal3D and body.journal_entry \
					and not Journal.is_unlocked(body.journal_entry.id):
				in_range.append(body)

	for animal in _highlighted:
		if is_instance_valid(animal) and animal not in in_range:
			animal.set_highlighted(false)
	for animal in in_range:
		if animal not in _highlighted:
			animal.set_highlighted(true)
	_highlighted = in_range

# --- Otter bridges --------------------------------------------------------

## Called by a stopped otter's bridge area. Water stops blocking the player
## while they're on at least one.
func enter_bridge(area: Area3D) -> void:
	if area not in _bridges:
		_bridges.append(area)
	set_collision_mask_value(WATER_LAYER, false)

func exit_bridge(area: Area3D) -> void:
	_bridges.erase(area)

func _update_bridges() -> void:
	# A reset can take otters away from under the player.
	_bridges = _bridges.filter(func(area): return is_instance_valid(area) and area.is_inside_tree())
	if not _bridges.is_empty():
		return
	if not get_collision_mask_value(WATER_LAYER):
		if _is_over_water():
			# Stepped off the bridge: back to the bank.
			global_position = _last_safe_position
			velocity = Vector3.ZERO
		set_collision_mask_value(WATER_LAYER, true)
	_last_safe_position = global_position

func _is_over_water() -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = global_position + Vector3.UP * 0.5
	query.collision_mask = 1 << (WATER_LAYER - 1)
	return not get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()
