extends Node

var species: Dictionary = {
	"embercub": {
		"name": "Embercub", "type": "Fire", "role": "Attacker",
		"level": 1, "stage": 1, "max_stage": 2, "cost": 5,
		"stats": {"hp": 90, "attack": 15, "defense": 8, "speed": 12},
		"skill": "Flame Pounce", "description": "A brave grassland hunter.",
		"evolution": ["embercub", "blazepaw"], "strength": "Grass", "weakness": "Water"
	},
	"aquafin": {
		"name": "Aquafin", "type": "Water", "role": "Balanced",
		"level": 1, "stage": 1, "max_stage": 2, "cost": 5,
		"stats": {"hp": 100, "attack": 12, "defense": 12, "speed": 9},
		"skill": "Wave Dash", "description": "A swift lake guardian.",
		"evolution": ["aquafin", "tidelt"], "strength": "Fire", "weakness": "Grass"
	},
	"leafling": {
		"name": "Leafling", "type": "Grass", "role": "Support",
		"level": 1, "stage": 1, "max_stage": 2, "cost": 5,
		"stats": {"hp": 88, "attack": 11, "defense": 10, "speed": 11},
		"skill": "Vine Snap", "description": "A nimble forest companion.",
		"evolution": ["leafling", "bloomhorn"], "strength": "Water", "weakness": "Fire"
	},
	"blazepaw": {
		"name": "Blazepaw", "type": "Fire", "role": "Attacker", "stage": 2,
		"stats": {"hp": 125, "attack": 21, "defense": 12, "speed": 16},
		"skill": "Cinder Rush", "cost": 40, "evolution": ["blazepaw"], "strength": "Grass", "weakness": "Water"
	},
	"tidelt": {
		"name": "Tidelt", "type": "Water", "role": "Tank", "stage": 2,
		"stats": {"hp": 140, "attack": 17, "defense": 18, "speed": 11},
		"skill": "Tidal Guard", "cost": 40, "evolution": ["tidelt"], "strength": "Fire", "weakness": "Grass"
	},
	"bloomhorn": {
		"name": "Bloomhorn", "type": "Grass", "role": "Support", "stage": 2,
		"stats": {"hp": 125, "attack": 16, "defense": 15, "speed": 13},
		"skill": "Petal Pulse", "cost": 40, "evolution": ["bloomhorn"], "strength": "Water", "weakness": "Fire"
	}
}

func get_species(id: String) -> Dictionary:
	return species.get(id, {})

func starting_species() -> Array[String]:
	return ["embercub", "aquafin", "leafling"]

func gym_options(gym_index: int) -> Array[String]:
	match gym_index % 3:
		0: return ["embercub", "aquafin", "leafling"]
		1: return ["blazepaw", "tidelt", "bloomhorn"]
		_: return ["leafling", "embercub", "aquafin"]

func recruitment_cost(id: String, level: int = 1, stage: int = 1) -> int:
	var data := get_species(id)
	if data.is_empty():
		return 999
	var base := int(data.get("cost", 5))
	if base <= 5:
		return 5 * level
	return int(base * pow(2.0, stage - 1))
