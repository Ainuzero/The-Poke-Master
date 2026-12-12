extends CharacterBody2D

signal defeated(unit: CharacterBody2D)

var species_id := "leafling"
var team := 0
var level := 1
var hp := 100
var max_hp := 100
var attack := 12
var defense := 8
var speed := 10
var target: Node2D
var home: Vector2
var wander_target: Vector2
var wander_timer := 0.0
var combat_cooldown := 0.0

func setup(id: String, unit_team: int, unit_level: int = 1) -> void:
	species_id = id
	team = unit_team
	level = unit_level
	var data := PokemonDatabase.get_species(id)
	var stats: Dictionary = data.get("stats", {"hp": 100, "attack": 12, "defense": 8, "speed": 10})
	max_hp = int(stats.hp) + (level - 1) * 8
	hp = max_hp
	attack = int(stats.attack) + (level - 1) * 2
	defense = int(stats.defense) + (level - 1)
	speed = int(stats.speed)
	home = position
	_choose_wander()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13
	shape.shape = circle
	add_child(shape)

func _choose_wander() -> void:
	wander_target = home + Vector2(randf_range(-180, 180), randf_range(-180, 180))
	wander_target.x = clamp(wander_target.x, 30, 2018)
	wander_target.y = clamp(wander_target.y, 30, 1122)

func _physics_process(delta: float) -> void:
	combat_cooldown -= delta
	wander_timer -= delta
	var nearby_enemy: Node2D = null
	var nearest := 260.0
	for unit in get_tree().get_nodes_in_group("combat_units"):
		if unit == self or unit.team == team:
			continue
		if unit.hp <= 0:
			continue
		var distance := global_position.distance_to(unit.global_position)
		if distance < nearest:
			nearest = distance
			nearby_enemy = unit
	target = nearby_enemy
	var desired := Vector2.ZERO
	if target != null:
		if nearest > 34:
			desired = (target.global_position - global_position).normalized()
		elif combat_cooldown <= 0:
			_attack(target)
	else:
		if wander_timer <= 0 or global_position.distance_to(wander_target) < 20:
			_choose_wander()
			wander_timer = randf_range(2.0, 5.0)
		desired = (wander_target - global_position).normalized()
	velocity = desired * speed * 10.0
	move_and_slide()
	queue_redraw()

func _attack(victim: Node2D) -> void:
	combat_cooldown = 0.65
	if not victim.has_method("take_damage"):
		return
	var damage := maxi(4, attack - victim.defense / 3)
	var my_data := PokemonDatabase.get_species(species_id)
	var victim_data := PokemonDatabase.get_species(victim.species_id)
	if my_data.get("strength", "") == victim_data.get("type", ""):
		damage = int(damage * 1.25)
	elif my_data.get("weakness", "") == victim_data.get("type", ""):
		damage = int(damage * 0.8)
	victim.take_damage(damage)

func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)
	if hp <= 0:
		defeated.emit(self)
		queue_free()

func _draw() -> void:
	var data := PokemonDatabase.get_species(species_id)
	var type := str(data.get("type", "Neutral"))
	var body := Color("67b84d")
	if type == "Fire":
		body = Color("e85b4f")
	elif type == "Water":
		body = Color("4e9bd5")
	draw_rect(Rect2(-14, -14, 28, 28), body)
	draw_rect(Rect2(-8, -20, 16, 7), body)
	draw_rect(Rect2(-14, -4, 5, 8), Color("f4e5a1"))
	draw_rect(Rect2(9, -4, 5, 8), Color("f4e5a1"))
	draw_rect(Rect2(-11, 12, 8, 5), Color("3a2d20"))
	draw_rect(Rect2(3, 12, 8, 5), Color("3a2d20"))
	if hp < max_hp:
		draw_rect(Rect2(-15, -25, 30, 4), Color("172117"))
		draw_rect(Rect2(-14, -24, 28 * float(hp) / float(max_hp), 2), Color("72cf70"))
