class_name Animal3D
extends CharacterBody3D

@export var journal_entry: JournalEntry

const OUTLINE_SHADER := preload("res://shaders/outline_3d.gdshader")
## How thick the highlight outline is, in metres. Never thinner than one image pixel.
const OUTLINE_WIDTH := 0.01

@onready var sprite: AnimatedSprite3D = $AnimatedSprite3D

var _outline: ShaderMaterial

func _enter_tree() -> void:
	add_to_group("animals")  # how the radio finds every animal

func _ready() -> void:
	if journal_entry and journal_entry.sprite_frames:
		sprite.sprite_frames = journal_entry.sprite_frames
	if sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")
	else:
		sprite.play(sprite.animation)
	sprite.frame = randi() % sprite.sprite_frames.get_frame_count(sprite.animation)
	sprite.speed_scale = randf_range(0.8, 1.2)

	_outline = ShaderMaterial.new()
	_outline.shader = OUTLINE_SHADER
	_outline.set_shader_parameter("billboard", sprite.billboard != BaseMaterial3D.BILLBOARD_DISABLED)
	_update_outline()
	# Each frame can be its own image, so the outline has to follow the animation.
	sprite.frame_changed.connect(_update_outline)
	sprite.animation_changed.connect(_update_outline)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

func set_highlighted(on: bool) -> void:
	_update_outline()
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

## Points the outline at the image being shown, with the sprite's own filter.
func _update_outline() -> void:
	var smooth := sprite.texture_filter != BaseMaterial3D.TEXTURE_FILTER_NEAREST \
			and sprite.texture_filter != BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_outline.set_shader_parameter("use_smooth", smooth)
	_outline.set_shader_parameter("texture_smooth" if smooth else "texture_pixel", _sheet_texture())
	var image_pixel := sprite.pixel_size * sprite.global_basis.get_scale().x
	_outline.set_shader_parameter("outline_width", maxf(1.0, OUTLINE_WIDTH / image_pixel))

## The current frame's image, or the whole sheet if frames are cut from one.
func _sheet_texture() -> Texture2D:
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	return tex.atlas if tex is AtlasTexture else tex
