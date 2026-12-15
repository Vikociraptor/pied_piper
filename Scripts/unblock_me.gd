class_name GridManager

extends Node3D

const gridSize = 0.5

@export var deer: PackedScene

@export var tree: PackedScene

@export var camera: Camera3D

# "." is an empty cell. A capital letter is a deer's head and the same lowercase letter its body.
# "*" is a tree.
@export var layout: PackedStringArray = [
	".......",
	"....Aa.",
	"....bBc",
	".....DC",
	".....d.",
	"....E..",
	"....e..",
	".......",
	"......."
]

var grid = [] # characters, read as grid[y][x]

var blocks = {} # each block's cells, keyed by its character

var blockNodes = {} # each block's node, keyed by its character

var pendingSteps = {} # radio steps asked for this frame: +1 forwards, -1 backwards, keyed by character

func _ready() -> void:
	# Read the strings into the grid, collecting the cells of each block.
	for y in layout.size():
		var row = []
		for x in layout[y].length():
			var c = layout[y][x]
			row.append(c)
			if c == "*":
				var treeNode = tree.instantiate()
				treeNode.position = Vector3(x, 0, y) * gridSize
				add_child(treeNode)
			elif c != ".":
				if not blocks.has(c.to_lower()):
					blocks[c.to_lower()] = []
				if c == c.to_upper():
					blocks[c.to_lower()].push_front(Vector2i(x, y))
				else:
					blocks[c.to_lower()].append(Vector2i(x, y))
		grid.append(row)

	for c in blocks:
		var head = blocks[c][0]
		var body = blocks[c][-1]
		if not is_valid_character(c) or blocks[c].size() != 2 or grid[head.y][head.x] != c.to_upper() or grid[body.y][body.x] != c or not is_straight_line(blocks[c]):
			push_error("Invalid deer '%s' in layout" % c)
			grid = []
			return

	for c in blocks:
		var head = blocks[c][0]
		var body = blocks[c][-1]
		var center = Vector2(head + body) / 2.0 * gridSize

		var deerNode = deer.instantiate()
		deerNode.forward_direction = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].find(head - body)
		deerNode.move_amount = gridSize
		deerNode.position = Vector3(center.x, 0, center.y)
		# The grid, not the deer's own checks, decides where it can step.
		deerNode.grid = self
		deerNode.grid_id = c
		add_child(deerNode)
		blockNodes[c] = deerNode

	# Inside a minigame window there's no camera, the window positions the grid instead.
	if camera:
		camera.position.x = get_bounds().get_center().x
		camera.position.z = get_bounds().get_center().y

# The area the grid's cells cover in local metres, on the X and Z axes.
func get_bounds() -> Rect2:
	var cells = Vector2(layout[0].length(), layout.size())
	return Rect2(Vector2.ONE * (-gridSize / 2.0), cells * gridSize)

func is_valid_character(c: String) -> bool:
	return c.to_lower() != c.to_upper()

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
	set_grid_cell(cells[0], c.to_upper())

	var center = Vector2(cells[0] + cells[-1]) / 2.0 * gridSize
	blockNodes[c].slide_to(to_global(Vector3(center.x, 0, center.y)))

func set_grid_cell(cell: Vector2i, value: String) -> void:
	grid[cell.y][cell.x] = value

func is_free(cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < grid.size() and cell.x >= 0 and cell.x < grid[cell.y].size() \
		and grid[cell.y][cell.x] == "."

# Called by a deer when the radio hits it. Every deer hit in the same frame is
# moved together once the frame's requests are in, see resolve_steps().
func request_step(c: String, dir: int) -> void:
	if pendingSteps.is_empty():
		resolve_steps.call_deferred()
	pendingSteps[c] = dir

# Moves every deer that can step one cell. Keeps going round until nothing else
# can move, so a deer can follow straight into the cell another just left.
func resolve_steps() -> void:
	var moved = true
	while moved:
		moved = false
		for c in pendingSteps.keys():
			if try_step(c, pendingSteps[c]):
				pendingSteps.erase(c)
				moved = true
	pendingSteps.clear()

# Steps deer c one cell forwards (dir 1) or backwards (dir -1) if that cell is free.
func try_step(c: String, dir: int) -> bool:
	var cells = blocks[c]
	var forward = cells[0] - cells[-1] # from the body to the head
	var lead = cells[0] if dir > 0 else cells[-1]
	var target = lead + forward * dir
	if not is_free(target):
		return false
	move(c, target)
	return true
