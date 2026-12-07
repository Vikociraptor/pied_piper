class_name MetalPickup
extends Area3D
## A piece of metal on the ground. When the player walks into it, it emits
## `collected` and disappears. What happens to the metal is up to whoever listens.

signal collected(metal: MetalType, source: JournalEntry)

@export var metal: MetalType
@export var pickup_delay := 0.6
## The species that dropped it
var source: JournalEntry
var _age := 0.0

@onready var sprite: Sprite3D = $Sprite3D

func _ready() -> void:
	if metal and metal.icon:
		sprite.texture = metal.icon
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(pickup_delay, false).timeout.connect(func():
		for body in get_overlapping_bodies():
			_on_body_entered(body))
	var full := sprite.scale
	sprite.scale = Vector3.ONE * 0.01
	create_tween().tween_property(sprite, "scale", full, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	_age += delta

func _on_body_entered(body: Node3D) -> void:
	if metal == null or _age < pickup_delay or is_queued_for_deletion() \
			or not body.is_in_group("player"):
		return
	collected.emit(metal, source)
	queue_free()
