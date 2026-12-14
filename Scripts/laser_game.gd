class_name LaserGame

extends Node3D

const gridSize = 0.5

# The layout character for each facing, in the warthog's Direction order: north, east, south, west.
const ARROWS = ["^", ">", "v", "<"]

# One cell forward for each facing, in the same order.
const STEPS = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

@export var warthog: PackedScene

@export var tree: PackedScene

@export var camera: Camera3D

# "." is an empty cell and "*" is a tree.
# A warthog takes one cell, written as the way it faces: "^" north, ">" east, "v" south, "<" west.
@export var layout: PackedStringArray = [
	">...v",
	"*....",
	".**..",
	"^...<",
	"..*..",
]

var grid = [] # characters, read as grid[y][x]

var warthogNodes = {} # each warthog's node, keyed by its cell

func _ready() -> void:
	# Read the strings into the grid, placing a tree or warthog in each filled cell.
	for y in layout.size():
		var row = []
		for x in layout[y].length():
			var c = layout[y][x]
			row.append(c)
			if c == "*":
				var treeNode = tree.instantiate()
				treeNode.position = Vector3(x, 0, y) * gridSize
				add_child(treeNode)
			elif c in ARROWS:
				add_warthog(Vector2i(x, y), ARROWS.find(c))
			elif c != ".":
				push_error("Invalid character '%s' in layout at (%d, %d)" % [c, x, y])
		grid.append(row)

	# Inside a minigame window there's no camera, the window positions the grid instead.
	if camera:
		camera.position.x = get_bounds().get_center().x
		camera.position.z = get_bounds().get_center().y

func add_warthog(cell: Vector2i, direction: int) -> void:
	var warthogNode = warthog.instantiate()
	warthogNode.forward_direction = direction
	warthogNode.move_amount = gridSize
	warthogNode.position = Vector3(cell.x, 0, cell.y) * gridSize
	warthogNode.get_node("AnimatedSprite3D").visible = false

	# A square for the body and a small block on its front edge to show which way it faces.
	# Both are children of the warthog, so they turn with it.
	var color = Color(0.78, 0.55, 0.35)
	var body = make_box(Vector3(0.9, 0.2, 0.9) * gridSize, color)
	body.position.y = 0.1
	warthogNode.add_child(body)
	var nose = make_box(Vector3(0.3, 0.3, 0.2) * gridSize, color.darkened(0.4))
	nose.position = Vector3(0, 0.15, -0.45 * gridSize)
	warthogNode.add_child(nose)

	add_child(warthogNode)
	warthogNode.set_physics_process(false)
	warthogNode.turned.connect(func(new_direction): set_grid_cell(warthogNodes.find_key(warthogNode), ARROWS[new_direction]))
	warthogNode.charge_requested.connect(charge.bind(warthogNode))
	warthogNodes[cell] = warthogNode

# Sends a warthog forward until the next cell is a tree, another warthog or off the grid.
# The grid moves it straight away, so it already counts as an obstacle where it will stop.
func charge(warthogNode) -> void:
	var start = warthogNodes.find_key(warthogNode)
	var step = STEPS[warthogNode.forward_direction]
	var end = start
	while is_empty_cell(end + step):
		end += step
	if end == start:
		return

	set_grid_cell(start, ".")
	set_grid_cell(end, ARROWS[warthogNode.forward_direction])
	warthogNodes.erase(start)
	warthogNodes[end] = warthogNode
	warthogNode.charge_to(Vector3(end.x, 0, end.y) * gridSize)

func is_empty_cell(cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= grid.size() or cell.x < 0 or cell.x >= grid[cell.y].size():
		return false
	return grid[cell.y][cell.x] == "."

func make_box(size: Vector3, color: Color) -> MeshInstance3D:
	var box = MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.mesh.size = size
	box.mesh.material = StandardMaterial3D.new()
	box.mesh.material.albedo_color = color
	return box

# The area the grid's cells cover in local metres, on the X and Z axes.
func get_bounds() -> Rect2:
	var cells = Vector2(layout[0].length(), layout.size())
	return Rect2(Vector2.ONE * (-gridSize / 2.0), cells * gridSize)

func set_grid_cell(cell: Vector2i, value: String) -> void:
	grid[cell.y][cell.x] = value
