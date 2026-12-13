extends CharacterBody3D

class_name Player

@export var max_speed: float = 3.0 # meters per second
@export var acceleration: float = 10.0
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
## How far the radio and glass reach, in metres.
@export var frequencyDistance := 2.0
@export var cone_angle_deg := 60.0

@onready var detection_area: Area3D = $DetectionArea
@onready var circle: CollisionShape3D = $DetectionArea/CircleRadius

var _highlighted: Array[Animal3D] = []
var _hand_x: float
var _cone_mesh := ImmediateMesh.new()

func _ready() -> void:
	add_to_group("player")  # how pickups recognise the player
	(circle.shape as CylinderShape3D).radius = frequencyDistance
	_hand_x = onhand_sprite.position.x
	_setup_cone()
	equip(equipped)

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

	if _is_using_radio():
		_play_frequency()

	if _is_using_mag_glass():
		for body in _check_cone():
			if body is Animal3D and body.journal_entry:
				Journal.unlock(body.journal_entry.id)

	_update_highlights()
	_draw_cone()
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

	for body in _check_cone():
		if body is Animal3D:
			body._play_frequency_action(selectedFrequency)

func _setup_cone() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.YELLOW
	var cone := MeshInstance3D.new()
	cone.name = "RadioCone"
	cone.mesh = _cone_mesh
	cone.material_override = mat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)

## Draws the radio's reach as a flat outline on the ground (the 3D version of the 2D _draw()).
func _draw_cone() -> void:
	_cone_mesh.clear_surfaces()
	if not _is_using_radio():
		return

	var aim_angle := _aim().angle()
	var half := deg_to_rad(cone_angle_deg) / 2.0
	var lift := Vector3(0, 0.02, 0)  # just above the grass so it doesn't flicker
	var segments := 16

	_cone_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	_cone_mesh.surface_add_vertex(lift)
	for i in segments + 1:
		var a := aim_angle - half + (2.0 * half) * i / segments
		_cone_mesh.surface_add_vertex(Vector3(cos(a), 0, sin(a)) * frequencyDistance + lift)
	_cone_mesh.surface_add_vertex(lift)
	_cone_mesh.surface_end()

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
