extends CanvasLayer
## The journal screen. Reads entries and progress from the Journal autoload.
## Opening it pauses the game; this node keeps running (process_mode = Always).

const LOCKED_TITLE := "???"
const LOCKED_TEXT := "Inspect this with the magnifying glass to learn about it."
const SILHOUETTE := Color(0, 0, 0, 0.7)

@onready var window: Control = %Window
@onready var tabs: Container = %Tabs
@onready var grid: GridContainer = %GridContainer
@onready var empty_label: Label = %EmptyLabel
@onready var detail_icon: TextureRect = %DetailIcon
@onready var detail_title: Label = %DetailTitle
@onready var detail_text: Label = %DetailText
@onready var type_filter: HBoxContainer = %TypeFilter
@onready var detail_type: Label = %DetailType
@onready var detail_scientific: Label = %DetailScientific
@onready var detail_metal: Label = %DetailMetal
@onready var notes_heading: Label = %NotesHeading
@onready var notes: TextEdit = %Notes
@onready var toast: Label = %Toast

var category := "Animals"
## Only show species of this animal type ("" shows all of them).
var animal_type := ""
var _toast_tween: Tween
# The entry shown on the detail page (null when none is).
var _detail_entry: JournalEntry
# The entry whose notes are in the notes box (empty when none is shown).
var _notes_id: StringName = &""

func _ready() -> void:
	var group := ButtonGroup.new()
	for tab: Button in tabs.get_children():
		tab.button_group = group
		tab.pressed.connect(_show_category.bind(tab.text))
	(tabs.get_child(0) as Button).button_pressed = true

	Journal.entry_unlocked.connect(_on_entry_unlocked)
	Journal.metal_learned.connect(_on_metal_learned)
	notes.text_changed.connect(_on_notes_changed)
	_show_category(category)

# _input rather than _unhandled_input: while the journal is open its buttons
# have focus, and the GUI would otherwise eat Tab for focus navigation.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_journal"):
		_set_open(not window.visible)
		get_viewport().set_input_as_handled()
	elif window.visible and event.is_action_pressed("ui_cancel"):
		# First Esc stops typing in the notes box; the next one closes.
		if notes.has_focus():
			notes.release_focus()
		else:
			_set_open(false)
		get_viewport().set_input_as_handled()

func _set_open(open: bool) -> void:
	window.visible = open
	get_tree().paused = open
	if open:
		_show_category(category)
	else:
		notes.release_focus()
		Journal.save()

func _show_category(new_category: String) -> void:
	if new_category != category:
		animal_type = ""
	category = new_category
	_build_type_filter()
	_fill_grid()

## One toggle button per animal type in this tab, plus "All".
## Hidden when the tab has fewer than two types to choose between.
func _build_type_filter() -> void:
	for child in type_filter.get_children():
		child.queue_free()
	var types := Journal.animal_types(category)
	if animal_type not in types:
		animal_type = ""
	type_filter.visible = types.size() > 1
	var group := ButtonGroup.new()
	for type in [""] + types:
		var button := Button.new()
		button.text = "All" if type == "" else type
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = type == animal_type
		button.pressed.connect(_show_type.bind(type))
		type_filter.add_child(button)

func _show_type(type: String) -> void:
	animal_type = type
	_fill_grid()

func _fill_grid() -> void:
	for child in grid.get_children():
		child.queue_free()
	_clear_detail()

	var shown: Array = Journal.entries.values().filter(func(e: JournalEntry):
		return e.category == category and (animal_type == "" or e.animal_type == animal_type))
	# Group species of the same type together.
	shown.sort_custom(func(a: JournalEntry, b: JournalEntry):
		return [a.animal_type, a.id] < [b.animal_type, b.id])
	empty_label.visible = shown.is_empty()
	for entry in shown:
		grid.add_child(_make_card(entry))

func _make_card(entry: JournalEntry) -> Button:
	var unlocked := Journal.is_unlocked(entry.id)
	var card := Button.new()
	card.custom_minimum_size = Vector2(96, 96)
	# Long species names wrap inside the card instead of widening the grid.
	card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.icon = entry.icon
	card.expand_icon = true
	card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	card.text = entry.common_title if unlocked else LOCKED_TITLE
	if unlocked and Journal.knows_metal(entry.id):
		card.tooltip_text = JournalEntry.metal_name(entry.metal)
	if not unlocked:
		for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			card.add_theme_color_override("icon_%s_color" % state, SILHOUETTE)
	card.set_meta("entry_id", entry.id)
	card.pressed.connect(_show_detail.bind(entry))
	return card

## Opens the journal on the given entry: its tab, its card focused, its page shown.
func open_to(entry: JournalEntry) -> void:
	_set_open(true)
	for tab: Button in tabs.get_children():
		if tab.text == entry.category:
			tab.button_pressed = true  # doesn't emit `pressed`, so switch manually
			break
	if entry.category != category or (animal_type != "" and animal_type != entry.animal_type):
		animal_type = entry.animal_type if entry.category == category else ""
	_show_category(entry.category)
	_show_detail(entry)
	for card in grid.get_children():
		# Old cards stay in the grid until the end of the frame; skip them.
		if not card.is_queued_for_deletion() and card.get_meta("entry_id") == entry.id:
			card.grab_focus()
			break

func _show_detail(entry: JournalEntry) -> void:
	var unlocked := Journal.is_unlocked(entry.id)
	detail_icon.texture = entry.icon
	detail_icon.modulate = Color.WHITE if unlocked else SILHOUETTE
	detail_title.text = entry.common_title if unlocked else LOCKED_TITLE
	detail_scientific.text = entry.scientific_title
	detail_scientific.visible = unlocked and entry.scientific_title != ""
	detail_text.text = entry.description if unlocked else LOCKED_TEXT
	detail_type.text = entry.animal_type
	_detail_entry = entry
	_show_metal(entry)

	# Notes only for entries the player has actually found.
	_notes_id = entry.id if unlocked else &""
	notes.text = Journal.get_note(entry.id) if unlocked else ""
	notes_heading.visible = unlocked
	notes.visible = unlocked

func _clear_detail() -> void:
	detail_icon.texture = null
	detail_title.text = ""
	detail_text.text = "Select an entry."
	detail_type.text = ""
	detail_scientific.hide()
	detail_metal.hide()
	_detail_entry = null
	_notes_id = &""
	notes_heading.hide()
	notes.hide()

## A small line under the description: "Leaves behind: ???" until the player
## has seen this species make its metal, then the metal's name in its colour.
func _show_metal(entry: JournalEntry) -> void:
	detail_metal.visible = Journal.is_unlocked(entry.id) and entry.metal != JournalEntry.Metal.NONE
	if not detail_metal.visible:
		return
	if Journal.knows_metal(entry.id):
		detail_metal.text = "Leaves behind: %s" % JournalEntry.metal_name(entry.metal)
		detail_metal.add_theme_color_override("font_color", JournalEntry.METAL_COLORS[entry.metal])
	else:
		detail_metal.text = "Leaves behind: ???"
		detail_metal.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))

func _on_metal_learned(entry: JournalEntry) -> void:
	if _detail_entry == entry:
		_show_metal(entry)
	for card in grid.get_children():
		if not card.is_queued_for_deletion() and card.get_meta("entry_id") == entry.id:
			card.tooltip_text = JournalEntry.metal_name(entry.metal)

func _on_notes_changed() -> void:
	if _notes_id != &"":
		Journal.set_note(_notes_id, notes.text)

func _on_entry_unlocked(entry: JournalEntry) -> void:
	open_to(entry)

	toast.text = "New journal entry: %s" % entry.common_title
	toast.modulate.a = 1.0
	toast.show()
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(toast.hide)
