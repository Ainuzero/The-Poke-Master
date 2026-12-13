extends Node2D

const MAP_CELLS := Vector2i(64, 36)
const TILESET_CELL := Vector2i(16, 16)
const WORLD_CELL_SIZE := 32
const DISPLAY_SCALE := Vector2(2, 2)
const GRASS_1: Texture2D = preload("res://assets/characters/puny/Environment/Grass1.png")
const GRASS_2: Texture2D = preload("res://assets/characters/puny/Environment/Grass2.png")
const DIRT: Texture2D = preload("res://assets/characters/puny/Environment/Dirt.png")
const TREE: Texture2D = preload("res://assets/characters/puny/Environment/Tree.png")
const WATER_ATLAS: Texture2D = preload("res://assets/tilesets/punyworld-overworld-tileset.png")
const ROCK_BUSH_ATLAS: Texture2D = preload("res://assets/environment/props/rock_bush_tiles.svg")

const GRASS_1_SOURCE := 0
const GRASS_2_SOURCE := 1
const DIRT_SOURCE := 2
const WATER_SOURCE := 3
const TREE_SOURCE := 4
const PROP_SOURCE := 5
const WATER_FRAMES: Array[Vector2i] = [
	Vector2i(18, 10), Vector2i(19, 10), Vector2i(20, 10), Vector2i(21, 10)
]

var ground_layer: TileMapLayer
var water_layer: TileMapLayer
var path_layer: TileMapLayer
var decoration_layer: TileMapLayer
var tree_cells: Array[Vector2i] = []
var rock_cells: Array[Vector2i] = []
var bush_cells: Array[Vector2i] = []
var water_cells: Array[Vector2i] = []

func _ready() -> void:
	_build_map()

func _build_map() -> void:
	var tile_set := _create_tile_set()
	ground_layer = _create_layer("Ground", tile_set, -30)
	water_layer = _create_layer("Water", tile_set, -28)
	path_layer = _create_layer("Paths", tile_set, -26)
	decoration_layer = _create_layer("Decorations", tile_set, -20)
	_fill_grass()
	_create_water()
	_create_paths()
	_create_forest_and_props()
	_create_collision()

func _create_tile_set() -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = TILESET_CELL
	_add_single_tile_source(tile_set, GRASS_1, GRASS_1_SOURCE)
	_add_single_tile_source(tile_set, GRASS_2, GRASS_2_SOURCE)
	_add_single_tile_source(tile_set, DIRT, DIRT_SOURCE)
	_add_atlas_source(tile_set, WATER_ATLAS, WATER_SOURCE, WATER_FRAMES)
	_add_single_tile_source(tile_set, TREE, TREE_SOURCE)
	var props := TileSetAtlasSource.new()
	props.texture = ROCK_BUSH_ATLAS
	props.texture_region_size = TILESET_CELL
	props.create_tile(Vector2i(0, 0))
	props.create_tile(Vector2i(1, 0))
	tile_set.add_source(props, PROP_SOURCE)
	return tile_set

func _add_single_tile_source(tile_set: TileSet, texture: Texture2D, source_id: int) -> void:
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = TILESET_CELL
	source.create_tile(Vector2i.ZERO)
	tile_set.add_source(source, source_id)

func _add_atlas_source(
	tile_set: TileSet,
	texture: Texture2D,
	source_id: int,
	coordinates: Array[Vector2i]
) -> void:
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = TILESET_CELL
	for coordinate in coordinates:
		source.create_tile(coordinate)
	tile_set.add_source(source, source_id)

func _create_layer(layer_name: String, tile_set: TileSet, z: int) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	layer.scale = DISPLAY_SCALE
	layer.z_index = z
	layer.y_sort_enabled = layer_name == "Decorations"
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(layer)
	return layer

func _fill_grass() -> void:
	for y in range(MAP_CELLS.y):
		for x in range(MAP_CELLS.x):
			var source_id := GRASS_1_SOURCE if (x * 3 + y * 5) % 7 < 4 else GRASS_2_SOURCE
			ground_layer.set_cell(Vector2i(x, y), source_id, Vector2i.ZERO)

func _create_water() -> void:
	for center in [Vector2i(8, 7), Vector2i(47, 8)]:
		_stamp_lake(center, Vector2i(4, 3))
	for y in range(3, 34):
		if y in [13, 14, 23, 24]:
			continue
		var river_x := 37 + int(round(sin(float(y) * 0.22)))
		for x in range(river_x, river_x + 2):
			_set_water_cell(Vector2i(x, y))
func _stamp_lake(center: Vector2i, radius: Vector2i) -> void:
	for y in range(center.y - radius.y, center.y + radius.y + 1):
		for x in range(center.x - radius.x, center.x + radius.x + 1):
			var nx := float(x - center.x) / float(radius.x)
			var ny := float(y - center.y) / float(radius.y)
			if nx * nx + ny * ny <= 1.1:
				_set_water_cell(Vector2i(x, y))

func _set_water_cell(cell: Vector2i) -> void:
	if not water_cells.has(cell):
		water_cells.append(cell)
	var frame_index := posmod(cell.x + cell.y, WATER_FRAMES.size())
	water_layer.set_cell(cell, WATER_SOURCE, WATER_FRAMES[frame_index])

func _create_paths() -> void:
	_stamp_path(Vector2i(15, 19), Vector2i(13, 16))
	_stamp_path(Vector2i(15, 19), Vector2i(23, 28))
	_stamp_path(Vector2i(15, 19), Vector2i(32, 8))
	_stamp_path(Vector2i(32, 8), Vector2i(49, 24))
	for y in [13, 14, 23, 24]:
		for x in range(34, 41):
			path_layer.set_cell(Vector2i(x, y), DIRT_SOURCE, Vector2i.ZERO)

func _stamp_path(start: Vector2i, finish: Vector2i) -> void:
	var point := start
	var dx := absi(finish.x - start.x)
	var sx := 1 if start.x < finish.x else -1
	var dy := -absi(finish.y - start.y)
	var sy := 1 if start.y < finish.y else -1
	var error := dx + dy
	while true:
		for offset in [-1, 0]:
			var cell := Vector2i(point.x, point.y + offset)
			if _inside_map(cell) and not _is_water_cell(cell):
				path_layer.set_cell(cell, DIRT_SOURCE, Vector2i.ZERO)
		if point == finish:
			break
		var doubled_error := 2 * error
		if doubled_error >= dy:
			error += dy
			point.x += sx
		if doubled_error <= dx:
			error += dx
			point.y += sy

func _create_forest_and_props() -> void:
	var forest_regions := [
		Rect2i(2, 2, 11, 10),
		Rect2i(43, 2, 18, 9),
		Rect2i(39, 27, 16, 7)
	]
	var clearings: Array[Vector2i] = [
		Vector2i(13, 16), Vector2i(32, 8), Vector2i(49, 24), Vector2i(23, 28),
		Vector2i(15, 19)
	]
	for region in forest_regions:
		for y in range(region.position.y, region.end.y):
			for x in range(region.position.x, region.end.x):
				var cell := Vector2i(x, y)
				if (x + y) % 2 == 0 and not _is_water_cell(cell) and not _is_path_cell(cell):
					if _nearest_distance(cell, clearings) > 2.0:
						tree_cells.append(cell)
						decoration_layer.set_cell(cell, TREE_SOURCE, Vector2i.ZERO)
	for cell in [Vector2i(16, 21), Vector2i(20, 22), Vector2i(27, 18), Vector2i(56, 23)]:
		if not _is_water_cell(cell):
			rock_cells.append(cell)
			decoration_layer.set_cell(cell, PROP_SOURCE, Vector2i.ZERO)
	for cell in [Vector2i(12, 21), Vector2i(25, 16), Vector2i(53, 12), Vector2i(36, 30)]:
		if not _is_water_cell(cell):
			bush_cells.append(cell)
			decoration_layer.set_cell(cell, PROP_SOURCE, Vector2i(1, 0))

func _create_collision() -> void:
	var blockers := StaticBody2D.new()
	blockers.name = "EnvironmentCollision"
	blockers.collision_layer = 1
	blockers.collision_mask = 1
	add_child(blockers)
	for cell in tree_cells:
		var center := Vector2(
			cell.x * WORLD_CELL_SIZE + WORLD_CELL_SIZE / 2.0,
			cell.y * WORLD_CELL_SIZE + WORLD_CELL_SIZE * 0.72
		)
		_add_circle_collision(blockers, center, 8.0)
	for cell in rock_cells:
		var center := (Vector2(cell) + Vector2(0.5, 0.5)) * WORLD_CELL_SIZE
		_add_circle_collision(blockers, center, 9.0)
	for cell in water_cells:
		if not _is_path_cell(cell):
			var top_left := Vector2(cell) * WORLD_CELL_SIZE
			_add_rectangle_collision(
				blockers,
				Rect2(top_left, Vector2(WORLD_CELL_SIZE, WORLD_CELL_SIZE))
			)
	_add_rectangle_collision(blockers, Rect2(0, 0, MAP_SIZE_X(), 16))
	_add_rectangle_collision(blockers, Rect2(0, MAP_HEIGHT() - 16, MAP_SIZE_X(), 16))
	_add_rectangle_collision(blockers, Rect2(0, 0, 16, MAP_HEIGHT()))
	_add_rectangle_collision(blockers, Rect2(MAP_SIZE_X() - 16, 0, 16, MAP_HEIGHT()))

func _add_circle_collision(parent: Node2D, center: Vector2, radius: float) -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	shape.position = center
	parent.add_child(shape)

func _add_rectangle_collision(parent: Node2D, rect: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = rect.size
	shape.shape = rectangle
	shape.position = rect.position + rect.size / 2.0
	parent.add_child(shape)

func _inside_map(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < MAP_CELLS.x and cell.y < MAP_CELLS.y

func _is_water_cell(cell: Vector2i) -> bool:
	return water_layer.get_cell_source_id(cell) == WATER_SOURCE

func _is_path_cell(cell: Vector2i) -> bool:
	return path_layer.get_cell_source_id(cell) == DIRT_SOURCE

func _nearest_distance(cell: Vector2i, points: Array[Vector2i]) -> float:
	var nearest := INF
	for point in points:
		nearest = minf(nearest, Vector2(cell).distance_to(Vector2(point)))
	return nearest

func MAP_SIZE_X() -> float:
	return float(MAP_CELLS.x * WORLD_CELL_SIZE)

func MAP_HEIGHT() -> float:
	return float(MAP_CELLS.y * WORLD_CELL_SIZE)
