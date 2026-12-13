extends CharacterBody2D

const SPRITE_FRAME_SIZE := 32
const WALK_FRAME_DURATION := 0.24

var sprite: Texture2D
var display_name := "Traveler"
var dialogue := "The old paths connect every outpost."
var patrol_points: Array[Vector2] = []
var patrol_index := 0
var patrol_wait := 1.0
var animation_frame := 0
var animation_time := 0.0
var facing_direction := 0
var move_speed := 32.0

func configure(
	character_sprite: Texture2D,
	character_name: String,
	start_position: Vector2,
	points: Array[Vector2],
	greeting: String
) -> void:
	sprite = character_sprite
	display_name = character_name
	position = start_position
	patrol_points = points
	dialogue = greeting

func _ready() -> void:
	add_to_group("npcs")
	add_to_group("interactables")
	if get_node_or_null("CollisionShape2D") == null:
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 7.0
		shape.shape = circle
		add_child(shape)

func get_interaction_prompt() -> String:
	return "Talk to %s" % display_name

func interact() -> String:
	return dialogue

func _physics_process(delta: float) -> void:
	if patrol_points.is_empty():
		return
	var old_direction := facing_direction
	var old_frame := animation_frame
	patrol_wait -= delta
	var target := patrol_points[patrol_index]
	if global_position.distance_to(target) < 10.0:
		patrol_index = (patrol_index + 1) % patrol_points.size()
		patrol_wait = 0.8
		target = patrol_points[patrol_index]
	var desired := Vector2.ZERO
	if patrol_wait <= 0.0:
		desired = (target - global_position).normalized()
	if desired.length() > 0.1:
		facing_direction = _direction_row(desired)
		animation_time += delta
		animation_frame = int(animation_time / WALK_FRAME_DURATION) % 3
	else:
		animation_time = 0.0
		animation_frame = 0
	velocity = desired * move_speed
	move_and_slide()
	if old_direction != facing_direction or old_frame != animation_frame:
		queue_redraw()

func _direction_row(direction: Vector2) -> int:
	var row := int(round((PI / 2.0 - direction.angle()) / (PI / 4.0))) % 8
	return row + 8 if row < 0 else row

func _draw() -> void:
	if sprite == null:
		return
	draw_texture_rect_region(
		sprite,
		Rect2(-16, -16, 32, 32),
		Rect2(
			animation_frame * SPRITE_FRAME_SIZE,
			facing_direction * SPRITE_FRAME_SIZE,
			SPRITE_FRAME_SIZE,
			SPRITE_FRAME_SIZE
		)
	)
