extends CharacterBody2D

const PLAYER_SPRITE: Texture2D = preload("res://assets/characters/player.svg")

@export var move_speed := 180.0
var input_vector := Vector2.ZERO
var facing := 1

func _ready() -> void:
	add_to_group("player")
	move_speed = float(GameState.balance_config.get("movement_speed", move_speed))
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12
	shape.shape = circle
	add_child(shape)

func set_input(value: Vector2) -> void:
	input_vector = value.limit_length(1.0)
	if abs(input_vector.x) > 0.1:
		facing = 1 if input_vector.x > 0 else -1

func _physics_process(delta: float) -> void:
	velocity = input_vector * move_speed
	move_and_slide()
	position.x = clamp(position.x, 24, 2048 - 24)
	position.y = clamp(position.y, 24, 1152 - 24)

func _draw() -> void:
	var destination := Rect2(-16, -24, 32, 48)
	if facing < 0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(PLAYER_SPRITE, destination, false)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect(PLAYER_SPRITE, destination, false)
