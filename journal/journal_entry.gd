class_name JournalEntry
extends Resource

## Metals an animal can leave behind. NONE for animals that don't make any.
enum Metal { NONE, COPPER, LITHIUM, SODIUM, SELENIUM, CAESIUM }

## Colour used for each metal's name in the journal.
const METAL_COLORS := {
	Metal.COPPER: Color("#3bb5a0"),
	Metal.LITHIUM: Color("#e53154"),
	Metal.SODIUM: Color("#f9b11e"),
	Metal.SELENIUM: Color("#5d95d0"),
	Metal.CAESIUM: Color("#8b7ab7"),
}

@export var id: StringName
@export var common_title: String
@export var scientific_title: String
@export var icon: Texture2D
@export var category: String = "Animals"
@export var animal_type: String
@export_multiline var description: String
## The metal this species leaves behind. Stays hidden in the journal until
@export var metal: Metal = Metal.NONE

static func metal_name(m: Metal) -> String:
	return Metal.keys()[m].capitalize()
