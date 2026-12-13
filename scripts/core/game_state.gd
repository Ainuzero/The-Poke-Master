extends Node

const ProgressionRules = preload("res://scripts/core/progression_rules.gd")
const BALANCE_PATH := "res://data/configuration/balance.json"

signal gold_changed(value: int)
signal pokemon_changed

var save_version := 2
var gold := 120
var coin := 0
var income_per_second := 0.0
var match_population := 50
var player_pokemon_id := "embercub"
var player_pokemon_level := 1
var player_pokemon_stage := 1
var player_hp := 100
var recruited: Array[String] = []
var recruited_records: Array[Dictionary] = []
var occupied_bases: Array[Vector2i] = []
var discovered_bases: Array[String] = []
var base_state: Dictionary = {}
var buildings: Dictionary = {}
var health_care: Array[Dictionary] = []
var fog_explored: Array[Vector2i] = []
var settings := {"music": 70, "sfx": 80, "quality": "balanced"}
var balance_config: Dictionary = {}

var income_accumulator := 0.0
var match_time := 0.0
var player_purchases := 0
var player_purchase_cycle := 1
var has_active_save := false
var current_map_id := "starter_arena"
var player_position := Vector2(500, 620)
var landing_pending := false
var autosave_accumulator := 0.0
const AUTOSAVE_INTERVAL := 60.0
const MAX_TEAM_SIZE := 12

func _ready() -> void:
	var file := FileAccess.open(BALANCE_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open balance configuration: %s" % BALANCE_PATH)
		return
	var parsed := JSON.new()
	if parsed.parse(file.get_as_text()) != OK:
		push_error("Invalid balance configuration: %s" % parsed.get_error_message())
		return
	if not parsed.data is Dictionary:
		push_error("Invalid balance configuration: expected an object")
		return
	balance_config = parsed.data
	for key in [
		"match_population", "starting_gold", "base_income_per_second",
		"occupied_base_income_per_second", "gym_cost", "health_care_cost",
		"purchase_base_cost", "second_cycle_base_cost", "third_cycle_base_cost",
		"purchases_per_cycle", "health_care_registration_chance", "vision_radius",
		"movement_speed", "revival_base_chance", "revival_level_bonus",
		"revival_stage_bonus", "revival_max_chance", "revival_base_cost",
		"enemy_reward_base", "enemy_reward_per_level"
	]:
		if not balance_config.has(key) or not (
			balance_config[key] is int or balance_config[key] is float
		):
			push_error("Invalid balance configuration value: %s" % key)
			return
	match_population = int(balance_config.match_population)

func reset_new_game(pokemon_id: String) -> void:
	if not PokemonDatabase.species.has(pokemon_id):
		push_error("Cannot start a new game with unknown species: %s" % pokemon_id)
		return
	player_pokemon_id = pokemon_id
	player_pokemon_level = 1
	player_pokemon_stage = 1
	player_hp = 100
	gold = int(balance_config.get("starting_gold", 120))
	coin = 0
	income_per_second = 0.0
	recruited.clear()
	recruited_records.clear()
	occupied_bases.clear()
	discovered_bases.clear()
	base_state.clear()
	buildings.clear()
	health_care.clear()
	fog_explored.clear()
	match_time = 0.0
	income_accumulator = 0.0
	player_purchases = 0
	player_purchase_cycle = 1
	current_map_id = "starter_arena"
	player_position = Vector2(500, 620)
	landing_pending = true
	has_active_save = true
	autosave_accumulator = 0.0
	gold_changed.emit(gold)
	pokemon_changed.emit()

func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	gold_changed.emit(gold)

func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true

func recruit(pokemon_id: String, cost: int) -> bool:
	if not PokemonDatabase.species.has(pokemon_id) or recruited.size() >= MAX_TEAM_SIZE:
		return false
	if not spend_gold(cost):
		return false
	return register_recruited(pokemon_id)

func register_recruited(pokemon_id: String, level: int = 1, stage: int = 0) -> bool:
	if not PokemonDatabase.species.has(pokemon_id) or recruited.size() >= MAX_TEAM_SIZE:
		return false
	var species: Dictionary = PokemonDatabase.get_species(pokemon_id)
	var actual_stage := stage if stage > 0 else int(species.get("stage", 1))
	recruited.append(pokemon_id)
	recruited_records.append({
		"species_id": pokemon_id,
		"level": maxi(1, level),
		"stage": maxi(1, actual_stage),
		"purchases": 0,
		"cycle": 1
	})
	pokemon_changed.emit()
	return true

func purchase_recruited(index: int) -> bool:
	if index < 0 or index >= recruited_records.size():
		return false
	var record: Dictionary = recruited_records[index]
	var species_id := str(record.get("species_id", ""))
	var species := PokemonDatabase.get_species(species_id)
	if species.is_empty():
		return false
	var cycle := int(record.get("cycle", 1))
	var purchases := int(record.get("purchases", 0))
	if not spend_gold(progression_purchase_cost(cycle, purchases)):
		return false
	record["purchases"] = purchases + 1
	record["level"] = int(record.get("level", 1)) + 1
	if int(record["purchases"]) >= purchases_per_cycle():
		var next_species := ProgressionRules.next_evolution(
			species.get("evolution", []), int(record.get("stage", 1))
		)
		if not next_species.is_empty():
			record["species_id"] = next_species
			record["stage"] = int(record.get("stage", 1)) + 1
		record["level"] = 1
		record["purchases"] = 0
		record["cycle"] = cycle + 1
	recruited_records[index] = record
	recruited[index] = str(record["species_id"])
	pokemon_changed.emit()
	return true

func evolve_player() -> bool:
	var species = PokemonDatabase.get_species(player_pokemon_id)
	if species.is_empty():
		return false
	var cost := progression_purchase_cost(player_purchase_cycle, player_purchases)
	if not spend_gold(cost):
		return false
	player_purchases += 1
	player_pokemon_level += 1
	if player_purchases >= purchases_per_cycle():
		var evolutions: Array = species.get("evolution", [])
		var next_species := ProgressionRules.next_evolution(evolutions, player_pokemon_stage)
		if not next_species.is_empty():
			player_pokemon_id = next_species
			player_pokemon_stage += 1
		player_pokemon_level = 1
		player_purchases = 0
		player_purchase_cycle += 1
	pokemon_changed.emit()
	return true

func progression_purchase_cost(cycle: int, purchase_index: int) -> int:
	return ProgressionRules.purchase_cost(
		cycle,
		purchase_index,
		int(balance_config.get("purchase_base_cost", 5)),
		int(balance_config.get("second_cycle_base_cost", 40)),
		int(balance_config.get("third_cycle_base_cost", 320)),
		purchases_per_cycle()
	)

func purchases_per_cycle() -> int:
	return maxi(1, int(balance_config.get("purchases_per_cycle", 4)))

func occupy_base(base_id: String, position: Vector2i) -> bool:
	var state: Dictionary = base_state.get(base_id, {})
	if str(state.get("owner", "neutral")) != "neutral":
		return false
	var first_base := occupied_bases.is_empty()
	state["owner"] = "player"
	state["position"] = {"x": position.x, "y": position.y}
	state["gym"] = false
	state["health_care"] = false
	base_state[base_id] = state
	if not occupied_bases.has(position):
		occupied_bases.append(position)
	var income_key := "base_income_per_second" if first_base else "occupied_base_income_per_second"
	var income_rate := float(balance_config.get(income_key, 2.0))
	income_per_second += income_rate
	return true

func discover_base(base_id: String) -> bool:
	if base_id.is_empty() or discovered_bases.has(base_id):
		return false
	discovered_bases.append(base_id)
	var state: Dictionary = base_state.get(base_id, {})
	state["discovered"] = true
	base_state[base_id] = state
	return true

func mark_fog_explored(cell: Vector2i) -> void:
	if not fog_explored.has(cell):
		fog_explored.append(cell)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	match_time += delta
	income_accumulator += income_per_second * delta
	if income_accumulator >= 1.0:
		var income := int(floor(income_accumulator))
		income_accumulator -= float(income)
		add_gold(income)
	if has_active_save:
		autosave_accumulator += delta
		if autosave_accumulator >= AUTOSAVE_INTERVAL:
			autosave_accumulator = 0.0
			SaveSystem.save_game()

func _notification(what: int) -> void:
	if has_active_save and (
		what == NOTIFICATION_APPLICATION_PAUSED
		or what == NOTIFICATION_WM_CLOSE_REQUEST
	):
		SaveSystem.save_game()
