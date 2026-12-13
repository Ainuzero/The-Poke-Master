extends Node2D

const MAP_SIZE := Vector2(2048, 1152)
const TILE := 32
const REFRESH_INTERVAL := 0.35

var world: Node2D
var explored_lookup: Dictionary = {}
var vision_cells: Array[Vector2i] = []
var refresh_timer := 0.0
var vision_radius := 280.0

func _ready() -> void:
	world = get_parent()
	vision_radius = float(GameState.balance_config.get("vision_radius", vision_radius))
	for cell in GameState.fog_explored:
		explored_lookup[cell] = true

func _process(delta: float) -> void:
	refresh_timer += delta
	if refresh_timer < REFRESH_INTERVAL:
		return
	refresh_timer = 0.0
	var current_cells := _current_vision_cells()
	if current_cells != vision_cells:
		vision_cells = current_cells
		queue_redraw()

func _current_vision_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var player: Node2D = world.get("player")
	if player != null:
		cells.append(Vector2i(int(player.global_position.x / TILE), int(player.global_position.y / TILE)))
	for unit in get_tree().get_nodes_in_group("combat_units"):
		if unit.team == 0 and unit.hp > 0:
			var cell := Vector2i(int(unit.global_position.x / TILE), int(unit.global_position.y / TILE))
			if not cells.has(cell):
				cells.append(cell)
	return cells

func _draw() -> void:
	var sources: Array[Vector2] = []
	var player: Node2D = world.get("player")
	if player != null:
		sources.append(player.global_position)
	for unit in get_tree().get_nodes_in_group("combat_units"):
		if unit.team == 0 and unit.hp > 0:
			sources.append(unit.global_position)
	for y in range(0, int(MAP_SIZE.y), TILE):
		for x in range(0, int(MAP_SIZE.x), TILE):
			var center := Vector2(x + TILE / 2.0, y + TILE / 2.0)
			var cell := Vector2i(int(x / TILE), int(y / TILE))
			var visible := false
			for source in sources:
				if center.distance_squared_to(source) <= vision_radius * vision_radius:
					visible = true
					break
			if visible:
				if not explored_lookup.has(cell):
					explored_lookup[cell] = true
					GameState.mark_fog_explored(cell)
			else:
				var alpha := 0.82 if not explored_lookup.has(cell) else 0.42
				draw_rect(Rect2(x, y, TILE, TILE), Color(0.05, 0.08, 0.12, alpha))
