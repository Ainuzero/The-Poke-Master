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
	_expect(
		ProjectSettings.get_setting("display/window/handheld/orientation") == 0,
		"Android launches in normal landscape orientation"
	)
	_expect(world.y_sort_enabled, "world entities use Y-based depth sorting")
	_expect(
		world.get_node("WorldMap/Paths").z_index < 0,
		"terrain paths render below buildings and characters"
	)
	_expect(
		world.get("joystick_knob").size == Vector2(240, 240),
		"touch movement control has a large landscape hit area"
	)
	_expect(
		world.get("interaction_button").custom_minimum_size.y >= 72,
		"action buttons have a large touch target"
	)
	var status_button := _find_button(world.get("ui_root"), "STATUS")
	var menu_button := _find_button(world.get("ui_root"), "MENU")
	_expect(
		status_button != null
		and menu_button != null
		and not status_button.get_global_rect().intersects(menu_button.get_global_rect()),
		"right-side action buttons do not overlap"
	)

	world.set_process(false)
	world._change_zoom(0.15)
	_expect(world.camera.zoom.x > 1.0, "camera zooms in")
	world._change_zoom(100.0)
	_expect(is_equal_approx(world.camera.zoom.x, 2.0), "camera zoom-in is capped")
	world._change_zoom(-100.0)
	_expect(is_equal_approx(world.camera.zoom.x, 0.75), "camera zoom-out is capped")
	var joystick: Control = world.get("joystick_knob")
	world._update_joystick(joystick.size / 2.0 + Vector2(200, 0))
	_expect(
		is_equal_approx(world.get("joystick_value").length(), 72.0),
		"large joystick input remains clamped to its travel radius"
	)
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
	GameState.gold = 500
	var gym_cost := int(GameState.balance_config.get("gym_cost", 50))
	world._build_gym("north_camp")
	_expect(world._base_definition("north_camp").gym, "building a Gym updates the outpost")
	_expect(
		int(GameState.gold) == 500 - gym_cost,
		"building a Gym charges the configured price exactly once"
	)
	_expect(
		GameState.buildings.get("north_camp", []).has("gym"),
		"Gym construction is recorded for saves"
	)
	_expect(
		bool(GameState.base_state.get("north_camp", {}).get("gym", false)),
		"Gym construction is stored in the base save state"
	)
	_expect(bool(base_node.get("gym")), "the built Gym is visible on the base")
	var post_build_gold := GameState.gold
	world._build_gym("north_camp")
	_expect(
		int(GameState.gold) == post_build_gold,
		"attempting to build an existing Gym does not charge again"
	)
	var care_cost := int(GameState.balance_config.get("health_care_cost", 70))
	world._build_health_care("north_camp")
	_expect(
		bool(GameState.base_state.get("north_camp", {}).get("health_care", false))
		and bool(base_node.get("health_care")),
		"Health Care construction updates save state and base visuals"
	)
	_expect(
		int(GameState.gold) == post_build_gold - care_cost,
		"Health Care charges its configured price"
	)
	world._open_build()
	var management_buttons: Array[Node] = world.get("panel").find_children(
		"*", "Button", true, false
	)
	var has_gym_action := false
	var has_care_action := false
	for button in management_buttons:
		has_gym_action = has_gym_action or button.text == "OPEN GYM / RECRUIT"
		has_care_action = has_care_action or button.text == "OPEN HEALTH CARE"
	_expect(
		has_gym_action and has_care_action,
		"built facilities remain accessible from the outpost management menu"
	)

	if failures == 0:
		print("PASS: orientation, world, touch controls, zoom, collision, bases, and construction")
	await get_tree().create_timer(2.5).timeout
	world.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	push_error("Integration test failed: %s" % message)
	failures += 1

func _find_button(root: Node, text: String) -> Button:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.text == text:
			return button
	return null
