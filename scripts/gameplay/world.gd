extends Node2D

const MAP_SIZE := Vector2(2048, 1152)
const WORLD_MAP_SCENE: PackedScene = preload("res://scenes/gameplay/world_map.tscn")
const BASE_SCENE: PackedScene = preload("res://scenes/gameplay/base_location.tscn")
const NPC_SCENE: PackedScene = preload("res://scenes/gameplay/npc.tscn")
const UI_THEME_FACTORY = preload("res://scripts/ui/theme_factory.gd")
const PRESS_START_FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")
const PUNY_NPC_SPRITES: Array[Texture2D] = [
	preload("res://assets/characters/puny/Warrior-Red.png"),
	preload("res://assets/characters/puny/Mage-Cyan.png"),
	preload("res://assets/characters/puny/Archer-Green.png"),
	preload("res://assets/characters/puny/Soldier-Yellow.png")
]
const FOG_LAYER_SCRIPT = preload("res://scripts/gameplay/fog_layer.gd")
const JOYSTICK_SIZE := Vector2(240, 240)
const JOYSTICK_RADIUS := 108.0
const JOYSTICK_TRAVEL := 72.0
const MIN_CAMERA_ZOOM := 0.75
const MAX_CAMERA_ZOOM := 2.0
const CAMERA_ZOOM_STEP := 0.15

var player: CharacterBody2D
var camera: Camera2D
var joystick_knob: Control
var joystick_value := Vector2.ZERO
var hud: CanvasLayer
var ui_root: Control
var gold_label: Label
var objective_label: Label
var interaction_prompt: Label
var interaction_button: Button
var build_button: Button
var health_bar: ProgressBar
var minimap: Control
var interaction_target: Node2D
var panel: PanelContainer
var base_nodes: Dictionary = {}
var bases := [
	{"id": "north_camp", "name": "North Outpost", "pos": Vector2(420, 520), "owner": "neutral", "gym": false},
	{"id": "ridge_camp", "name": "Ridge Outpost", "pos": Vector2(1020, 280), "owner": "enemy", "gym": true},
	{"id": "lake_camp", "name": "Lake Outpost", "pos": Vector2(1580, 780), "owner": "neutral", "gym": false},
	{"id": "south_camp", "name": "South Outpost", "pos": Vector2(760, 900), "owner": "neutral", "gym": false}
]
var enemies_spawned := false

func _ready() -> void:
	randomize()
	y_sort_enabled = true
	_restore_base_state()
	_create_world()
	_create_player()
	_create_enemies()
	_create_ui()
	player.footstep.connect(func(): AudioManager.play_sfx("footstep"))
	get_tree().paused = false
	if GameState.landing_pending:
		_show_landing_intro()

func _create_world() -> void:
	var world_map := WORLD_MAP_SCENE.instantiate()
	world_map.name = "WorldMap"
	add_child(world_map)
	_create_bases()
	_create_npcs()
	var fog: Node2D = FOG_LAYER_SCRIPT.new()
	fog.name = "FogLayer"
	fog.z_index = 10
	add_child(fog)

func _create_bases() -> void:
	for definition in bases:
		var base: Node2D = BASE_SCENE.instantiate()
		base.configure(definition, GameState.base_state.get(str(definition.id), {}))
		base.discovered.connect(_on_base_discovered)
		base_nodes[str(definition.id)] = base
		add_child(base)

func _create_npcs() -> void:
	var definitions := [
		{
			"name": "Rin",
			"sprite": PUNY_NPC_SPRITES[0],
			"start": Vector2(640, 620),
			"route": [Vector2(640, 620), Vector2(704, 620), Vector2(704, 668)],
			"dialogue": "The dirt trail leads to the northern outpost."
		},
		{
			"name": "Sora",
			"sprite": PUNY_NPC_SPRITES[1],
			"start": Vector2(1320, 448),
			"route": [Vector2(1320, 448), Vector2(1384, 448), Vector2(1384, 496)],
			"dialogue": "Water blocks the trail. Look for a bridge."
		},
		{
			"name": "Vale",
			"sprite": PUNY_NPC_SPRITES[2],
			"start": Vector2(720, 816),
			"route": [Vector2(720, 816), Vector2(784, 816), Vector2(784, 864)],
			"dialogue": "Outposts can be occupied when you get close."
		}
	]
	for definition in definitions:
		var route: Array[Vector2] = []
		for waypoint in definition.route:
			route.append(waypoint)
		var npc: CharacterBody2D = NPC_SCENE.instantiate()
		npc.configure(
			definition.sprite,
			definition.name,
			definition.start,
			route,
			definition.dialogue
		)
		add_child(npc)

func _create_player() -> void:
	player = load("res://scripts/player/player.gd").new()
	player.name = "Player"
	player.position = GameState.player_position
	add_child(player)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.limit_smoothed = true
	camera.offset = Vector2(0, -24)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP_SIZE.x)
	camera.limit_bottom = int(MAP_SIZE.y)
	camera.zoom = Vector2.ONE
	player.add_child(camera)

func _create_enemies() -> void:
	for i in range(10):
		var unit: CharacterBody2D = load("res://scripts/gameplay/unit.gd").new()
		unit.name = "Unit%d" % i
		unit.add_to_group("combat_units")
		unit.position = Vector2(760 + i * 90, 240 + (i % 4) * 170)
		unit.team = 1 if i % 2 == 0 else 2
		add_child(unit)
		unit.setup(["embercub", "aquafin", "leafling"][i % 3], unit.team, 1 + i % 3)
		unit.defeated.connect(_enemy_defeated)
	if not GameState.recruited.is_empty():
		for i in range(GameState.recruited.size()):
			_create_recruited(GameState.recruited[i], i)
	enemies_spawned = true

func _create_recruited(id: String, i: int) -> void:
	var unit: CharacterBody2D = load("res://scripts/gameplay/unit.gd").new()
	unit.add_to_group("combat_units")
	unit.position = player.position + Vector2(i * 30 - 30, 40)
	unit.team = 0
	add_child(unit)
	var record: Dictionary = GameState.recruited_records[i]
	unit.setup(
		str(record.get("species_id", id)),
		0,
		int(record.get("level", 1)),
		i
	)
	unit.defeated.connect(_ally_defeated)

func _create_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.theme = UI_THEME_FACTORY.create_theme()
	ui_root.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(ui_root)

	var top := PanelContainer.new()
	top.anchor_left = 0.02
	top.anchor_right = 0.56
	top.anchor_top = 0.02
	top.anchor_bottom = 0.18
	ui_root.add_child(top)
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 2)
	top.add_child(top_box)
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 8)
	top_box.add_child(status_row)
	var hp_label := Label.new()
	hp_label.text = "HP"
	status_row.add_child(hp_label)
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(100, 18)
	health_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	health_bar.max_value = 100
	health_bar.value = GameState.player_hp
	status_row.add_child(health_bar)
	gold_label = Label.new()
	gold_label.text = "G %d (+%.1f/s)" % [GameState.gold, GameState.income_per_second]
	gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_row.add_child(gold_label)
	objective_label = Label.new()
	objective_label.text = "Explore to discover an outpost"
	objective_label.add_theme_font_size_override("font_size", 12)
	top_box.add_child(objective_label)
	GameState.gold_changed.connect(_on_gold_changed)
	GameState.pokemon_changed.connect(_on_player_state_changed)

	minimap = Control.new()
	minimap.anchor_left = 0.78
	minimap.anchor_right = 0.98
	minimap.anchor_top = 0.02
	minimap.anchor_bottom = 0.18
	minimap.draw.connect(func(): _draw_minimap(minimap))
	ui_root.add_child(minimap)

	var joystick := Control.new()
	joystick.anchor_top = 1.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 20
	joystick.offset_right = 20 + JOYSTICK_SIZE.x
	joystick.offset_top = -20 - JOYSTICK_SIZE.y
	joystick.offset_bottom = -20
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	joystick.gui_input.connect(_on_joystick_input)
	joystick.draw.connect(func(): _draw_joystick(joystick))
	ui_root.add_child(joystick)
	joystick_knob = joystick

	interaction_prompt = Label.new()
	interaction_prompt.anchor_left = 0.30
	interaction_prompt.anchor_right = 0.70
	interaction_prompt.anchor_top = 1.0
	interaction_prompt.anchor_bottom = 1.0
	interaction_prompt.offset_top = -82
	interaction_prompt.offset_bottom = -50
	interaction_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_prompt.visible = false
	ui_root.add_child(interaction_prompt)

	interaction_button = _add_action("A  INTERACT", 128, _interact)
	build_button = _add_action("BUILD", 108, _open_build)
	build_button.visible = false
	_add_action("STATUS", 108, _open_status)
	_add_action("MENU", 108, _pause)
	_add_zoom_controls()

func _add_action(text: String, width: float, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.custom_minimum_size = Vector2(width, 76)
	var left_offset := -132.0
	var top_offset := -188.0
	var right_offset := -24.0
	if text.contains("INTERACT"):
		left_offset = -272.0
		right_offset = -144.0
		top_offset = -104.0
	elif text == "BUILD":
		left_offset = -132.0
		top_offset = -104.0
	elif text == "STATUS":
		left_offset = -272.0
		right_offset = -164.0
	button.offset_left = left_offset
	button.offset_right = right_offset
	button.offset_top = top_offset
	button.offset_bottom = top_offset + 76
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(callback)
	button.pressed.connect(func(): AudioManager.play_sfx("ui_click"))
	ui_root.add_child(button)
	return button

func _add_zoom_controls() -> void:
	for index in range(2):
		var button := Button.new()
		button.text = "+" if index == 0 else "-"
		button.anchor_left = 1.0
		button.anchor_right = 1.0
		button.anchor_top = 0.22
		button.anchor_bottom = 0.22
		button.offset_left = -92
		button.offset_right = -20
		button.offset_top = index * 82
		button.offset_bottom = index * 82 + 72
		button.custom_minimum_size = Vector2(72, 72)
		button.add_theme_font_size_override("font_size", 24)
		button.pressed.connect(_change_zoom.bind(CAMERA_ZOOM_STEP if index == 0 else -CAMERA_ZOOM_STEP))
		button.pressed.connect(func(): AudioManager.play_sfx("ui_click"))
		ui_root.add_child(button)

func _change_zoom(amount: float) -> void:
	if camera == null:
		return
	var zoom_level := clampf(camera.zoom.x + amount, MIN_CAMERA_ZOOM, MAX_CAMERA_ZOOM)
	camera.zoom = Vector2(zoom_level, zoom_level)

func _on_gold_changed(value: int) -> void:
	gold_label.text = "G %d (+%.1f/s)" % [value, GameState.income_per_second]

func _on_player_state_changed() -> void:
	if health_bar != null:
		health_bar.value = GameState.player_hp

func _draw_minimap(control: Control) -> void:
	control.draw_rect(Rect2(Vector2.ZERO, control.size), Color("26372c"))
	control.draw_rect(Rect2(Vector2(2, 2), control.size - Vector2(4, 4)), Color("477c49"))
	for base in bases:
		if not bool(base.get("discovered", false)):
			continue
		var point := Vector2(base.pos.x / MAP_SIZE.x, base.pos.y / MAP_SIZE.y) * control.size
		var color := Color("f0d978")
		if base.owner == "player":
			color = Color("76d8e5")
		elif base.owner == "enemy":
			color = Color("e76e5a")
		control.draw_rect(Rect2(point - Vector2(2, 2), Vector2(5, 5)), color)
	if player != null:
		var player_point := Vector2(
			player.global_position.x / MAP_SIZE.x,
			player.global_position.y / MAP_SIZE.y
		) * control.size
		control.draw_circle(player_point, 3.0, Color("fff5cb"))
	control.draw_rect(Rect2(Vector2.ZERO, control.size), Color("d7c58b"), false, 2.0)

func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_update_joystick(event.position)
		else:
			joystick_value = Vector2.ZERO
			joystick_knob.queue_redraw()
	elif event is InputEventScreenDrag:
		_update_joystick(event.position)

func _update_joystick(local_position: Vector2) -> void:
	var center := joystick_knob.size / 2.0
	joystick_value = (local_position - center).limit_length(JOYSTICK_TRAVEL)
	joystick_knob.queue_redraw()

func _draw_joystick(control: Control) -> void:
	var center := control.size / 2.0
	control.draw_circle(center, JOYSTICK_RADIUS, Color(0.08, 0.12, 0.09, 0.78))
	control.draw_circle(center, JOYSTICK_RADIUS - 12, Color(0.76, 0.85, 0.69, 0.3))
	control.draw_circle(center + joystick_value, 40, Color("d7d6bd"))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and panel == null:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_change_zoom(CAMERA_ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_change_zoom(-CAMERA_ZOOM_STEP)
	if event is InputEventMagnifyGesture and panel == null:
		var zoom_level := clampf(camera.zoom.x * event.factor, MIN_CAMERA_ZOOM, MAX_CAMERA_ZOOM)
		camera.zoom = Vector2(zoom_level, zoom_level)
	if event.is_action_pressed("ui_accept") and panel == null:
		_interact()
	if event.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			_resume()
		elif panel != null:
			_close_panel()
		else:
			_pause()

func _process(_delta: float) -> void:
	var keyboard_value := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var value := joystick_value / 70.0
	if keyboard_value != Vector2.ZERO:
		value = keyboard_value
	if panel != null:
		value = Vector2.ZERO
	player.set_input(value)
	GameState.player_position = player.global_position
	_update_nearest_objective()
	_update_interaction_prompt()
	_player_auto_attack()
	minimap.queue_redraw()

var player_attack_cooldown := 0.0

func _player_auto_attack() -> void:
	player_attack_cooldown -= get_process_delta_time()
	var nearest: Node2D = null
	var nearest_distance := 48.0
	for unit in get_tree().get_nodes_in_group("combat_units"):
		if unit.team == 0 or unit.hp <= 0:
			continue
		var distance := player.global_position.distance_to(unit.global_position)
		if distance < nearest_distance:
			nearest = unit
			nearest_distance = distance
	if nearest != null and player_attack_cooldown <= 0:
		player_attack_cooldown = 0.8
		var data := PokemonDatabase.get_species(GameState.player_pokemon_id)
		var attack := int(data.stats.attack) + (GameState.player_pokemon_level - 1) * 2
		attack = int(attack * SynergyManager.attack_multiplier(0))
		nearest.take_damage(attack)

func _restore_base_state() -> void:
	for base in bases:
		var base_id := str(base.id)
		var saved: Dictionary = GameState.base_state.get(base_id, {})
		var discovered := GameState.discovered_bases.has(base_id)
		if not saved.is_empty():
			base.owner = str(saved.get("owner", base.owner))
			base.gym = bool(saved.get("gym", base.gym))
			base.health_care = bool(saved.get("health_care", base.health_care))
			discovered = bool(
				saved.get(
					"discovered",
					discovered or (saved.has("owner") and base.owner == "player")
				)
			)
		else:
			var base_position: Vector2 = base.pos
			for occupied in GameState.occupied_bases:
				if occupied == Vector2i(int(base_position.x), int(base_position.y)):
					base.owner = "player"
					discovered = true
					break
		base["discovered"] = discovered
		if discovered and not GameState.discovered_bases.has(base_id):
			GameState.discovered_bases.append(base_id)

func _update_nearest_objective() -> void:
	var known_neutral: Dictionary = {}
	for base in bases:
		if bool(base.get("discovered", false)) and base.owner == "neutral":
			known_neutral = base
			break
	if known_neutral.is_empty() and GameState.occupied_bases.is_empty():
		objective_label.text = "Objective: Explore to discover an outpost"
	elif not known_neutral.is_empty():
		objective_label.text = "Objective: Occupy a discovered outpost"
	else:
		objective_label.text = "Objective: Explore or develop your outposts"

func _nearby_base() -> Dictionary:
	for base in bases:
		if player.global_position.distance_to(base.pos) < 92:
			var base_id := str(base.id)
			if not bool(base.get("discovered", false)):
				base["discovered"] = true
				_on_base_discovered(base_id)
			return base
	return {}

func _interact() -> void:
	if interaction_target == null or not is_instance_valid(interaction_target):
		return
	if interaction_target.is_in_group("base_locations"):
		var base := _base_definition(str(interaction_target.get("base_id")))
		if base.is_empty():
			push_error("Nearby base is missing its world definition")
			return
		if base.owner == "neutral":
			_open_occupy_confirmation(base)
		elif base.owner == "player":
			_open_build()
		else:
			_notify("This outpost is controlled by an opposing faction.")
		return
	if interaction_target.has_method("interact"):
		AudioManager.play_sfx("panel_open")
		_notify(str(interaction_target.interact()))

func _update_interaction_prompt() -> void:
	var nearest: Node2D
	var nearest_distance := INF
	for candidate in get_tree().get_nodes_in_group("interactables"):
		if not is_instance_valid(candidate):
			continue
		var distance := player.global_position.distance_to(candidate.global_position)
		var range := 92.0 if candidate.is_in_group("base_locations") else 64.0
		if distance <= range and distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if nearest != null and nearest.is_in_group("base_locations"):
		var base_id := str(nearest.get("base_id"))
		var definition := _base_definition(base_id)
		if not definition.is_empty() and not bool(definition.get("discovered", false)):
			definition["discovered"] = true
			_on_base_discovered(base_id)
	interaction_target = nearest
	interaction_prompt.visible = nearest != null and panel == null
	interaction_button.visible = interaction_prompt.visible
	build_button.visible = false
	if not interaction_prompt.visible:
		return
	interaction_prompt.text = "[TAP] %s" % str(nearest.get_interaction_prompt())
	if nearest.is_in_group("base_locations"):
		var definition := _base_definition(str(nearest.get("base_id")))
		build_button.visible = definition.get("owner", "neutral") == "player"

func _base_definition(base_id: String) -> Dictionary:
	for base in bases:
		if str(base.id) == base_id:
			return base
	return {}

func _on_base_discovered(base_id: String) -> void:
	var base := _base_definition(base_id)
	if base.is_empty():
		push_error("Discovered unknown base: %s" % base_id)
		return
	base["discovered"] = true
	if GameState.discover_base(base_id):
		AudioManager.play_sfx("confirm")
		_notify("%s discovered" % str(base.get("name", "Outpost")))
	if minimap != null:
		minimap.queue_redraw()

func _open_occupy_confirmation(base: Dictionary) -> void:
	_close_panel()
	AudioManager.play_sfx("panel_open")
	panel = _create_centered_panel(Vector2(440, 250))
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "OUTPOST DISCOVERED"
	title.add_theme_font_override("font", PRESS_START_FONT)
	title.add_theme_font_size_override("font_size", 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var description := Label.new()
	description.text = "Occupy %s and establish a new outpost?" % str(base.get("name", "Outpost"))
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description)
	_panel_button(box, "OCCUPY", func(): _occupy_base(str(base.id)))
	_panel_button(box, "CANCEL", func():
		AudioManager.play_sfx("cancel")
		_close_panel()
	)
	ui_root.add_child(panel)

func _occupy_base(base_id: String) -> void:
	var base := _base_definition(base_id)
	if base.is_empty() or base.owner != "neutral":
		_notify("This outpost is no longer available.")
		return
	var position: Vector2 = base.pos
	var cell := Vector2i(int(position.x), int(position.y))
	if not GameState.occupy_base(base_id, cell):
		_notify("This outpost is no longer available.")
		return
	base.owner = "player"
	var location: Node = base_nodes.get(base_id)
	if location != null:
		location.set_faction_owner("player")
	AudioManager.play_sfx("base_occupied")
	_notify("%s occupied! Income increased." % str(base.get("name", "Outpost")))
	if minimap != null:
		minimap.queue_redraw()

func _show_landing_intro() -> void:
	player.set_controls_enabled(false)
	AudioManager.play_sfx("panel_open")
	panel = _create_centered_panel(Vector2(460, 270))
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "LANDING"
	title.add_theme_font_override("font", PRESS_START_FONT)
	title.add_theme_font_size_override("font_size", 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var description := Label.new()
	description.text = "You have reached the frontier. Explore the grassland, talk to travelers, and discover an empty outpost."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(description)
	_panel_button(box, "BEGIN EXPLORATION", _begin_exploration)
	ui_root.add_child(panel)

func _begin_exploration() -> void:
	GameState.landing_pending = false
	player.set_controls_enabled(true)
	AudioManager.play_sfx("confirm")
	_close_panel()

func _create_centered_panel(requested_size: Vector2) -> PanelContainer:
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_size := Vector2(
		minf(requested_size.x, viewport_size.x - 32),
		minf(requested_size.y, viewport_size.y - 32)
	)
	var result := PanelContainer.new()
	result.anchor_left = 0.5
	result.anchor_right = 0.5
	result.anchor_top = 0.5
	result.anchor_bottom = 0.5
	result.offset_left = -panel_size.x / 2.0
	result.offset_right = panel_size.x / 2.0
	result.offset_top = -panel_size.y / 2.0
	result.offset_bottom = panel_size.y / 2.0
	result.custom_minimum_size = panel_size
	result.process_mode = Node.PROCESS_MODE_ALWAYS
	return result

func _notify(text: String) -> void:
	_close_panel()
	AudioManager.play_sfx("confirm")
	var viewport_width := get_viewport().get_visible_rect().size.x
	panel = PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -minf(380, viewport_width - 32) / 2.0
	panel.offset_right = minf(380, viewport_width - 32) / 2.0
	panel.offset_top = -78
	panel.offset_bottom = -24
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(label)
	ui_root.add_child(panel)
	var notification_timer := Timer.new()
	notification_timer.wait_time = 2.0
	notification_timer.one_shot = true
	notification_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	notification_timer.timeout.connect(
		_on_notification_timeout.bind(panel.get_instance_id())
	)
	ui_root.add_child(notification_timer)
	notification_timer.start()

func _on_notification_timeout(notification_id: int) -> void:
	if (
		panel != null
		and is_instance_valid(panel)
		and panel.get_instance_id() == notification_id
	):
		_close_panel()

func _open_build() -> void:
	var base := _nearby_owned_base()
	if base.is_empty():
		_notify("Occupy a base first")
		return
	_close_panel()
	AudioManager.play_sfx("panel_open")
	panel = _create_centered_panel(Vector2(440, 390))
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_make_title(str(base.get("name", "OUTPOST"))))
	var base_id := str(base.id)
	if bool(base.get("gym", false)):
		_panel_button(box, "OPEN GYM / RECRUIT", func(): _open_gym(base_id))
	else:
		_panel_button(
			box,
			"BUILD GYM  -  %d GOLD" % int(GameState.balance_config.get("gym_cost", 50)),
			func(): _build_gym(base_id)
		)
	if bool(base.get("health_care", false)):
		_panel_button(box, "OPEN HEALTH CARE", _open_health_care)
	else:
		_panel_button(
			box,
			"BUILD HEALTH CARE  -  %d GOLD" % int(GameState.balance_config.get("health_care_cost", 70)),
			func(): _build_health_care(base_id)
		)
	_panel_button(box, "Close", _close_panel)
	ui_root.add_child(panel)

func _nearby_owned_base() -> Dictionary:
	var base := _nearby_base()
	if base.is_empty() or str(base.get("owner", "neutral")) != "player":
		return {}
	return base

func _build_gym(base_id: String = "") -> void:
	var base := _base_definition(base_id) if not base_id.is_empty() else _nearby_owned_base()
	if base.is_empty() or str(base.get("owner", "neutral")) != "player":
		_notify("You must own this outpost to build here")
		return
	if bool(base.get("gym", false)):
		_notify("This base already has a Gym")
		return
	if not GameState.spend_gold(int(GameState.balance_config.get("gym_cost", 50))):
		_notify("Not enough Gold")
		return
	base.gym = true
	var saved: Dictionary = GameState.base_state.get(str(base.id), {})
	saved["gym"] = true
	saved["owner"] = "player"
	saved["discovered"] = true
	GameState.base_state[str(base.id)] = saved
	var location: Node = base_nodes.get(str(base.id))
	if location != null:
		location.set_buildings(true, bool(saved.get("health_care", false)))
	var base_buildings: Array = GameState.buildings.get(str(base.id), [])
	if not base_buildings.has("gym"):
		base_buildings.append("gym")
	GameState.buildings[str(base.id)] = base_buildings
	AudioManager.play_sfx("confirm")
	_open_gym(str(base.id))

func _build_health_care(base_id: String = "") -> void:
	var base := _base_definition(base_id) if not base_id.is_empty() else _nearby_owned_base()
	if base.is_empty() or str(base.get("owner", "neutral")) != "player":
		_notify("You must own this outpost to build here")
		return
	var saved: Dictionary = GameState.base_state.get(str(base.id), {})
	if bool(base.get("health_care", false)) or bool(saved.get("health_care", false)):
		_notify("This base already has Health Care")
		return
	if not GameState.spend_gold(int(GameState.balance_config.get("health_care_cost", 70))):
		_notify("Not enough Gold")
		return
	saved["health_care"] = true
	saved["owner"] = "player"
	saved["discovered"] = true
	GameState.base_state[str(base.id)] = saved
	base.health_care = true
	var location: Node = base_nodes.get(str(base.id))
	if location != null:
		location.set_buildings(bool(saved.get("gym", false)), true)
	var base_buildings: Array = GameState.buildings.get(str(base.id), [])
	if not base_buildings.has("health_care"):
		base_buildings.append("health_care")
	GameState.buildings[str(base.id)] = base_buildings
	_notify("Health Care constructed")

func _open_gym(base_id: String = "") -> void:
	var base := _base_definition(base_id) if not base_id.is_empty() else _nearby_owned_base()
	if base.is_empty() or not base.gym or str(base.get("owner", "neutral")) != "player":
		_notify("Build a Gym at an outpost you own first")
		return
	_close_panel()
	AudioManager.play_sfx("panel_open")
	panel = _create_centered_panel(Vector2(620, 420))
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_make_title("%s - GYM" % str(base.get("name", "OUTPOST"))))
	var gym_index := _gym_index(base)
	var options_scroll := ScrollContainer.new()
	options_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(options_scroll)
	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_scroll.add_child(options)
	for id in PokemonDatabase.gym_options(gym_index):
		var data := PokemonDatabase.get_species(id)
		var cost := PokemonDatabase.recruitment_cost(id)
		var species_id := id
		var recruitment_price := cost
		_panel_button(options, "%s  %s  %d GOLD" % [data.name, data.type, cost], func():
			_recruit(species_id, recruitment_price)
		)
	_panel_button(box, "Close", _close_panel)
	ui_root.add_child(panel)

func _gym_index(selected_base: Dictionary) -> int:
	var index := 0
	for base in bases:
		if base.gym and str(base.get("owner", "neutral")) == "player":
			if str(base.id) == str(selected_base.id):
				return index
			index += 1
	return index

func _recruit(id: String, cost: int) -> void:
	if GameState.recruit(id, cost):
		_create_recruited(id, GameState.recruited.size() - 1)
		_notify("%s joined the team" % PokemonDatabase.get_species(id).name)
	else:
		_notify("Recruitment unavailable")

func _panel_button(parent: Control, text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(
		minf(360, get_viewport().get_visible_rect().size.x - 96),
		48
	)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	button.pressed.connect(func(): AudioManager.play_sfx("ui_click"))
	parent.add_child(button)

func _make_title(text: String) -> Label:
	var title := Label.new()
	title.text = text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", PRESS_START_FONT)
	title.add_theme_font_size_override("font_size", 15)
	return title

func _open_status() -> void:
	_close_panel()
	AudioManager.play_sfx("panel_open")
	panel = _create_centered_panel(Vector2(500, 420))
	var box := VBoxContainer.new()
	panel.add_child(box)
	var data := PokemonDatabase.get_species(GameState.player_pokemon_id)
	var purchase_cost := GameState.progression_purchase_cost(
		GameState.player_purchase_cycle, GameState.player_purchases
	)
	var label := Label.new()
	var synergies := SynergyManager.active_for_team(0)
	var synergy_names: Array[String] = []
	for synergy in synergies:
		synergy_names.append(str(synergy.get("name", "Synergy")))
	label.text = "ACTIVE: %s\nLevel %d  Stage %d\nHP %d\nType: %s\nSkill: %s\nNext development: %d Gold\nTeam size: %d\nOccupied bases: %d" % [
		data.name, GameState.player_pokemon_level, GameState.player_pokemon_stage,
		GameState.player_hp, data.type, data.skill,
		purchase_cost,
		GameState.recruited.size() + 1, GameState.occupied_bases.size()
	]
	if not synergy_names.is_empty():
		label.text += "\nSynergy: %s" % ", ".join(PackedStringArray(synergy_names))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	_panel_button(box, "Save", _save)
	_panel_button(box, "Purchase / Develop", _evolve_player)
	_panel_button(box, "Team Collection", _open_collection)
	_panel_button(box, "Health Care (%d)" % GameState.health_care.size(), _open_health_care)
	_panel_button(box, "Close", _close_panel)
	ui_root.add_child(panel)

func _open_collection() -> void:
	_close_panel()
	panel = _create_centered_panel(Vector2(620, 520))
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_make_title("TEAM COLLECTION"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(
		minf(580, get_viewport().get_visible_rect().size.x - 96),
		minf(350, get_viewport().get_visible_rect().size.y - 180)
	)
	box.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(entries)
	if GameState.recruited_records.is_empty():
		entries.add_child(Label.new())
		(entries.get_child(0) as Label).text = "No recruited Pokemon."
	for i in range(GameState.recruited_records.size()):
		var record: Dictionary = GameState.recruited_records[i]
		var species_id := str(record.get("species_id", ""))
		var data := PokemonDatabase.get_species(species_id)
		var cost := GameState.progression_purchase_cost(
			int(record.get("cycle", 1)), int(record.get("purchases", 0))
		)
		var entry_index := i
		_panel_button(
			entries,
			"%s  Lv%d / Stage %d  - Develop: %d Gold" % [
				data.get("name", species_id),
				int(record.get("level", 1)),
				int(record.get("stage", 1)),
				cost
			],
			func(): _upgrade_recruited(entry_index)
		)
	_panel_button(box, "Close", _close_panel)
	ui_root.add_child(panel)

func _upgrade_recruited(index: int) -> void:
	if index < 0 or index >= GameState.recruited_records.size():
		_notify("That team member is no longer available")
		return
	if not GameState.purchase_recruited(index):
		var cost := GameState.progression_purchase_cost(
			int(GameState.recruited_records[index].get("cycle", 1)),
			int(GameState.recruited_records[index].get("purchases", 0))
		)
		_notify("Not enough Gold (need %d)" % cost)
		return
	var record: Dictionary = GameState.recruited_records[index]
	for unit in get_tree().get_nodes_in_group("combat_units"):
		if unit.team == 0 and unit.recruited_index == index:
			unit.setup(
				str(record.get("species_id", "leafling")),
				0,
				int(record.get("level", 1)),
				index
			)
	_notify("%s developed to Level %d" % [
		PokemonDatabase.get_species(str(record.species_id)).get("name", "Pokemon"),
		int(record.get("level", 1))
	])

func _evolve_player() -> void:
	if GameState.evolve_player():
		var species := PokemonDatabase.get_species(GameState.player_pokemon_id)
		if int(species.get("stage", 1)) > 1:
			_notify("%s reached stage %d" % [species.name, GameState.player_pokemon_stage])
		else:
			_notify("Development purchase complete")
	else:
		var cost := GameState.progression_purchase_cost(
			GameState.player_purchase_cycle, GameState.player_purchases
		)
		_notify("Not enough Gold (need %d)" % cost)

func _close_panel() -> void:
	if panel != null and is_instance_valid(panel):
		AudioManager.play_sfx("panel_close")
		panel.queue_free()
	panel = null

func _open_health_care() -> void:
	var has_health_care := false
	for state in GameState.base_state.values():
		if bool(state.get("health_care", false)):
			has_health_care = true
			break
	if not has_health_care:
		_notify("Build Health Care at an occupied base first")
		return
	_close_panel()
	panel = _create_centered_panel(Vector2(500, 420))
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_make_title("HEALTH CARE"))
	var entries_scroll := ScrollContainer.new()
	entries_scroll.custom_minimum_size = Vector2(
		0,
		minf(220, get_viewport().get_visible_rect().size.y - 180)
	)
	entries_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(entries_scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries_scroll.add_child(entries)
	if GameState.health_care.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No Pokemon currently registered."
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		entries.add_child(empty_label)
	else:
		for i in range(GameState.health_care.size()):
			var record: Dictionary = GameState.health_care[i]
			var level := int(record.get("level", 1))
			var stage := int(record.get("stage", 1))
			var chance := mini(
				int(GameState.balance_config.get("revival_max_chance", 95)),
				int(GameState.balance_config.get("revival_base_chance", 25))
				+ level * int(GameState.balance_config.get("revival_level_bonus", 5))
				+ stage * int(GameState.balance_config.get("revival_stage_bonus", 5))
			)
			var price := int(GameState.balance_config.get("revival_base_cost", 20)) * level * stage
			var record_index := i
			var revival_chance := chance
			var revival_price := price
			_panel_button(
				entries,
				"%s - Lv%d - %d%% / %d Gold" % [
					record.name, level, chance, price
				],
				func(): _revive_record(record_index, revival_chance, revival_price)
			)
	_panel_button(box, "Close", _close_panel)
	ui_root.add_child(panel)

func _revive_record(index: int, chance: int, price: int) -> void:
	if GameState.recruited.size() >= GameState.MAX_TEAM_SIZE:
		_notify("Your team is full")
		return
	if not GameState.spend_gold(price):
		_notify("Not enough Gold")
		return
	if randi() % 100 < chance:
		var record: Dictionary = GameState.health_care[index]
		GameState.health_care.remove_at(index)
		var species_id := str(record.get("species", "leafling"))
		GameState.register_recruited(
			species_id, int(record.get("level", 1)), int(record.get("stage", 1))
		)
		_create_recruited(species_id, GameState.recruited.size() - 1)
		_notify("%s revived" % record.get("name", "Pokemon"))
	else:
		_notify("Revival failed")

func _save() -> void:
	GameState.player_position = player.global_position
	GameState.current_map_id = "starter_arena"
	if SaveSystem.save_game():
		_notify("Game saved")
	else:
		_notify("Save failed")

func _pause() -> void:
	_close_panel()
	AudioManager.play_sfx("panel_open")
	get_tree().paused = true
	panel = _create_centered_panel(Vector2(420, 360))
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_make_title("PAUSED"))
	_panel_button(box, "Resume", _resume)
	var save_status := Label.new()
	save_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(save_status)
	_panel_button(box, "Save", func(): _save_from_pause(save_status))
	_panel_button(box, "Settings", _open_settings)
	_panel_button(box, "Main Menu", _return_to_main_menu)
	ui_root.add_child(panel)

func _save_from_pause(status: Label) -> void:
	GameState.player_position = player.global_position
	GameState.current_map_id = "starter_arena"
	if SaveSystem.save_game():
		status.text = "Game saved"
		AudioManager.play_sfx("confirm")
	else:
		status.text = "Save failed"
		AudioManager.play_sfx("cancel")

func _return_to_main_menu() -> void:
	GameState.player_position = player.global_position
	GameState.current_map_id = "starter_arena"
	if GameState.has_active_save and not SaveSystem.save_game():
		_notify("Unable to save. Staying in the game.")
		get_tree().paused = false
		return
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _resume() -> void:
	get_tree().paused = false
	_close_panel()

func _open_settings() -> void:
	_close_panel()
	panel = _create_centered_panel(Vector2(440, 310))
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_make_title("SETTINGS"))
	var music_label := Label.new()
	music_label.text = "Music: %d%%" % int(GameState.settings.music)
	box.add_child(music_label)
	var music_slider := HSlider.new()
	music_slider.min_value = 0
	music_slider.max_value = 100
	music_slider.value = int(GameState.settings.music)
	music_slider.value_changed.connect(func(value: float):
		GameState.settings.music = int(value)
		music_label.text = "Music: %d%%" % int(value)
		AudioManager.apply_settings(GameState.settings)
	)
	box.add_child(music_slider)
	var sfx_label := Label.new()
	sfx_label.text = "Sound effects: %d%%" % int(GameState.settings.sfx)
	box.add_child(sfx_label)
	var sfx_slider := HSlider.new()
	sfx_slider.min_value = 0
	sfx_slider.max_value = 100
	sfx_slider.value = int(GameState.settings.sfx)
	sfx_slider.value_changed.connect(func(value: float):
		GameState.settings.sfx = int(value)
		sfx_label.text = "Sound effects: %d%%" % int(value)
		AudioManager.apply_settings(GameState.settings)
	)
	box.add_child(sfx_slider)
	_panel_button(box, "Close", _close_pause_settings)
	ui_root.add_child(panel)

func _close_pause_settings() -> void:
	AudioManager.save_settings(GameState.settings)
	_pause()

func _enemy_defeated(unit: CharacterBody2D) -> void:
	var reward := int(GameState.balance_config.get("enemy_reward_base", 8))
	reward += unit.level * int(GameState.balance_config.get("enemy_reward_per_level", 3))
	GameState.add_gold(reward)

func _ally_defeated(unit: CharacterBody2D) -> void:
	if randf() < float(GameState.balance_config.get("health_care_registration_chance", 0.05)):
		var data := PokemonDatabase.get_species(unit.species_id)
		GameState.health_care.append({
			"name": data.name,
			"species": unit.species_id,
			"level": unit.level,
			"stage": int(data.get("stage", 1))
		})
		_notify("Pokemon registered at Health Care")
