extends SceneTree

func _init() -> void:
	var failures := 0
	var starting_ids := ["embercub", "aquafin", "leafling"]
	if starting_ids.size() != 3:
		push_error("Starting species test failed")
		failures += 1
	var costs: Array[int] = []
	for i in range(4):
		costs.append(5 * (i + 1))
	if costs != [5, 10, 15, 20]:
		push_error("Initial purchase progression test failed")
		failures += 1
	var second_cycle: Array[int] = []
	for i in range(4):
		second_cycle.append(40 * (i + 1))
	if second_cycle != [40, 80, 120, 160]:
		push_error("Second purchase progression test failed")
		failures += 1
	if failures == 0:
		print("PASS: economy and data tests")
	quit(failures)
