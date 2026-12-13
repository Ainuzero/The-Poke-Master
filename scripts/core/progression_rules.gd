extends RefCounted

static func purchase_cost(
	cycle: int,
	purchase_index: int,
	base_cost: int = 5,
	second_cycle_cost: int = 40,
	third_cycle_cost: int = 320,
	cycle_size: int = 4
) -> int:
	cycle = maxi(1, cycle)
	cycle_size = maxi(1, cycle_size)
	purchase_index = clampi(purchase_index, 0, cycle_size - 1)
	var cycle_base := base_cost
	if cycle == 2:
		cycle_base = second_cycle_cost
	elif cycle >= 3:
		cycle_base = mini(
			1_000_000_000,
			int(float(third_cycle_cost) * pow(2.0, mini(cycle - 3, 21)))
		)
	return cycle_base * (purchase_index + 1)

static func next_evolution(evolution_line: Array, current_stage: int) -> String:
	var next_stage := current_stage + 1
	if evolution_line.size() <= 1 or next_stage > evolution_line.size():
		return ""
	return str(evolution_line[next_stage - 1])
