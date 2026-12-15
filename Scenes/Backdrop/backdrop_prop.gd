@tool
class_name BackdropProp
extends Sprite3D

## The art this prop can show.
@export var variants: Array[Texture2D] = []:
	set(value):
		variants = value
		notify_property_list_changed()
		_apply()
## Which drawing to show.
@export var variant := 0:
	set(value):
		variant = value
		_apply()
## How tall the drawing is in the world, in metres.
@export_range(0.1, 10.0, 0.05, "or_greater", "suffix:m") var height := 2.0:  # keep the ".0": a plain 2 would make this a whole number
	set(value):
		height = maxf(value, 0.1)
		_apply()
## Mirror the drawing left-to-right.
@export var mirrored := false:
	set(value):
		mirrored = value
		_apply()
## Where the trunk meets the ground, in pixels from the drawing's left edge.
@export var base_x := 0.0:
	set(value):
		base_x = value
		_apply()

## The solid parts at the base, so the player and animals can't walk through.
@export var base_spans: Array[Vector2] = []:
	set(value):
		base_spans = value
		_apply()
## How far back from the bottom of the drawing the solid base reaches, in pixels.
@export var base_depth := 0.0:
	set(value):
		base_depth = maxf(value, 0.0)
		_apply()

## Keep the prop standing at its parent's height while you move it in the editor.
@export var keep_on_ground := true:
	set(value):
		keep_on_ground = value
		_snap_to_ground()

@export_tool_button("Randomize", "RandomNumberGenerator") var randomize_button := _randomize

func _ready() -> void:
	_apply()
	if Engine.is_editor_hint():
		set_notify_transform(true)
		_snap_to_ground()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and Engine.is_editor_hint():
		_snap_to_ground()

func _snap_to_ground() -> void:
	# Height 0 relative to the parent, so props sit at whatever height their
	# group is at (e.g. the Backdrop node lowered onto the lower floor).
	if keep_on_ground and is_inside_tree() and not is_zero_approx(position.y):
		position.y = 0.0

func _apply() -> void:
	if variants.is_empty():
		return
	texture = variants[clampi(variant, 0, variants.size() - 1)]
	if texture == null:
		return
	var size := texture.get_size()
	pixel_size = height / size.y
	flip_h = mirrored
	var shift := size.x / 2.0 - base_x
	offset = Vector2(-shift if mirrored else shift, size.y / 2.0)
	_build_base()

## How tall the solid base is, in metres. Taller than the player's step, so it blocks.
const BASE_HEIGHT := 0.6

var _base_body: StaticBody3D

func _build_base() -> void:
	if _base_body:
		_base_body.queue_free()
		_base_body = null
	if base_spans.is_empty():
		return
	_base_body = StaticBody3D.new()
	_base_body.name = "Base"
	add_child(_base_body, false, Node.INTERNAL_MODE_FRONT)
	for span in base_spans:
		var width := absf(span.y - span.x) * pixel_size
		var depth := (base_depth * pixel_size) if base_depth > 0.0 else width
		var centre_x := ((span.x + span.y) / 2.0 - base_x) * pixel_size
		var box := BoxShape3D.new()
		box.size = Vector3(width, BASE_HEIGHT, depth)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(-centre_x if mirrored else centre_x, BASE_HEIGHT / 2.0, -depth / 2.0)
		_base_body.add_child(shape)

func _randomize() -> void:
	var undo = Engine.get_singleton("EditorInterface").get_editor_undo_redo()
	undo.create_action("Randomize backdrop prop")
	undo.add_do_property(self, "variant", randi() % maxi(variants.size(), 1))
	undo.add_do_property(self, "mirrored", randf() < 0.5)
	undo.add_do_property(self, "height", snappedf(height * randf_range(0.9, 1.1), 0.05))
	undo.add_undo_property(self, "variant", variant)
	undo.add_undo_property(self, "mirrored", mirrored)
	undo.add_undo_property(self, "height", height)
	undo.commit_action()

func _validate_property(property: Dictionary) -> void:
	# Show `variant` as a dropdown of file names.
	if property.name == "variant" and not variants.is_empty():
		var names := PackedStringArray()
		for i in variants.size():
			var tex := variants[i]
			names.append(tex.resource_path.get_file().get_basename() if tex else "(empty)")
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(names)
	elif property.name in ["texture", "pixel_size", "offset", "flip_h"]:
		property.usage = PROPERTY_USAGE_NO_EDITOR | PROPERTY_USAGE_STORAGE
