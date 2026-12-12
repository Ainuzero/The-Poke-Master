extends Node

const SAVE_PATH := "user://the_poke_master.save"

func _data() -> Dictionary:
	var base_positions: Array = []
	for point in GameState.occupied_bases:
		base_positions.append({"x": point.x, "y": point.y})
	return {
		"version": GameState.save_version,
		"gold": GameState.gold,
		"coin": GameState.coin,
		"income": GameState.income_per_second,
		"player_pokemon": GameState.player_pokemon_id,
		"player_level": GameState.player_pokemon_level,
		"player_stage": GameState.player_pokemon_stage,
		"player_hp": GameState.player_hp,
		"recruited": GameState.recruited,
		"occupied_bases": base_positions,
		"buildings": GameState.buildings,
		"health_care": GameState.health_care,
		"fog_explored": GameState.fog_explored,
		"settings": GameState.settings,
		"match_time": GameState.match_time
		,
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

func load_game() -> bool:
	if not save_exists():
		return false
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed := JSON.new()
	if parsed.parse(text) != OK:
		push_error("Invalid save JSON")
		return false
	var data: Dictionary = parsed.data
	if int(data.get("version", -1)) != GameState.save_version:
		push_error("Unsupported save version")
		return false
	GameState.gold = int(data.get("gold", 120))
	GameState.coin = int(data.get("coin", 0))
	GameState.income_per_second = float(data.get("income", 2.0))
	GameState.player_pokemon_id = str(data.get("player_pokemon", "embercub"))
	GameState.player_pokemon_level = int(data.get("player_level", 1))
	GameState.player_pokemon_stage = int(data.get("player_stage", 1))
	GameState.player_hp = int(data.get("player_hp", 100))
	GameState.recruited.clear()
	for id in data.get("recruited", []):
		GameState.recruited.append(str(id))
	GameState.occupied_bases.clear()
	for point in data.get("occupied_bases", []):
		if point is Dictionary:
			GameState.occupied_bases.append(Vector2i(int(point.get("x", 0)), int(point.get("y", 0))))
	GameState.buildings = data.get("buildings", {})
	GameState.health_care = data.get("health_care", [])
	GameState.settings = data.get("settings", {"music": 70, "sfx": 80, "quality": "balanced"})
	GameState.match_time = float(data.get("match_time", 0.0))
	GameState.player_purchases = int(data.get("player_purchases", 0))
	GameState.player_purchase_cycle = int(data.get("player_purchase_cycle", 1))
	GameState.gold_changed.emit(GameState.gold)
	GameState.pokemon_changed.emit()
	return true
