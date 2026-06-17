extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died

const HealthBarScene := preload("res://scripts/HealthBar.gd")

const WALK_SPEED := 230.0
const ATTACK_MOVE_SPEED := 70.0
const JUMP_SPEED := 560.0
const JUMP_GRAVITY := 1550.0
const ARENA_MIN := Vector2(80, 300)
const ARENA_MAX := Vector2(1200, 625)

var max_health := 100
var health := 100
var facing := 1
var jump_height := 0.0
var jump_velocity := 0.0
var combo_step := 0
var attack_time := 0.0
var attack_has_hit := false
var invulnerable_time := 0.0
var is_special := false

@onready var body_collision: CollisionShape2D = $BodyCollision
@onready var hitbox: Area2D = $AttackHitbox
@onready var hitbox_shape: CollisionShape2D = $AttackHitbox/AttackShape

var visual := Node2D.new()
var torso := Polygon2D.new()
var head := Polygon2D.new()
var fist := Polygon2D.new()
var shadow := Polygon2D.new()
var health_bar: Node2D

func _ready() -> void:
	var body_shape := RectangleShape2D.new()
	body_shape.size = Vector2(42, 64)
	body_collision.shape = body_shape
	var attack_shape := RectangleShape2D.new()
	attack_shape.size = Vector2(78, 42)
	hitbox_shape.shape = attack_shape
	hitbox.position = Vector2(54, -22)

	add_child(shadow)
	shadow.color = Color(0, 0, 0, 0.28)
	shadow.polygon = PackedVector2Array([Vector2(-28, -5), Vector2(28, -5), Vector2(36, 1), Vector2(28, 7), Vector2(-28, 7), Vector2(-36, 1)])

	add_child(visual)
	visual.add_child(torso)
	visual.add_child(head)
	visual.add_child(fist)
	torso.color = Color(0.16, 0.28, 0.95)
	torso.polygon = PackedVector2Array([Vector2(-22, -58), Vector2(20, -58), Vector2(26, -8), Vector2(14, 16), Vector2(-16, 16), Vector2(-28, -8)])
	head.color = Color(0.92, 0.72, 0.55)
	head.polygon = PackedVector2Array([Vector2(-16, -84), Vector2(14, -84), Vector2(20, -70), Vector2(14, -56), Vector2(-14, -56), Vector2(-20, -70)])
	fist.color = Color(1.0, 0.84, 0.25)
	fist.polygon = PackedVector2Array([Vector2(18, -44), Vector2(39, -42), Vector2(45, -28), Vector2(35, -17), Vector2(17, -22)])

	health_bar = HealthBarScene.new()
	health_bar.position = Vector2(0, -106)
	health_bar.size = Vector2(72, 8)
	add_child(health_bar)
	health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	_update_jump(delta)
	_update_attack(delta)
	_update_movement()
	move_and_slide()
	position.x = clampf(position.x, ARENA_MIN.x, ARENA_MAX.x)
	position.y = clampf(position.y, ARENA_MIN.y, ARENA_MAX.y)
	z_index = int(position.y)
	_update_visuals()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("p1_jump") and jump_height <= 0.0:
		jump_velocity = JUMP_SPEED
	if event.is_action_pressed("p1_attack"):
		_start_attack(false)
	if event.is_action_pressed("p1_special"):
		_start_attack(true)

func _update_movement() -> void:
	var input_vector := Input.get_vector("p1_left", "p1_right", "p1_up", "p1_down")
	if absf(input_vector.x) > 0.05:
		facing = 1 if input_vector.x > 0.0 else -1

	var speed := ATTACK_MOVE_SPEED if attack_time > 0.0 else WALK_SPEED
	velocity = input_vector * speed

func _update_jump(delta: float) -> void:
	if jump_height > 0.0 or jump_velocity > 0.0:
		jump_height += jump_velocity * delta
		jump_velocity -= JUMP_GRAVITY * delta
		if jump_height <= 0.0:
			jump_height = 0.0
			jump_velocity = 0.0

func _start_attack(special: bool) -> void:
	if attack_time > 0.0:
		return
	is_special = special
	attack_time = 0.42 if special else 0.26
	attack_has_hit = false
	if special:
		combo_step = 0
	else:
		combo_step = (combo_step + 1) % 3
	hitbox.monitoring = true
	hitbox_shape.disabled = false

func _update_attack(delta: float) -> void:
	if attack_time <= 0.0:
		return

	attack_time -= delta
	if not attack_has_hit and attack_time <= (0.25 if is_special else 0.14):
		attack_has_hit = true
		_apply_attack_hit()

	if attack_time <= 0.0:
		hitbox.monitoring = false
		hitbox_shape.disabled = true

func _apply_attack_hit() -> void:
	hitbox.position = Vector2(58 * facing, -24)
	var damage := 22 if is_special else 10 + combo_step * 3
	var knockback := Vector2(260 * facing, 35) if is_special else Vector2(145 * facing, 20)
	for body in hitbox.get_overlapping_bodies():
		if body.has_method("take_hit"):
			body.take_hit(damage, knockback, is_special)

func take_hit(amount: int, knockback: Vector2) -> void:
	if invulnerable_time > 0.0:
		return
	health = max(health - amount, 0)
	health_bar.set_values(health, max_health)
	health_changed.emit(health, max_health)
	invulnerable_time = 0.5
	velocity = knockback
	if health <= 0:
		died.emit()

func _update_visuals() -> void:
	visual.position.y = -jump_height
	health_bar.position.y = -106 - jump_height
	visual.scale.x = facing
	hitbox.position.x = 58 * facing
	shadow.scale = Vector2(1.0 - minf(jump_height / 420.0, 0.35), 1.0 - minf(jump_height / 420.0, 0.35))
	fist.color = Color(1.0, 0.95, 0.2) if is_special and attack_time > 0.0 else Color(1.0, 0.84, 0.25)
	visual.modulate = Color(1.0, 0.75, 0.75) if invulnerable_time > 0.0 else Color.WHITE
