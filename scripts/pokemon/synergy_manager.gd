extends Node

const DATA_PATH := "res://data/synergy/combinations.json"

var combinations: Array[Dictionary] = []

func _ready() -> void:
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open synergy data: %s" % DATA_PATH)
		return
	var parsed := JSON.new()
	if parsed.parse(file.get_as_text()) != OK:
		push_error("Invalid synergy data: %s" % parsed.get_error_message())
		return
	if not parsed.data is Dictionary or not parsed.data.get("combinations", []) is Array:
		push_error("Invalid synergy data: combinations must be an array")
		return
	for entry in parsed.data.combinations:
		if entry is Dictionary and entry.get("types", []) is Array:
			combinations.append(entry)

func active_for_types(types: Array[String]) -> Array[Dictionary]:
	var active: Array[Dictionary] = []
	for combination in combinations:
		var required: Array = combination.get("types", [])
		var matches := true
		for required_type in required:
			if not types.has(str(required_type)):
				matches = false
				break
		if matches:
			active.append(combination)
	return active

func active_for_team(team: int) -> Array[Dictionary]:
	var types: Array[String] = []
	if team == 0:
		var game_state := get_node_or_null("/root/GameState")
		if game_state != null:
			_add_type(types, str(game_state.player_pokemon_id))
	for unit in get_tree().get_nodes_in_group("combat_units"):
		if unit.team == team and unit.hp > 0:
			_add_type(types, unit.species_id)
	return active_for_types(types)

func attack_multiplier(team: int) -> float:
	var multiplier := 1.0
	for synergy in active_for_team(team):
		multiplier += float(synergy.get("attack_bonus", 0.0))
	return multiplier

func _add_type(types: Array[String], species_id: String) -> void:
	var database := get_node_or_null("/root/PokemonDatabase")
	if database == null:
		return
	var data: Dictionary = database.get_species(species_id)
	var species_type := str(data.get("type", ""))
	if not species_type.is_empty() and not types.has(species_type):
		types.append(species_type)
