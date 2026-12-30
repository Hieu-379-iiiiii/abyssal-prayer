class_name NavGrid
extends Node2D

@export var wall_layer: TileMapLayer
@export var debug_enabled: bool = false:
	set(value):
		debug_enabled = value
		queue_redraw()

var grid = AStarGrid2D.new()
var debug_paths: Array[PackedVector2Array] = []

func _ready() -> void:
	rebuild()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F3:
			debug_enabled = !debug_enabled

func rebuild() -> void:
	if wall_layer == null or wall_layer.tile_set == null:
		return
	var rect = wall_layer.get_used_rect()
	if rect.size == Vector2i.ZERO:
		return

	var tile_size = Vector2(wall_layer.tile_set.tile_size)
	grid.region = rect
	grid.cell_size = tile_size
	grid.offset = tile_size * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()

	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var cell = Vector2i(x, y)
			var data = wall_layer.get_cell_tile_data(cell)
			var solid = data != null and data.get_collision_polygons_count(0) > 0
			grid.set_point_solid(cell, solid)

	queue_redraw()

func world_to_cell(world_pos: Vector2) -> Vector2i:
	return wall_layer.local_to_map(wall_layer.to_local(world_pos))

func cell_to_world(cell: Vector2i) -> Vector2:
	return wall_layer.to_global(wall_layer.map_to_local(cell))

func find_path(from_world: Vector2, to_world: Vector2) -> PackedVector2Array:
	if wall_layer == null:
		return PackedVector2Array()
	var start = world_to_cell(from_world)
	var goal = world_to_cell(to_world)
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(goal):
		return PackedVector2Array()
	if grid.is_point_solid(goal):
		return PackedVector2Array()

	var cells = grid.get_id_path(start, goal)
	var points = PackedVector2Array()
	for c in cells:
		points.append(cell_to_world(c))
	return points

func set_debug_path(owner_id: int, path: PackedVector2Array) -> void:
	# Keep debug lines clean without overcomplicating pooling
	debug_paths = [path]
	queue_redraw()

func _draw() -> void:
	if not debug_enabled or wall_layer == null:
		return

	var rect = grid.region
	var cell_px = Vector2(wall_layer.tile_set.tile_size) * wall_layer.global_scale

	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var cell = Vector2i(x, y)
			var top_left = to_local(wall_layer.to_global(wall_layer.map_to_local(cell)) - cell_px * 0.5)
			var solid = grid.is_point_solid(cell)
			var col = Color(0.9, 0.2, 0.2, 0.25) if solid else Color(0.2, 0.8, 0.4, 0.08)
			draw_rect(Rect2(top_left, cell_px), col, true)
			draw_rect(Rect2(top_left, cell_px), Color(1, 1, 1, 0.12), false, 1.0)

	for pts in debug_paths:
		if pts.size() >= 2:
			var local_pts = PackedVector2Array()
			for p in pts:
				local_pts.append(to_local(p))
			draw_polyline(local_pts, Color.YELLOW, 2.0)
