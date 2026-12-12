extends Node

signal gold_changed(value: int)
signal pokemon_changed

var save_version := 1
var gold := 120
var coin := 0
var income_per_second := 2.0
var match_population := 50
var player_pokemon_id := "embercub"
var player_pokemon_level := 1
var player_pokemon_stage := 1
var player_hp := 100
var recruited: Array[String] = []
var occupied_bases: Array[Vector2i] = [Vector2i(-1, -1)]
var buildings: Dictionary = {}
var health_care: Array[Dictionary] = []
var fog_explored: Array[Vector2i] = []
var settings := {"music": 70, "sfx": 80, "quality": "balanced"}

var income_accumulator := 0.0
var match_time := 0.0
var player_purchases := 0
var player_purchase_cycle := 1

func reset_new_game(pokemon_id: String) -> void:
	player_pokemon_id = pokemon_id
	player_pokemon_level = 1
	player_pokemon_stage = 1
	player_hp = 100
	gold = 120
	coin = 0
	income_per_second = 2.0
	recruited.clear()
	occupied_bases = [Vector2i(-1, -1)]
	buildings.clear()
	health_care.clear()
	fog_explored.clear()
	match_time = 0.0
	player_purchases = 0
	player_purchase_cycle = 1
	gold_changed.emit(gold)
	pokemon_changed.emit()

func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)

func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true

func recruit(pokemon_id: String, cost: int) -> bool:
	if recruited.size() >= 12:
		return false
	if not spend_gold(cost):
		return false
	recruited.append(pokemon_id)
	pokemon_changed.emit()
	return true

func evolve_player() -> bool:
	var species = PokemonDatabase.get_species(player_pokemon_id)
	if species == null:
		return false
	if player_purchases < 4:
		var cycle_base := 5
		if player_purchase_cycle == 2:
			cycle_base = 40
		elif player_purchase_cycle >= 3:
			cycle_base = int(320 * pow(2.0, player_purchase_cycle - 3))
		var cost := cycle_base * (player_purchases + 1)
		if not spend_gold(cost):
			return false
		player_purchases += 1
		player_pokemon_level += 1
		pokemon_changed.emit()
		return true
	var evolutions: Array = species.get("evolution", [])
	if player_pokemon_stage < evolutions.size() and evolutions.size() > 1:
		player_pokemon_stage += 1
		player_pokemon_id = evolutions[player_pokemon_stage - 1]
		player_pokemon_level = 1
		player_purchases = 0
		player_purchase_cycle += 1
		pokemon_changed.emit()
		return true
	player_pokemon_level = 1
	player_purchases = 0
	player_purchase_cycle += 1
	pokemon_changed.emit()
	return true

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	match_time += delta
	income_accumulator += income_per_second * delta
	if income_accumulator >= 1.0:
		var income := int(floor(income_accumulator))
		income_accumulator -= float(income)
		add_gold(income)
