extends SceneTree

const ProgressionRules = preload("res://scripts/core/progression_rules.gd")
const SynergyManagerScript = preload("res://scripts/pokemon/synergy_manager.gd")

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var failures := 0
	var costs: Array[int] = []
	for i in range(4):
		costs.append(ProgressionRules.purchase_cost(1, i))
	if costs != [5, 10, 15, 20]:
		push_error("Initial purchase progression test failed")
		failures += 1
	var second_cycle: Array[int] = []
	for i in range(4):
		second_cycle.append(ProgressionRules.purchase_cost(2, i))
	if second_cycle != [40, 80, 120, 160]:
		push_error("Second purchase progression test failed")
		failures += 1
	if ProgressionRules.purchase_cost(2, 1, 7, 30, 200, 4) != 60:
		push_error("Configurable purchase pricing test failed")
		failures += 1
	var third_cycle: Array[int] = []
	for i in range(4):
		third_cycle.append(ProgressionRules.purchase_cost(3, i))
	if third_cycle != [320, 640, 960, 1280]:
		push_error("Third purchase progression test failed")
		failures += 1
	if ProgressionRules.next_evolution(["embercub", "blazepaw"], 1) != "blazepaw":
		push_error("Available evolution lookup test failed")
		failures += 1
	if not ProgressionRules.next_evolution(["blazepaw"], 2).is_empty():
		push_error("Maximum evolution guard test failed")
		failures += 1
	var synergy_manager = SynergyManagerScript.new()
	synergy_manager._ready()
	var fire_grass: Array[Dictionary] = synergy_manager.active_for_types(["Fire", "Grass"])
	if fire_grass.is_empty() or str(fire_grass[0].get("name", "")) != "Wildfire Pact":
		push_error("Data-driven synergy test failed")
		failures += 1
	synergy_manager.free()
	if failures == 0:
		print("PASS: progression, synergy, and data tests")
	quit(failures)
