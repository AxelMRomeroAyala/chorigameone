extends CharacterBody2D

signal died(roach: Node)

const HealthBarScene := preload("res://scripts/HealthBar.gd")

const WALK_SPEED := 105.0
const TACKLE_SPEED := 360.0
const ARENA_MIN := Vector2(80, 300)
const ARENA_MAX := Vector2(1200, 625)

var max_health := 36
var health := 36
var target: Node2D
var facing := -1
var stun_time := 0.0
var tackle_time := 0.0
var tackle_cooldown := 1.1
var tackle_has_hit := false
var knockback_velocity := Vector2.ZERO

@onready var body_collision: CollisionShape2D = $BodyCollision
@onready var tackle_hitbox: Area2D = $TackleHitbox
@onready var tackle_shape: CollisionShape2D = $TackleHitbox/TackleShape

var visual := Node2D.new()
var body := Polygon2D.new()
var head := Polygon2D.new()
var antenna_left := Line2D.new()
var antenna_right := Line2D.new()
var shadow := Polygon2D.new()
var health_bar: Node2D

func _ready() -> void:
	var body_shape := RectangleShape2D.new()
	body_shape.size = Vector2(44, 52)
	body_collision.shape = body_shape
	var attack_shape := RectangleShape2D.new()
	attack_shape.size = Vector2(58, 34)
	tackle_shape.shape = attack_shape
	tackle_hitbox.position = Vector2(-44, -20)

	add_child(shadow)
	shadow.color = Color(0, 0, 0, 0.22)
	shadow.polygon = PackedVector2Array([Vector2(-24, -4), Vector2(24, -4), Vector2(31, 1), Vector2(24, 6), Vector2(-24, 6), Vector2(-31, 1)])

	add_child(visual)
	visual.add_child(body)
	visual.add_child(head)
	visual.add_child(antenna_left)
	visual.add_child(antenna_right)
	body.color = Color(0.34, 0.17, 0.08)
	body.polygon = PackedVector2Array([Vector2(-24, -46), Vector2(20, -48), Vector2(28, -8), Vector2(12, 12), Vector2(-14, 12), Vector2(-30, -8)])
	head.color = Color(0.47, 0.24, 0.10)
	head.polygon = PackedVector2Array([Vector2(-18, -68), Vector2(14, -68), Vector2(22, -54), Vector2(12, -42), Vector2(-14, -42), Vector2(-23, -54)])
	for antenna in [antenna_left, antenna_right]:
		antenna.default_color = Color(0.08, 0.035, 0.02)
		antenna.width = 3.0
	antenna_left.points = PackedVector2Array([Vector2(-8, -66), Vector2(-23, -86)])
	antenna_right.points = PackedVector2Array([Vector2(8, -66), Vector2(25, -84)])

	health_bar = HealthBarScene.new()
	health_bar.position = Vector2(0, -88)
	health_bar.size = Vector2(50, 6)
	health_bar.fill_color = Color(0.9, 0.35, 0.22)
	add_child(health_bar)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		velocity = Vector2.ZERO
		return

	stun_time = maxf(stun_time - delta, 0.0)
	tackle_cooldown = maxf(tackle_cooldown - delta, 0.0)

	if stun_time > 0.0:
		velocity = knockback_velocity
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 950.0 * delta)
	elif tackle_time > 0.0:
		_update_tackle(delta)
	else:
		_chase_or_tackle()

	move_and_slide()
	position.x = clampf(position.x, ARENA_MIN.x, ARENA_MAX.x)
	position.y = clampf(position.y, ARENA_MIN.y, ARENA_MAX.y)
	z_index = int(position.y)
	_update_visuals()

func _chase_or_tackle() -> void:
	var to_target := target.global_position - global_position
	if absf(to_target.x) > 8.0:
		facing = 1 if to_target.x > 0.0 else -1

	if tackle_cooldown <= 0.0 and absf(to_target.x) < 175.0 and absf(to_target.y) < 36.0:
		tackle_time = 0.38
		tackle_has_hit = false
		tackle_hitbox.monitoring = true
		tackle_shape.disabled = false
		return

	var move := Vector2(
		1.0 if to_target.x > 0.0 else -1.0,
		(1.0 if to_target.y > 0.0 else -1.0) * 0.55
	)
	if absf(to_target.x) < 48.0:
		move.x = 0.0
	if absf(to_target.y) < 18.0:
		move.y = 0.0
	velocity = move.normalized() * WALK_SPEED

func _update_tackle(delta: float) -> void:
	tackle_time -= delta
	velocity = Vector2(TACKLE_SPEED * facing, 0)
	if not tackle_has_hit and tackle_time <= 0.22:
		tackle_has_hit = true
		for body_node in tackle_hitbox.get_overlapping_bodies():
			if body_node.has_method("take_hit"):
				body_node.take_hit(8, Vector2(190 * facing, 0))

	if tackle_time <= 0.0:
		tackle_cooldown = 1.4
		tackle_hitbox.monitoring = false
		tackle_shape.disabled = true

func take_hit(amount: int, knockback: Vector2, special := false) -> void:
	health = max(health - amount, 0)
	health_bar.set_values(health, max_health)
	stun_time = 0.18 if not special else 0.32
	knockback_velocity = knockback
	if health <= 0:
		died.emit(self)
		queue_free()

func _update_visuals() -> void:
	visual.scale.x = facing
	tackle_hitbox.position.x = 44 * facing
	visual.modulate = Color(1.0, 0.82, 0.72) if stun_time > 0.0 else Color.WHITE
