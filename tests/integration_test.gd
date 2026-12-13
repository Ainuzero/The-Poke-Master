extends Node

var failures := 0

func _ready() -> void:
	call_deferred("_run_integration_tests")

func _run_integration_tests() -> void:
	var world: Node2D = load("res://scenes/gameplay.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	var player: CharacterBody2D = world.get_node("Player")
	_expect(
		world.get_node_or_null("WorldMap/Ground") is TileMapLayer,
		"world creates its TileMapLayer ground"
	)
	_expect(
		not get_tree().get_nodes_in_group("interactables").is_empty(),
		"world registers NPCs and bases as interactables"
	)

	world.set_process(false)
	player.set_input(Vector2.RIGHT)
	for _frame in range(20):
		await get_tree().physics_frame
	_expect(player.position.x > 500.0, "player moves with directional input")

	player.set_input(Vector2.ZERO)
	player.position = Vector2(1190, 300)
	player.set_input(Vector2.RIGHT)
	for _frame in range(45):
		await get_tree().physics_frame
	_expect(player.position.x < 1216.0, "river collision blocks player movement")

	player.set_input(Vector2.ZERO)
	player.position = Vector2(420, 520)
	world._update_interaction_prompt()
	_expect(GameState.discovered_bases.has("north_camp"), "nearby base is discovered")
	world._interact()
	_expect(world.get("panel") != null, "base interaction opens a confirmation panel")
	world._occupy_base("north_camp")
	_expect(
		str(world._base_definition("north_camp").get("owner", "")) == "player",
		"base occupation updates its world definition"
	)
	_expect(
		str(GameState.base_state.get("north_camp", {}).get("owner", "")) == "player",
		"base occupation updates persistent game state"
	)
	var base_node: Node = world.get("base_nodes").get("north_camp")
	_expect(str(base_node.get("faction_owner")) == "player", "base scene reflects ownership")

	if failures == 0:
		print("PASS: world, movement, collision, discovery, and occupation integration tests")
	await get_tree().create_timer(2.5).timeout
	world.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	push_error("Integration test failed: %s" % message)
	failures += 1
