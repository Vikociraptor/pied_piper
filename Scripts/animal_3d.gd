class_name Animal3D
extends CharacterBody3D
## Base for every animal: idle animation, gravity, journal entry,the magnifying-glass outline and the radio frequency hook.

@export var journal_entry: JournalEntry

const OUTLINE_SHADER := preload("res://shaders/outline_3d.gdshader")

@onready var sprite: AnimatedSprite3D = $AnimatedSprite3D

var _outline: ShaderMaterial

func _ready() -> void:
	sprite.play("idle")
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

## Call when this animal leaves its metal behind. The journal then shows
## which metal this species makes (it stays "???" until then).
func reveal_metal() -> void:
	if journal_entry:
		Journal.learn_metal(journal_entry.id)

# The sprite sheet behind the frames.
func _sheet_texture() -> Texture2D:
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
	return tex.atlas if tex is AtlasTexture else tex
