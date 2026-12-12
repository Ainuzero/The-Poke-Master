extends Node2D

const MAP_SIZE := Vector2(2048, 1152)
const TILE := 32

var player: CharacterBody2D
var camera: Camera2D
var joystick_knob: Control
var joystick_origin := Vector2(130, 590)
var joystick_value := Vector2.ZERO
var hud: CanvasLayer
var gold_label: Label
var objective_label: Label
var panel: PanelContainer
var panel_open := false
var bases := [
	{"pos": Vector2(420, 520), "owner": "neutral", "gym": false},
	{"pos": Vector2(1020, 280), "owner": "enemy", "gym": true},
	{"pos": Vector2(1580, 780), "owner": "neutral", "gym": false},
	{"pos": Vector2(760, 900), "owner": "neutral", "gym": false}
]
var enemies_spawned := false

func _ready() -> void:
	randomize()
	_create_world()
	_create_player()
	_create_enemies()
	_create_ui()
	get_tree().paused = false

func _create_world() -> void:
	var color_rect := ColorRect.new()
	color_rect.size = MAP_SIZE
	color_rect.color = Color("397844")
	color_rect.z_index = -20
	add_child(color_rect)

func _create_player() -> void:
	player = load("res://scripts/player/player.gd").new()
	player.name = "Player"
	player.position = Vector2(500, 620)
	add_child(player)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP_SIZE.x)
	camera.limit_bottom = int(MAP_SIZE.y)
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
	unit.setup(id, 0, 1)
	unit.defeated.connect(_ally_defeated)

func _create_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var top := PanelContainer.new()
	top.position = Vector2(230, 12)
	top.size = Vector2(820, 58)
	hud.add_child(top)
	var hbox := HBoxContainer.new()
	top.add_child(hbox)
	gold_label = Label.new()
	gold_label.text = "GOLD  %d  (+%.1f/s)" % [GameState.gold, GameState.income_per_second]
	gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(gold_label)
	objective_label = Label.new()
	objective_label.text = "Objective: Occupy the nearest base"
	objective_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(objective_label)
	GameState.gold_changed.connect(_on_gold_changed)

	var joystick := Control.new()
	joystick.position = Vector2(30, 500)
	joystick.size = Vector2(180, 180)
	joystick.gui_input.connect(_on_joystick_input)
	joystick.draw.connect(func(): _draw_joystick(joystick))
	hud.add_child(joystick)
	joystick_knob = joystick

	_add_action("INTERACT", Vector2(1080, 590), 140, _interact)
	_add_action("BUILD", Vector2(1125, 520), 90, _open_build)
	_add_action("STATUS", Vector2(1160, 450), 76, _open_status)
	_add_action("SAVE", Vector2(1160, 15), 76, _save)
	_add_action("MENU", Vector2(1080, 15), 76, _pause)

func _add_action(text: String, pos: Vector2, width: float, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(width, 58)
	button.pressed.connect(callback)
	hud.add_child(button)

func _on_gold_changed(value: int) -> void:
	gold_label.text = "GOLD  %d  (+%.1f/s)" % [value, GameState.income_per_second]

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
	var center := Vector2(90, 90)
	joystick_value = (local_position - center).limit_length(70)
	joystick_knob.queue_redraw()

func _draw_joystick(control: Control) -> void:
	control.draw_circle(Vector2(90, 90), 74, Color(0.08, 0.12, 0.09, 0.72))
	control.draw_circle(Vector2(90, 90), 66, Color(0.76, 0.85, 0.69, 0.25))
	control.draw_circle(Vector2(90, 90) + joystick_value, 28, Color("d7d6bd"))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_interact()
	if event.is_action_pressed("ui_cancel"):
		_pause()

func _process(_delta: float) -> void:
	var keyboard_value := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var value := joystick_value / 70.0
	if keyboard_value != Vector2.ZERO:
		value = keyboard_value
	player.set_input(value)
	_update_nearest_objective()
	_player_auto_attack()
	queue_redraw()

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
		nearest.take_damage(attack)

func _draw() -> void:
	_draw_map()
	_draw_bases()
	_draw_fog()

func _draw_map() -> void:
	for y in range(0, int(MAP_SIZE.y), TILE):
		for x in range(0, int(MAP_SIZE.x), TILE):
			var biome := Color("397844") if (x / TILE + y / TILE) % 2 == 0 else Color("337540")
			draw_rect(Rect2(x, y, TILE, TILE), biome)
	if abs(player.position.x - 1100) < 300:
		draw_rect(Rect2(850, 0, 220, MAP_SIZE.y), Color("9a7a45"))
	for y in range(80, 1070, 170):
		draw_rect(Rect2(1180, y, 80, 110), Color("2f6d37"))
		draw_rect(Rect2(1200, y + 20, 40, 70), Color("285b30"))
	draw_rect(Rect2(0, 1020, 2048, 132), Color("4aa6b1"))
	for x in range(0, 2048, 96):
		draw_rect(Rect2(x, 1038 + (x / 96 % 2) * 8, 60, 18), Color("75c5c9"))

func _draw_bases() -> void:
	for base in bases:
		var pos: Vector2 = base.pos
		var owner: String = base.owner
		var color := Color("f1e5a3") if owner == "neutral" else Color("4e9bd5")
		if owner == "enemy":
			color = Color("e85b4f")
		draw_rect(Rect2(pos - Vector2(42, 36), Vector2(84, 72)), color)
		draw_rect(Rect2(pos - Vector2(54, 42), Vector2(108, 14)), Color("744b2f"))
		draw_rect(Rect2(pos - Vector2(18, -2), Vector2(36, 38)), Color("744b2f"))
		if base.gym:
			draw_circle(pos + Vector2(0, -60), 16, Color("fff08a"))

func _draw_fog() -> void:
	# Efficient coarse-grid fog: visible cells remain clear near allies.
	var radius := 280.0
	var visible := player.global_position
	for y in range(0, int(MAP_SIZE.y), 32):
		for x in range(0, int(MAP_SIZE.x), 32):
			var pos := Vector2(x + 16, y + 16)
			if pos.distance_to(visible) > radius:
				draw_rect(Rect2(x, y, 32, 32), Color(0.05, 0.08, 0.12, 0.46))

func _update_nearest_objective() -> void:
	var nearest: Dictionary = {}
	var nearest_distance := 999999.0
	for base in bases:
		if base.owner == "neutral":
			var distance := player.global_position.distance_to(base.pos)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = base
	if nearest.is_empty():
		objective_label.text = "Objective: Build and recruit"
	else:
		objective_label.text = "Objective: Occupy base (%dm)" % int(nearest_distance / 20.0)

func _nearby_base() -> Dictionary:
	for base in bases:
		if player.global_position.distance_to(base.pos) < 90:
			return base
	return {}

func _interact() -> void:
	var base := _nearby_base()
	if base.is_empty():
		_notify("Move closer to a base")
		return
	if base.owner == "neutral":
		base.owner = "player"
		var key := Vector2i(int(base.pos.x), int(base.pos.y))
		if not GameState.occupied_bases.has(key):
			GameState.occupied_bases.append(key)
		GameState.income_per_second += 2.0
		_notify("Base occupied! Income increased.")
	elif base.owner == "player":
		_open_build()
	else:
		_notify("Enemy base: Defeat nearby enemies")

func _notify(text: String) -> void:
	_close_panel()
	panel = PanelContainer.new()
	panel.position = Vector2(450, 610)
	panel.size = Vector2(380, 54)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	hud.add_child(panel)
	get_tree().create_timer(2.0).timeout.connect(func(): _close_panel())

func _open_build() -> void:
	if _nearby_base().is_empty() or _nearby_base().owner != "player":
		_notify("Occupy a base first")
		return
	_close_panel()
	panel = PanelContainer.new()
	panel.position = Vector2(420, 170)
	panel.size = Vector2(440, 390)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "BUILD MENU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_panel_button(box, "Gym  -  50 Gold", func(): _build_gym())
	_panel_button(box, "Health Care  -  70 Gold", func(): _build_health_care())
	_panel_button(box, "Close", _close_panel)
	hud.add_child(panel)

func _build_gym() -> void:
	if not GameState.spend_gold(50):
		_notify("Not enough Gold")
		return
	var base := _nearby_base()
	base.gym = true
	_notify("Gym constructed")
	_open_gym()

func _build_health_care() -> void:
	if not GameState.spend_gold(70):
		_notify("Not enough Gold")
		return
	_notify("Health Care constructed")

func _open_gym() -> void:
	_close_panel()
	panel = PanelContainer.new()
	panel.position = Vector2(330, 150)
	panel.size = Vector2(620, 420)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "GYM RECRUITMENT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for id in PokemonDatabase.gym_options(0):
		var data := PokemonDatabase.get_species(id)
		var cost := PokemonDatabase.recruitment_cost(id)
		_panel_button(box, "%s  %s  %d Gold" % [data.name, data.type, cost], func():
			_recruit(id, cost)
		)
	_panel_button(box, "Close", _close_panel)
	hud.add_child(panel)

func _recruit(id: String, cost: int) -> void:
	if GameState.recruit(id, cost):
		_create_recruited(id, GameState.recruited.size())
		_notify("%s joined the team" % PokemonDatabase.get_species(id).name)
	else:
		_notify("Recruitment unavailable")

func _panel_button(parent: Control, text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(360, 52)
	button.pressed.connect(callback)
	parent.add_child(button)

func _open_status() -> void:
	_close_panel()
	panel = PanelContainer.new()
	panel.position = Vector2(390, 180)
	panel.size = Vector2(500, 360)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var data := PokemonDatabase.get_species(GameState.player_pokemon_id)
	var label := Label.new()
	label.text = "ACTIVE: %s\nLevel %d  Stage %d\nHP %d\nType: %s\nSkill: %s\nTeam size: %d\nOccupied bases: %d" % [
		data.name, GameState.player_pokemon_level, GameState.player_pokemon_stage,
		GameState.player_hp, data.type, data.skill,
		GameState.recruited.size() + 1, GameState.occupied_bases.size()
	]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	_panel_button(box, "Save", _save)
	_panel_button(box, "Purchase / Develop", _evolve_player)
	_panel_button(box, "Health Care (%d)" % GameState.health_care.size(), _open_health_care)
	_panel_button(box, "Close", _close_panel)
	hud.add_child(panel)

func _evolve_player() -> void:
	if GameState.evolve_player():
		_notify("Evolution complete")
	else:
		_notify("Maximum evolution reached")

func _close_panel() -> void:
	if panel != null and is_instance_valid(panel):
		panel.queue_free()
	panel = null

func _open_health_care() -> void:
	_close_panel()
	panel = PanelContainer.new()
	panel.position = Vector2(390, 180)
	panel.size = Vector2(500, 360)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "HEALTH CARE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	if GameState.health_care.is_empty():
		box.add_child(Label.new())
		(box.get_child(-1) as Label).text = "No Pokemon currently registered."
	else:
		for i in range(GameState.health_care.size()):
			var record: Dictionary = GameState.health_care[i]
			var level := int(record.get("level", 1))
			var stage := int(record.get("stage", 1))
			var chance := mini(95, 25 + level * 5 + stage * 5)
			var price := 20 * level * stage
			_panel_button(box, "%s - Lv%d - %d%% / %d Gold" % [record.name, level, chance, price], func():
				_revive_record(i, chance, price)
			)
	_panel_button(box, "Close", _close_panel)
	hud.add_child(panel)

func _revive_record(index: int, chance: int, price: int) -> void:
	if not GameState.spend_gold(price):
		_notify("Not enough Gold")
		return
	if randi() % 100 < chance:
		var record: Dictionary = GameState.health_care[index]
		GameState.health_care.remove_at(index)
		_create_recruited(str(record.get("species", "leafling")), GameState.recruited.size())
		_notify("%s revived" % record.get("name", "Pokemon"))
	else:
		_notify("Revival failed")

func _save() -> void:
	if SaveSystem.save_game():
		_notify("Game saved")
	else:
		_notify("Save failed")

func _pause() -> void:
	_close_panel()
	panel = PanelContainer.new()
	panel.position = Vector2(430, 210)
	panel.size = Vector2(420, 300)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_panel_button(box, "Resume", _close_panel)
	_panel_button(box, "Save", _save)
	_panel_button(box, "Main Menu", func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	hud.add_child(panel)

func _enemy_defeated(unit: CharacterBody2D) -> void:
	GameState.add_gold(8 + unit.level * 3)

func _ally_defeated(unit: CharacterBody2D) -> void:
	if randf() < 0.05:
		var data := PokemonDatabase.get_species(unit.species_id)
		GameState.health_care.append({
			"name": data.name,
			"species": unit.species_id,
			"level": unit.level,
			"stage": int(data.get("stage", 1))
		})
		_notify("Pokemon registered at Health Care")
