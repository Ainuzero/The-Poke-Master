extends Control

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var title := Label.new()
	title.text = "THE POKE MASTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.position = Vector2(200, 70)
	title.size = Vector2(880, 70)
	add_child(title)
	_add_button("NEW GAME", Vector2(460, 260), _new_game)
	_add_button("CONTINUE", Vector2(460, 350), _continue)
	_add_button("SETTINGS", Vector2(460, 440), _settings)
	if not SaveSystem.save_exists():
		get_child(get_child_count() - 1).disabled = false

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1f4d32"))
	for y in range(0, int(size.y), 32):
		for x in range(0, int(size.x), 32):
			var shade := Color("2d6139") if (x / 32 + y / 32) % 2 == 0 else Color("397844")
			draw_rect(Rect2(x, y, 32, 32), shade)
	draw_circle(Vector2(size.x * 0.18, size.y * 0.58), 70, Color("75a56a"))
	draw_circle(Vector2(size.x * 0.82, size.y * 0.38), 90, Color("75a56a"))

func _add_button(text: String, pos: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(360, 64)
	button.pressed.connect(callback)
	add_child(button)
	return button

func _new_game() -> void:
	get_tree().change_scene_to_file("res://scenes/pokemon_selection.tscn")

func _continue() -> void:
	if SaveSystem.load_game():
		get_tree().change_scene_to_file("res://scenes/gameplay.tscn")
	else:
		_new_game()

func _settings() -> void:
	var panel := AcceptDialog.new()
	panel.title = "Settings"
	panel.dialog_text = "Music and SFX: %d / %d\nQuality: %s" % [
		GameState.settings.music, GameState.settings.sfx, GameState.settings.quality
	]
	add_child(panel)
	panel.popup_centered(Vector2(420, 220))
