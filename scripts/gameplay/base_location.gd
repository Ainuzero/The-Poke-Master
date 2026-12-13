extends StaticBody2D

signal discovered(base_id: String)

const BASE_CAMP: Texture2D = preload("res://assets/buildings/base_camp.svg")

var base_id := ""
var display_name := "Outpost"
var faction_owner := "neutral"
var gym := false
var health_care := false
var is_discovered := false

func configure(definition: Dictionary, saved_state: Dictionary) -> void:
	base_id = str(definition.get("id", ""))
	display_name = str(definition.get("name", "Outpost"))
	position = definition.get("pos", Vector2.ZERO)
	faction_owner = str(saved_state.get("owner", definition.get("owner", "neutral")))
	gym = bool(saved_state.get("gym", definition.get("gym", false)))
	health_care = bool(saved_state.get("health_care", false))
	is_discovered = bool(
		saved_state.get("discovered", definition.get("discovered", false))
	)

func _ready() -> void:
	add_to_group("base_locations")
	add_to_group("interactables")
	$InteractionArea.body_entered.connect(_on_interaction_body_entered)
	queue_redraw()

func get_interaction_prompt() -> String:
	if faction_owner == "neutral":
		return "Occupy %s" % display_name
	if faction_owner == "player":
		return "Inspect %s" % display_name
	return "Enemy site: %s" % display_name

func apply_saved_state(state: Dictionary) -> void:
	faction_owner = str(state.get("owner", faction_owner))
	gym = bool(state.get("gym", gym))
	health_care = bool(state.get("health_care", health_care))
	is_discovered = bool(state.get("discovered", is_discovered))
	queue_redraw()

func set_faction_owner(value: String) -> void:
	faction_owner = value
	queue_redraw()

func set_buildings(has_gym: bool, has_health_care: bool) -> void:
	gym = has_gym
	health_care = has_health_care
	queue_redraw()

func _on_interaction_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not is_discovered:
		is_discovered = true
		discovered.emit(base_id)
		queue_redraw()

func _draw() -> void:
	draw_texture_rect(BASE_CAMP, Rect2(-48, -72, 96, 72), false)
	if gym:
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(-68, -49), Vector2(-48, -70), Vector2(-28, -49)
			]),
			Color("664d32")
		)
		draw_rect(Rect2(-64, -50, 32, 29), Color("a87942"))
		draw_rect(Rect2(-52, -38, 9, 17), Color("443522"))
		draw_rect(Rect2(-62, -47, 7, 7), Color("fff08a"))
	if health_care:
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(28, -49), Vector2(48, -70), Vector2(68, -49)
			]),
			Color("664d32")
		)
		draw_rect(Rect2(32, -50, 32, 29), Color("e6e1d0"))
		draw_rect(Rect2(44, -44, 8, 18), Color("d65353"))
		draw_rect(Rect2(39, -39, 18, 8), Color("d65353"))
	var owner_color := Color("e7d89a")
	if faction_owner == "player":
		owner_color = Color("54b8d5")
	elif faction_owner == "enemy":
		owner_color = Color("db6757")
	draw_rect(Rect2(-13, -80, 26, 7), Color("252a20"))
	draw_rect(Rect2(-12, -79, 24, 5), owner_color)
