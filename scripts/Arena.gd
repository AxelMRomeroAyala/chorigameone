extends Node2D

const PlayerScene := preload("res://scenes/Player.tscn")
const RoachScene := preload("res://scenes/Roach.tscn")

var player: Node2D
var roaches: Array[Node] = []
var wave := 0
var status_label := Label.new()
var health_label := Label.new()
var instructions_label := Label.new()

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.08, 0.09, 0.11))
	_setup_input()
	_spawn_player()
	_setup_camera()
	_setup_ui()
	_spawn_wave()

func _setup_input() -> void:
	_add_key_action("p1_left", [KEY_A, KEY_LEFT])
	_add_key_action("p1_right", [KEY_D, KEY_RIGHT])
	_add_key_action("p1_up", [KEY_W, KEY_UP])
	_add_key_action("p1_down", [KEY_S, KEY_DOWN])
	_add_key_action("p1_jump", [KEY_SPACE])
	_add_key_action("p1_attack", [KEY_J])
	_add_key_action("p1_special", [KEY_K])
	_add_joy_motion_action("p1_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_motion_action("p1_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_motion_action("p1_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_motion_action("p1_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_button_action("p1_jump", JOY_BUTTON_A)
	_add_joy_button_action("p1_attack", JOY_BUTTON_X)
	_add_joy_button_action("p1_special", JOY_BUTTON_Y)

func _add_key_action(action_name: StringName, keys: Array[int]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action_name, event)

func _add_joy_button_action(action_name: StringName, button: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	InputMap.action_add_event(action_name, event)

func _add_joy_motion_action(action_name: StringName, axis: int, axis_value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = axis_value
	InputMap.action_add_event(action_name, event)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.11, 0.12, 0.14))
	draw_rect(Rect2(0, 280, 1280, 390), Color(0.18, 0.18, 0.18))
	draw_rect(Rect2(0, 520, 1280, 8), Color(0.78, 0.68, 0.32))
	draw_rect(Rect2(0, 350, 1280, 4), Color(0.28, 0.28, 0.28))
	draw_rect(Rect2(0, 620, 1280, 100), Color(0.08, 0.18, 0.13))

	draw_rect(Rect2(0, 250, 1280, 35), Color(0.26, 0.26, 0.27))
	for x in range(30, 1280, 120):
		draw_rect(Rect2(x, 266, 56, 5), Color(0.92, 0.86, 0.68))

	draw_colored_polygon(PackedVector2Array([Vector2(610, 70), Vector2(646, 70), Vector2(666, 278), Vector2(590, 278)]), Color(0.78, 0.76, 0.68))
	draw_colored_polygon(PackedVector2Array([Vector2(628, 36), Vector2(610, 70), Vector2(646, 70)]), Color(0.92, 0.90, 0.80))
	draw_rect(Rect2(568, 276, 122, 16), Color(0.55, 0.54, 0.49))
func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	player.position = Vector2(340, 500)
	player.health_changed.connect(_on_player_health_changed)
	add_child(player)

func _setup_camera() -> void:
	var camera := Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1280
	camera.limit_bottom = 720
	camera.zoom = Vector2(1, 1)
	player.add_child(camera)
	camera.make_current()

func _setup_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	health_label.position = Vector2(24, 20)
	health_label.add_theme_font_size_override("font_size", 22)
	ui.add_child(health_label)

	status_label.position = Vector2(24, 52)
	status_label.add_theme_font_size_override("font_size", 18)
	ui.add_child(status_label)

	instructions_label.position = Vector2(24, 660)
	instructions_label.text = "Move: WASD/Arrows/Left Stick   Jump: Space/A   Punch: J/X   Glowing Punch: K/Y"
	instructions_label.add_theme_font_size_override("font_size", 18)
	ui.add_child(instructions_label)

func _spawn_wave() -> void:
	wave += 1
	var spawn_points := [
		Vector2(920, 470),
		Vector2(1020, 560),
		Vector2(820, 350),
		Vector2(1080, 430)
	]
	var count: int = min(2 + wave, 4)
	for index in range(count):
		var roach := RoachScene.instantiate()
		roach.position = spawn_points[index]
		roach.target = player
		roach.died.connect(_on_roach_died)
		add_child(roach)
		roaches.append(roach)
	status_label.text = "Wave %d: clear the comic roaches" % wave

func _on_roach_died(roach: Node) -> void:
	roaches.erase(roach)
	if roaches.is_empty():
		if wave < 3:
			status_label.text = "Wave cleared"
			get_tree().create_timer(1.0).timeout.connect(_spawn_wave)
		else:
			status_label.text = "Prototype clear: El Rey owns the Obelisco"

func _on_player_health_changed(current: int, maximum: int) -> void:
	health_label.text = "El Rey HP: %d / %d" % [current, maximum]
