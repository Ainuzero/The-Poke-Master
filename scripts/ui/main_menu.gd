extends Control

const UI_THEME_FACTORY = preload("res://scripts/ui/theme_factory.gd")
const PRESS_START_FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")

var settings_panel: PanelContainer
var message_label: Label

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	theme = UI_THEME_FACTORY.create_theme()
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	add_child(center)
	var menu := PanelContainer.new()
	menu.custom_minimum_size = Vector2(
		minf(get_viewport_rect().size.x - 48, 620),
		minf(get_viewport_rect().size.y - 48, 520)
	)
	center.add_child(menu)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	menu.add_child(layout)
	var title := Label.new()
	title.text = "THE POKE MASTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", PRESS_START_FONT)
	title.add_theme_font_size_override("font_size", 25)
	layout.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 12
	layout.add_child(spacer)
	_add_button(layout, "NEW GAME", _new_game)
	var continue_button := _add_button(layout, "CONTINUE", _continue)
	continue_button.disabled = not SaveSystem.save_exists()
	_add_button(layout, "SETTINGS", _settings)
	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(message_label)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1f4d32"))
	for y in range(0, int(size.y), 32):
		for x in range(0, int(size.x), 32):
			var shade := Color("2d6139") if (x / 32 + y / 32) % 2 == 0 else Color("397844")
			draw_rect(Rect2(x, y, 32, 32), shade)
	draw_circle(Vector2(size.x * 0.18, size.y * 0.58), 70, Color("75a56a"))
	draw_circle(Vector2(size.x * 0.82, size.y * 0.38), 90, Color("75a56a"))

func _add_button(parent: Control, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 56)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	button.pressed.connect(func(): AudioManager.play_sfx("ui_click"))
	parent.add_child(button)
	return button

func _new_game() -> void:
	get_tree().change_scene_to_file("res://scenes/pokemon_selection.tscn")

func _continue() -> void:
	if SaveSystem.load_game():
		AudioManager.apply_settings(GameState.settings)
		get_tree().change_scene_to_file("res://scenes/gameplay.tscn")
	else:
		message_label.text = "Unable to load the save. See the error log for details."

func _settings() -> void:
	if settings_panel != null and is_instance_valid(settings_panel):
		return
	settings_panel = PanelContainer.new()
	var panel_size := Vector2(
		minf(420, get_viewport_rect().size.x - 32),
		minf(340, get_viewport_rect().size.y - 32)
	)
	settings_panel.anchor_left = 0.5
	settings_panel.anchor_right = 0.5
	settings_panel.anchor_top = 0.5
	settings_panel.anchor_bottom = 0.5
	settings_panel.offset_left = -panel_size.x / 2.0
	settings_panel.offset_right = panel_size.x / 2.0
	settings_panel.offset_top = -panel_size.y / 2.0
	settings_panel.offset_bottom = panel_size.y / 2.0
	settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var layout := VBoxContainer.new()
	settings_panel.add_child(layout)
	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", PRESS_START_FONT)
	title.add_theme_font_size_override("font_size", 16)
	layout.add_child(title)
	var music_label := Label.new()
	music_label.text = "Music: %d%%" % int(GameState.settings.music)
	layout.add_child(music_label)
	var music_slider := _settings_slider(
		"music", music_label, int(GameState.settings.music)
	)
	layout.add_child(music_slider)
	var sfx_label := Label.new()
	sfx_label.text = "Sound effects: %d%%" % int(GameState.settings.sfx)
	layout.add_child(sfx_label)
	var sfx_slider := _settings_slider("sfx", sfx_label, int(GameState.settings.sfx))
	layout.add_child(sfx_slider)
	_add_button(layout, "CLOSE", _close_settings)
	add_child(settings_panel)

func _settings_slider(setting: String, label: Label, initial_value: int) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.value = initial_value
	slider.value_changed.connect(func(value: float):
		GameState.settings[setting] = int(value)
		label.text = "%s: %d%%" % [
			"Music" if setting == "music" else "Sound effects",
			int(value)
		]
		AudioManager.apply_settings(GameState.settings)
	)
	return slider

func _close_settings() -> void:
	AudioManager.save_settings(GameState.settings)
	settings_panel.queue_free()
	settings_panel = null
