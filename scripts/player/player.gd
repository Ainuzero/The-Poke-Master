extends CharacterBody2D

signal footstep

const PLAYER_SPRITE: Texture2D = preload("res://assets/characters/puny/Warrior-Blue.png")
const SPRITE_FRAME_SIZE := 32
const WALK_FRAME_DURATION := 0.15

@export var move_speed := 180.0
@export var acceleration := 1200.0
@export var friction := 1500.0
var input_vector := Vector2.ZERO
var facing_direction := 0
var animation_frame := 0
var animation_time := 0.0
var footstep_time := 0.0
var controls_enabled := true

func _ready() -> void:
	add_to_group("player")
	move_speed = float(GameState.balance_config.get("movement_speed", move_speed))
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12
	shape.shape = circle
	add_child(shape)

func set_input(value: Vector2) -> void:
	if not controls_enabled:
		input_vector = Vector2.ZERO
		return
	input_vector = value.limit_length(1.0)
	if input_vector.length() > 0.1:
		# The sprite sheet's direction rows start facing down and advance clockwise.
		var next_direction := int(round((PI / 2.0 - input_vector.angle()) / (PI / 4.0))) % 8
		if next_direction < 0:
			next_direction += 8
		if next_direction != facing_direction:
			facing_direction = next_direction
			queue_redraw()

func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		input_vector = Vector2.ZERO

func _physics_process(delta: float) -> void:
	var desired_velocity := input_vector * move_speed
	var rate := acceleration if input_vector.length() > 0.1 else friction
	velocity = velocity.move_toward(desired_velocity, rate * delta)
	move_and_slide()
	position.x = clamp(position.x, 24, 2048 - 24)
	position.y = clamp(position.y, 24, 1152 - 24)
	var next_frame := 0
	if input_vector.length() > 0.1:
		animation_time += delta
		next_frame = int(animation_time / WALK_FRAME_DURATION) % 3
	else:
		animation_time = 0.0
	if next_frame != animation_frame:
		animation_frame = next_frame
		queue_redraw()
	if velocity.length() > 24.0:
		footstep_time += delta
		if footstep_time >= 0.42:
			footstep_time -= 0.42
			footstep.emit()
	else:
		footstep_time = 0.0

func _draw() -> void:
	var destination := Rect2(-16, -16, 32, 32)
	var source := Rect2(
		animation_frame * SPRITE_FRAME_SIZE,
		facing_direction * SPRITE_FRAME_SIZE,
		SPRITE_FRAME_SIZE,
		SPRITE_FRAME_SIZE
	)
	draw_texture_rect_region(PLAYER_SPRITE, destination, source)
