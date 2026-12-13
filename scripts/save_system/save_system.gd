extends Node

const SAVE_PATH := "user://the_poke_master.save"
const STARTING_POSITION := Vector2(500, 620)
const SUPPORTED_MAPS := ["starter_arena"]
const KNOWN_BASES := ["north_camp", "ridge_camp", "lake_camp", "south_camp"]

func _data() -> Dictionary:
	var base_positions: Array = []
	for point in GameState.occupied_bases:
		base_positions.append({"x": point.x, "y": point.y})
	var explored_cells: Array = []
	for cell in GameState.fog_explored:
		explored_cells.append({"x": cell.x, "y": cell.y})
	return {
		"version": GameState.save_version,
		"map_id": GameState.current_map_id,
		"player_position": {
			"x": GameState.player_position.x,
			"y": GameState.player_position.y
		},
		"gold": GameState.gold,
		"coin": GameState.coin,
		"income": GameState.income_per_second,
		"player_pokemon": GameState.player_pokemon_id,
		"player_level": GameState.player_pokemon_level,
		"player_stage": GameState.player_pokemon_stage,
		"player_hp": GameState.player_hp,
		"recruited": GameState.recruited,
		"recruited_progress": GameState.recruited_records,
		"occupied_bases": base_positions,
		"discovered_bases": GameState.discovered_bases,
		"base_state": GameState.base_state,
		"buildings": GameState.buildings,
		"health_care": GameState.health_care,
		"fog_explored": explored_cells,
		"settings": GameState.settings,
		"match_time": GameState.match_time,
		"player_purchases": GameState.player_purchases,
		"player_purchase_cycle": GameState.player_purchase_cycle
	}

func save_game() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not open save file")
		return false
	file.store_string(JSON.stringify(_data()))
	file.close()
	return true

func save_exists() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func _validate_save_data(data: Dictionary) -> bool:
	var required_dictionaries := ["base_state", "buildings", "settings"]
	for key in required_dictionaries:
		if data.has(key) and not data[key] is Dictionary:
			push_error("Invalid save data: %s must be an object" % key)
			return false
	var required_arrays := [
		"recruited", "recruited_progress", "occupied_bases", "health_care", "fog_explored",
		"discovered_bases"
	]
	for key in required_arrays:
		if data.has(key) and not data[key] is Array:
			push_error("Invalid save data: %s must be an array" % key)
			return false
	for key in [
		"gold", "coin", "income", "player_level", "player_stage", "player_hp",
		"player_purchases", "player_purchase_cycle"
	]:
		if data.has(key) and not (data[key] is int or data[key] is float):
			push_error("Invalid save data: %s must be numeric" % key)
			return false
	if int(data.get("gold", 120)) < 0 or int(data.get("coin", 0)) < 0:
		push_error("Invalid save data: currency cannot be negative")
		return false
	if int(data.get("player_level", 1)) < 1 or int(data.get("player_stage", 1)) < 1:
		push_error("Invalid save data: player progression must be positive")
		return false
	if float(data.get("income", 2.0)) < 0.0:
		push_error("Invalid save data: income cannot be negative")
		return false
	if int(data.get("player_purchases", 0)) < 0 or int(data.get("player_purchases", 0)) >= GameState.purchases_per_cycle():
		push_error("Invalid save data: invalid player purchase count")
		return false
	if int(data.get("player_purchase_cycle", 1)) < 1:
		push_error("Invalid save data: invalid player purchase cycle")
		return false
	var saved_team: Array = data.get("recruited", [])
	if saved_team.size() > GameState.MAX_TEAM_SIZE:
		push_error("Invalid save data: team exceeds the maximum size")
		return false
	for species_id in saved_team:
		if not PokemonDatabase.species.has(str(species_id)):
			push_error("Invalid save data: unknown recruited species")
			return false
	var saved_progress: Array = data.get("recruited_progress", [])
	if data.has("recruited_progress") and saved_progress.size() != saved_team.size():
		push_error("Invalid save data: recruited progression does not match the team")
		return false
	for i in range(saved_progress.size()):
		var record = saved_progress[i]
		if not record is Dictionary or not PokemonDatabase.species.has(str(record.get("species_id", ""))):
			push_error("Invalid save data: invalid recruited progression record")
			return false
		if str(record.get("species_id", "")) != str(saved_team[i]):
			push_error("Invalid save data: recruited progression species mismatch")
			return false
		if int(record.get("level", 0)) < 1 or int(record.get("stage", 0)) < 1:
			push_error("Invalid save data: recruited progression must be positive")
			return false
		if int(record.get("purchases", -1)) < 0 or int(record.get("purchases", -1)) >= GameState.purchases_per_cycle():
			push_error("Invalid save data: invalid recruited purchase count")
			return false
	for state in data.get("base_state", {}).values():
		if not state is Dictionary:
			push_error("Invalid save data: base state entries must be objects")
			return false
	for base_id in data.get("discovered_bases", []):
		if not base_id is String or not KNOWN_BASES.has(base_id):
			push_error("Invalid save data: unknown discovered base")
			return false
	if data.has("map_id") and (
		not data.map_id is String or not SUPPORTED_MAPS.has(data.map_id)
	):
		push_error("Invalid save data: unsupported map")
		return false
	if data.has("player_position"):
		var saved_position = data.player_position
		if not saved_position is Dictionary:
			push_error("Invalid save data: player position must be an object")
			return false
		if not saved_position.get("x") is float and not saved_position.get("x") is int:
			push_error("Invalid save data: player x position must be numeric")
			return false
		if not saved_position.get("y") is float and not saved_position.get("y") is int:
			push_error("Invalid save data: player y position must be numeric")
			return false
		var position := Vector2(float(saved_position.x), float(saved_position.y))
		if position.x < 24.0 or position.y < 24.0 or position.x > 2024.0 or position.y > 1128.0:
			push_error("Invalid save data: player position is outside the map")
			return false
	for record in data.get("health_care", []):
		if not record is Dictionary or not PokemonDatabase.species.has(str(record.get("species", ""))):
			push_error("Invalid save data: invalid Health Care record")
			return false
	return true

func load_game() -> bool:
	if not save_exists():
		return false
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed := JSON.new()
	if parsed.parse(text) != OK:
		push_error("Invalid save JSON: %s" % parsed.get_error_message())
		return false
	if not parsed.data is Dictionary:
		push_error("Invalid save data: expected an object")
		return false
	var data: Dictionary = parsed.data
	var version := int(data.get("version", -1))
	if version < 1 or version > GameState.save_version:
		push_error("Unsupported save version")
		return false
	if version == 1:
		data["map_id"] = "starter_arena"
		data["player_position"] = {
			"x": STARTING_POSITION.x,
			"y": STARTING_POSITION.y
		}
		data["discovered_bases"] = []
	if not _validate_save_data(data):
		return false
	var player_species := str(data.get("player_pokemon", ""))
	if not PokemonDatabase.species.has(player_species):
		push_error("Invalid save data: unknown player species")
		return false
	GameState.gold = int(data.get("gold", 120))
	GameState.coin = int(data.get("coin", 0))
	GameState.income_per_second = float(data.get("income", 2.0))
	GameState.player_pokemon_id = player_species
	GameState.player_pokemon_level = int(data.get("player_level", 1))
	GameState.player_pokemon_stage = int(data.get("player_stage", 1))
	GameState.player_hp = int(data.get("player_hp", 100))
	GameState.current_map_id = str(data.get("map_id", "starter_arena"))
	var saved_position: Dictionary = data.get("player_position", {
		"x": STARTING_POSITION.x,
		"y": STARTING_POSITION.y
	})
	GameState.player_position = Vector2(
		float(saved_position.get("x", STARTING_POSITION.x)),
		float(saved_position.get("y", STARTING_POSITION.y))
	)
	GameState.recruited.clear()
	GameState.recruited_records.clear()
	var saved_progress: Array = data.get("recruited_progress", [])
	for id in data.get("recruited", []):
		var species_id := str(id)
		if not PokemonDatabase.species.has(species_id):
			continue
		var record: Dictionary
		if saved_progress.size() == GameState.recruited.size() + 1:
			record = saved_progress[GameState.recruited.size()]
		else:
			var species: Dictionary = PokemonDatabase.get_species(species_id)
			record = {
				"species_id": species_id,
				"level": 1,
				"stage": int(species.get("stage", 1)),
				"purchases": 0,
				"cycle": 1
			}
		GameState.recruited.append(species_id)
		GameState.recruited_records.append(record)
	GameState.occupied_bases.clear()
	for point in data.get("occupied_bases", []):
		if point is Dictionary:
			GameState.occupied_bases.append(Vector2i(int(point.get("x", 0)), int(point.get("y", 0))))
	GameState.discovered_bases.clear()
	for base_id in data.get("discovered_bases", []):
		GameState.discovered_bases.append(str(base_id))
	GameState.base_state = data.get("base_state", {})
	GameState.buildings = data.get("buildings", {})
	GameState.health_care = data.get("health_care", [])
	GameState.fog_explored.clear()
	for cell in data.get("fog_explored", []):
		if cell is Dictionary:
			GameState.fog_explored.append(Vector2i(int(cell.get("x", 0)), int(cell.get("y", 0))))
	GameState.settings = data.get("settings", {"music": 70, "sfx": 80, "quality": "balanced"})
	GameState.match_time = float(data.get("match_time", 0.0))
	GameState.player_purchases = int(data.get("player_purchases", 0))
	GameState.player_purchase_cycle = int(data.get("player_purchase_cycle", 1))
	GameState.income_accumulator = 0.0
	GameState.autosave_accumulator = 0.0
	GameState.has_active_save = true
	GameState.landing_pending = false
	GameState.gold_changed.emit(GameState.gold)
	GameState.pokemon_changed.emit()
	return true
