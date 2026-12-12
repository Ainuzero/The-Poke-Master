extends Control

func _ready() -> void:
	var title := Label.new()
	title.text = "CHOOSE YOUR FIRST POKEMON"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(200, 30)
	title.size = Vector2(880, 60)
	title.add_theme_font_size_override("font_size", 34)
	add_child(title)
	var ids := PokemonDatabase.starting_species()
	for i in range(ids.size()):
		var id: String = ids[i]
		var data := PokemonDatabase.get_species(id)
		var panel := PanelContainer.new()
		panel.position = Vector2(140 + i * 340, 150)
		panel.size = Vector2(300, 430)
		var box := VBoxContainer.new()
		panel.add_child(box)
		var portrait := Control.new()
		portrait.custom_minimum_size = Vector2(280, 150)
		portrait.set_meta("species", id)
		portrait.draw.connect(func(): _draw_portrait(portrait, id))
		box.add_child(portrait)
		var name_label := Label.new()
		name_label.text = data.name
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name_label)
		var info := Label.new()
		info.text = "Type: %s\nRole: %s\nHP %d  ATK %d\nStrength: %s\nWeakness: %s\n%s" % [
			data.type, data.role, data.stats.hp, data.stats.attack,
			data.strength, data.weakness, data.description
		]
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(info)
		var button := Button.new()
		button.text = "CHOOSE"
		button.pressed.connect(func(): _choose(id))
		box.add_child(button)
		add_child(panel)

func _draw_portrait(portrait: Control, id: String) -> void:
	var color := Color("e85b4f")
	if id == "aquafin":
		color = Color("4e9bd5")
	elif id == "leafling":
		color = Color("67b84d")
	var center := portrait.size / 2.0
	portrait.draw_rect(Rect2(center - Vector2(42, 42), Vector2(84, 84)), color)
	portrait.draw_rect(Rect2(center + Vector2(-22, -62), Vector2(44, 20)), color)
	portrait.draw_rect(Rect2(center + Vector2(-62, -18), Vector2(20, 44)), color)
	portrait.draw_rect(Rect2(center + Vector2(42, -18), Vector2(20, 44)), color)
	portrait.draw_rect(Rect2(center + Vector2(-28, 42), Vector2(18, 25)), Color("3a2d20"))
	portrait.draw_rect(Rect2(center + Vector2(10, 42), Vector2(18, 25)), Color("3a2d20"))
	portrait.draw_rect(Rect2(center + Vector2(-20, -8), Vector2(9, 9)), Color.WHITE)
	portrait.draw_rect(Rect2(center + Vector2(11, -8), Vector2(9, 9)), Color.WHITE)

func _choose(id: String) -> void:
	GameState.reset_new_game(id)
	get_tree().change_scene_to_file("res://scenes/gameplay.tscn")
