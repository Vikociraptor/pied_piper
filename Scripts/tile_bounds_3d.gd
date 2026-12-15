class_name TileBounds3D
extends StaticBody3D
## Builds walls around the painted cells of a ground TileMapLayer.
## The layer must be drawn onto `plane` through the SubViewport it sits in,
## so walls follow the map when it is repainted.

@export var ground_layer: TileMapLayer
@export var plane: MeshInstance3D
@export var wall_height := 1.0

func _ready() -> void:
	if ground_layer == null or plane == null:
		push_warning("TileBounds3D needs ground_layer and plane")
		return
	var viewport := ground_layer.get_viewport() as SubViewport
	var plane_size: Vector2 = (plane.mesh as PlaneMesh).size
	var metres_per_px := plane_size / Vector2(viewport.size)
	var plane_top_left := Vector2(plane.global_position.x, plane.global_position.z) - plane_size / 2.0
	var cell_px := Vector2(ground_layer.tile_set.tile_size) * ground_layer.global_transform.get_scale()
	var cell_m := cell_px * metres_per_px

	var used := {}
	for cell in ground_layer.get_used_cells():
		used[cell] = true

	# A wall cell is an empty cell touching a painted one (diagonals included).
	var walls := {}
	for cell: Vector2i in used:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var n := cell + Vector2i(dx, dy)
				if not used.has(n):
					walls[n] = true

	# Merge each row's wall cells into runs, one box per run.
	var rows := {}
	for cell: Vector2i in walls:
		if not rows.has(cell.y):
			rows[cell.y] = []
		rows[cell.y].append(cell.x)
	for y: int in rows:
		var xs: Array = rows[y]
		xs.sort()
		var start: int = xs[0]
		var prev: int = start
		for i in range(1, xs.size() + 1):
			if i < xs.size() and xs[i] == prev + 1:
				prev = xs[i]
				continue
			_add_box(start, prev, y, cell_m, metres_per_px, plane_top_left)
			if i < xs.size():
				start = xs[i]
				prev = start

func _add_box(x0: int, x1: int, y: int, cell_m: Vector2, metres_per_px: Vector2, top_left: Vector2) -> void:
	var a := ground_layer.global_transform * ground_layer.map_to_local(Vector2i(x0, y))
	var b := ground_layer.global_transform * ground_layer.map_to_local(Vector2i(x1, y))
	var centre := top_left + (a + b) / 2.0 * metres_per_px
	var box := BoxShape3D.new()
	box.size = Vector3(cell_m.x * (x1 - x0 + 1), wall_height, cell_m.y)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.debug_color = Color(1, 0.04, 0.12)
	add_child(shape)
	shape.global_position = Vector3(centre.x, wall_height / 2.0, centre.y)
