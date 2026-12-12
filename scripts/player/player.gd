extends CharacterBody2D

@export var move_speed := 180.0
var input_vector := Vector2.ZERO
var facing := 1

func _ready() -> void:
	add_to_group("player")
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
	draw_rect(Rect2(-14, -18, 28, 36), Color("f0c16a"))
	draw_rect(Rect2(-11, -23, 22, 10), Color("4e9bd5"))
	draw_rect(Rect2(-10, 18, 7, 8), Color("3a2d20"))
	draw_rect(Rect2(3, 18, 7, 8), Color("3a2d20"))
