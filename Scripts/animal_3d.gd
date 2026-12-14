class_name Animal3D
extends CharacterBody3D

@export var journal_entry: JournalEntry

const OUTLINE_SHADER := preload("res://shaders/outline_3d.gdshader")

@onready var sprite: AnimatedSprite3D = $AnimatedSprite3D

var _outline: ShaderMaterial

func _enter_tree() -> void:
	add_to_group("animals")  # how the radio finds every animal

func _ready() -> void:
	if journal_entry and journal_entry.sprite_frames:
		sprite.sprite_frames = journal_entry.sprite_frames
	sprite.frame = randi() % sprite.sprite_frames.get_frame_count("idle")
	sprite.speed_scale = randf_range(0.8, 1.2)

	_outline = ShaderMaterial.new()
	_outline.shader = OUTLINE_SHADER
	_outline.set_shader_parameter("texture_albedo", _sheet_texture())
	_outline.set_shader_parameter("billboard", sprite.billboard != BaseMaterial3D.BILLBOARD_DISABLED)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

func set_highlighted(on: bool) -> void:
	sprite.material_override = _outline if on else null

func _play_frequency_action(_freq: float) -> void:
	pass

const METAL_PICKUP := preload("res://Scenes/Items/metal_pickup.tscn")

func drop_metal() -> MetalPickup:
	if journal_entry == null or journal_entry.metal == null:
		return null
	var pickup: MetalPickup = METAL_PICKUP.instantiate()
	pickup.metal = journal_entry.metal
	pickup.source = journal_entry
	get_parent().add_child(pickup)
	pickup.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	return pickup

func _sheet_texture() -> Texture2D:
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
	return tex.atlas if tex is AtlasTexture else tex
