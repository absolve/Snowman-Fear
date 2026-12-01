class_name GridNavigation
extends Node2D


const INVALID_CELL: Vector2i = Vector2i(-1, -1)
const DIRECTIONS: Array[Vector2i] = [
	Vector2i.LEFT,
	Vector2i.RIGHT,
	Vector2i.UP,
	Vector2i.DOWN,
]


@export var cell_size: int = 60
@export var grid_size: Vector2i = Vector2i(34, 20)
@export var show_grid: bool = true

var blocked_cells: Dictionary = {}
var occupied_cells: Dictionary = {}
var reserved_cells: Dictionary = {}
var occupant_cells: Dictionary = {}
var flow_distances: Dictionary = {}
var target_cell: Vector2i = INVALID_CELL


func _ready() -> void:
	queue_redraw()


func world_size() -> Vector2:
	return Vector2(grid_size.x * cell_size, grid_size.y * cell_size)


func world_to_cell(world_position: Vector2) -> Vector2i:
	return Vector2i(
		floori(world_position.x / cell_size),
		floori(world_position.y / cell_size),
	)


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(
		(float(cell.x) + 0.5) * cell_size,
		(float(cell.y) + 0.5) * cell_size,
	)


func contains_cell(cell: Vector2i) -> bool:
	return (
		cell.x >= 0
		and cell.y >= 0
		and cell.x < grid_size.x
		and cell.y < grid_size.y
	)


func set_blocked_cells(cells: Array[Vector2i]) -> void:
	blocked_cells.clear()
	for cell: Vector2i in cells:
		if contains_cell(cell):
			blocked_cells[cell] = true
	_rebuild_flow_field()


func is_cell_walkable(cell: Vector2i) -> bool:
	return contains_cell(cell) and not blocked_cells.has(cell)


func is_cell_available(cell: Vector2i, actor: Node2D = null) -> bool:
	if not is_cell_walkable(cell):
		return false

	var occupant: Node2D = occupied_cells.get(cell)
	if occupant != null and not is_instance_valid(occupant):
		occupied_cells.erase(cell)
		occupant = null
	if occupant != null and occupant != actor:
		return false

	var reserver: Node2D = reserved_cells.get(cell)
	if reserver != null and not is_instance_valid(reserver):
		reserved_cells.erase(cell)
		reserver = null
	return reserver == null or reserver == actor


func register_occupant(actor: Node2D, world_position: Vector2) -> bool:
	var cell: Vector2i = world_to_cell(world_position)
	if not is_cell_available(cell, actor):
		return false
	occupant_cells[actor] = cell
	occupied_cells[cell] = actor
	return true


func update_occupant(actor: Node2D, world_position: Vector2) -> bool:
	var next_cell: Vector2i = world_to_cell(world_position)
	var current_cell: Vector2i = occupant_cells.get(actor, INVALID_CELL)
	if current_cell == next_cell:
		return true
	if not is_cell_available(next_cell, actor):
		return false

	if current_cell != INVALID_CELL and occupied_cells.get(current_cell) == actor:
		occupied_cells.erase(current_cell)
	occupant_cells[actor] = next_cell
	occupied_cells[next_cell] = actor
	return true


func reserve_cell(actor: Node2D, cell: Vector2i) -> bool:
	if not is_cell_available(cell, actor):
		return false
	reserved_cells[cell] = actor
	return true


func arrive_at_cell(actor: Node2D, cell: Vector2i) -> bool:
	if not is_cell_available(cell, actor):
		return false
	var current_cell: Vector2i = occupant_cells.get(actor, INVALID_CELL)
	if current_cell != INVALID_CELL and occupied_cells.get(current_cell) == actor:
		occupied_cells.erase(current_cell)
	reserved_cells.erase(cell)
	occupant_cells[actor] = cell
	occupied_cells[cell] = actor
	return true


func release_reservation(actor: Node2D, cell: Vector2i) -> void:
	if reserved_cells.get(cell) == actor:
		reserved_cells.erase(cell)


func unregister_occupant(actor: Node2D) -> void:
	var cell: Vector2i = occupant_cells.get(actor, INVALID_CELL)
	if cell != INVALID_CELL and occupied_cells.get(cell) == actor:
		occupied_cells.erase(cell)
	occupant_cells.erase(actor)
	for reserved_cell: Vector2i in reserved_cells.keys():
		if reserved_cells[reserved_cell] == actor:
			reserved_cells.erase(reserved_cell)


func set_target(world_position: Vector2) -> void:
	var next_target: Vector2i = world_to_cell(world_position)
	if next_target == target_cell:
		return
	target_cell = next_target
	_rebuild_flow_field()


func next_cell_toward_target(cell: Vector2i, actor: Node2D) -> Vector2i:
	var current_distance: int = flow_distances.get(cell, -1)
	if current_distance <= 0:
		return INVALID_CELL

	var best_cell: Vector2i = INVALID_CELL
	var best_distance: int = current_distance
	for direction: Vector2i in DIRECTIONS:
		var candidate: Vector2i = cell + direction
		var candidate_distance: int = flow_distances.get(candidate, -1)
		if candidate_distance < 0 or candidate_distance >= best_distance:
			continue
		if not is_cell_available(candidate, actor):
			continue
		best_distance = candidate_distance
		best_cell = candidate
	return best_cell


func _rebuild_flow_field() -> void:
	flow_distances.clear()
	if not contains_cell(target_cell):
		return

	var queue: Array[Vector2i] = []
	for direction: Vector2i in DIRECTIONS:
		var seed_cell: Vector2i = target_cell + direction
		if not is_cell_walkable(seed_cell) or flow_distances.has(seed_cell):
			continue
		flow_distances[seed_cell] = 0
		queue.append(seed_cell)

	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		var next_distance: int = flow_distances[cell] + 1
		for direction: Vector2i in DIRECTIONS:
			var neighbor: Vector2i = cell + direction
			if not is_cell_walkable(neighbor) or flow_distances.has(neighbor):
				continue
			flow_distances[neighbor] = next_distance
			queue.append(neighbor)


func _draw() -> void:
	if not show_grid:
		return
	var extent: Vector2 = world_size()
	var grid_color: Color = Color(0.7, 0.86, 0.96, 0.12)
	for x in range(grid_size.x + 1):
		var x_position: float = x * cell_size
		draw_line(
			Vector2(x_position, 0.0),
			Vector2(x_position, extent.y),
			grid_color,
			1.0,
		)
	for y in range(grid_size.y + 1):
		var y_position: float = y * cell_size
		draw_line(
			Vector2(0.0, y_position),
			Vector2(extent.x, y_position),
			grid_color,
			1.0,
		)
