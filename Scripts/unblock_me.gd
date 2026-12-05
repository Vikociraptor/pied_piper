class_name GridManager

extends Node2D

const gridSize = 80
const padding = 5
const blockSceneSize = 40.0 # width and height of block.tscn before scaling

@export var obstacleBlock: PackedScene

@export var camera: Camera2D

# "." is an empty cell. Any other valid character is one straight block.
# "*" is the goal block.
@export var layout: PackedStringArray = [
	"kkaab",
	"c..vb",
	"c**v.",
	"...v.",
	"eeev.",
]

var grid = [] # characters, read as grid[y][x]

var blocks = {} # each block's cells, keyed by its character

var blockNodes = {} # each block's node, keyed by its character

func _ready() -> void:
	# Read the strings into the grid, collecting the cells of each block.
	for y in layout.size():
		var row = []
		for x in layout[y].length():
			var c = layout[y][x]
			row.append(c)
			if c != ".":
				if not blocks.has(c):
					blocks[c] = []
				blocks[c].append(Vector2i(x, y))
		grid.append(row)

	for c in blocks:
		if not is_valid_character(c) or blocks[c].size() < 2 or not is_straight_line(blocks[c]):
			push_error("Invalid block '%s' in layout" % c)
			grid = []
			return

	var step = gridSize + padding
	for c in blocks:
		var first = blocks[c][0]
		var last = blocks[c][-1]
		var cellCount = last - first + Vector2i.ONE
		var pixelSize = Vector2(cellCount) * gridSize + Vector2(cellCount - Vector2i.ONE) * padding

		var block: RigidBody2D = obstacleBlock.instantiate()
		block.freeze = true
		block.width = cellCount.x
		block.height = cellCount.y
		block.scale = pixelSize / blockSceneSize
		block.position = Vector2(first + last) / 2.0 * step
		if c == "*":
			block.get_node("ColorRect").color = Color.RED
		add_child(block)
		blockNodes[c] = block

	# Inside a minigame window there's no camera, the window positions the grid instead.
	if camera:
		camera.position = get_bounds().get_center()

# The area the grid's cells cover in local pixels.
func get_bounds() -> Rect2:
	var step = gridSize + padding
	var cells = Vector2(layout[0].length(), layout.size())
	return Rect2(Vector2.ONE * (-gridSize / 2.0), cells * step - Vector2.ONE * padding)

func is_valid_character(c: String) -> bool:
	return c == "*" or c.is_valid_int() or c.to_lower() != c.to_upper()

# True when the cells form one unbroken line, 1 wide or 1 long.
func is_straight_line(cells: Array) -> bool:
	var direction = (cells[-1] - cells[0]).sign()
	if direction.x != 0 and direction.y != 0:
		return false
	for i in cells.size():
		if cells[i] != cells[0] + direction * i:
			return false
	return true

# Moves block c so that its start or end, whichever faces the way it's moving, lands on targetCell.
func move(c: String, targetCell: Vector2i) -> void:
	var cells = blocks[c]
	var direction = (cells[-1] - cells[0]).sign()

	var offset = targetCell - cells[0]
	if offset.sign() == direction:
		offset = targetCell - cells[-1]

	for cell in cells:
		set_grid_cell(cell, ".")
	for i in cells.size():
		cells[i] += offset
	for cell in cells:
		set_grid_cell(cell, c)

	blockNodes[c].position = Vector2(cells[0] + cells[-1]) / 2.0 * (gridSize + padding)

func set_grid_cell(cell: Vector2i, value: String) -> void:
	grid[cell.y][cell.x] = value