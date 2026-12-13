extends Control

const CREATURE_SHEET: Texture2D = preload("res://assets/pokemon/companion_sprites.svg")
const UI_THEME_FACTORY = preload("res://scripts/ui/theme_factory.gd")
const PRESS_START_FONT: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	theme = UI_THEME_FACTORY.create_theme()
	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)
	var title := Label.new()
	title.text = "CHOOSE YOUR FIRST POKEMON"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", PRESS_START_FONT)
	title.add_theme_font_size_override("font_size", 20)
	layout.add_child(title)
	var scroller := ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroller)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 16)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.add_child(cards)
	var available_width := get_viewport_rect().size.x - 100
	var card_width := clampf(available_width / 3.0, 220.0, 340.0)
	var card_height := maxf(get_viewport_rect().size.y - 100, 260)
	for id in PokemonDatabase.starting_species():
		_add_species_card(cards, str(id), card_width, card_height)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("274d35"))
	for y in range(0, int(size.y), 32):
		for x in range(0, int(size.x), 32):
			if (x / 32 + y / 32) % 3 == 0:
				draw_rect(Rect2(x, y, 32, 32), Color(0.35, 0.53, 0.34, 0.35))

func _add_species_card(parent: Control, id: String, card_width: float, card_height: float) -> void:
	var data := PokemonDatabase.get_species(id)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(card_width, card_height)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(128, 128)
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.draw.connect(func(): _draw_portrait(portrait, id))
	box.add_child(portrait)
	var name_label := Label.new()
	name_label.text = str(data.get("name", id))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)
	var info := Label.new()
	info.text = "Type: %s\nRole: %s\nHP %d  ATK %d\nStrength: %s\nWeakness: %s\n%s" % [
		data.type, data.role, data.stats.hp, data.stats.attack,
		data.strength, data.weakness, data.description
	]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(info)
	var button := Button.new()
	button.text = "CHOOSE"
	button.custom_minimum_size.y = 48
	button.pressed.connect(func(): _choose(id))
	button.pressed.connect(func(): AudioManager.play_sfx("confirm"))
	box.add_child(button)

func _draw_portrait(portrait: Control, id: String) -> void:
	var center := portrait.size / 2.0
	var species_index := ["embercub", "aquafin", "leafling"].find(id)
	if species_index < 0:
		return
	portrait.draw_texture_rect_region(
		CREATURE_SHEET,
		Rect2(center - Vector2(64, 64), Vector2(128, 128)),
		Rect2(species_index * 32, 0, 32, 32)
	)

func _choose(id: String) -> void:
	GameState.reset_new_game(id)
	get_tree().change_scene_to_file("res://scenes/gameplay.tscn")
