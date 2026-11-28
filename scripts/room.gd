extends Node3D

const BUTTON_STYLE = ""

var player: CharacterBody3D
var camera: Camera3D
var hud: CanvasLayer
var message_label: Label
var battery_label: Label
var has_key := false
var door_open := false
var flashlight_on := true
var battery := 100.0
var started := false
var scare_count := 0
var interactables: Dictionary = {}
var touch_points: Dictionary = {}
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var look_touch := -1
var last_look := Vector2.ZERO
const MOVE_SPEED := 3.0
const LOOK_SENSITIVITY := 0.0035

func _process(delta: float) -> void:
	if not started or not is_instance_valid(player):
		return
	var move := Vector2.ZERO
	if move_vector.length() > 0.08:
		move = move_vector
	else:
		move = Vector2(
			float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		)
	var direction := player.global_transform.basis * Vector3(move.x, 0, move.y)
	if direction.length() > 0.01:
		direction = direction.normalized()
	player.velocity.x = direction.x * MOVE_SPEED
	player.velocity.z = direction.z * MOVE_SPEED
	player.velocity.y -= 18.0 * delta
	player.move_and_slide()
	if flashlight_on:
		battery = maxf(0.0, battery - delta * 0.12)
	if battery_label:
		battery_label.text = "BATTERY  %d%%" % int(battery)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.48:
				move_origin = event.position
				move_vector = Vector2.ZERO
			else:
				look_touch = event.index
				last_look = event.position
		else:
			touch_points.erase(event.index)
			if event.index == look_touch:
				look_touch = -1
			if touch_points.is_empty():
				move_vector = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == look_touch:
			var delta_look: Vector2 = event.position - last_look
			player.rotate_y(-delta_look.x * LOOK_SENSITIVITY)
			camera.rotate_x(-delta_look.y * LOOK_SENSITIVITY)
			camera.rotation.x = clampf(camera.rotation.x, -1.2, 1.2)
			last_look = event.position
		elif event.position.x < get_viewport().get_visible_rect().size.x * 0.48:
			var v: Vector2 = (event.position - move_origin) / 70.0
			move_vector = Vector2(clampf(v.x, -1.0, 1.0), clampf(v.y, -1.0, 1.0))


func _ready() -> void:
	_build_room()
	_build_player()
	_build_lighting()
	_build_hud()
	_show_message("الغرفة صامتة... أكثر مما ينبغي.")
	# CI visual test: --map=10 starts gameplay and --shot=path saves a real rendered frame.
	var user_args := OS.get_cmdline_user_args()
	var shot_path := ""
	var auto_start := false
	for arg in user_args:
		if arg.begins_with("--shot="):
			shot_path = arg.trim_prefix("--shot=")
		elif arg.begins_with("--map="):
			auto_start = true
	if auto_start:
		_start_game()
	if not shot_path.is_empty():
		_capture_test_screenshot(shot_path)

func _material(color: Color, roughness := 0.82, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _box(parent: Node, name: String, size: Vector3, pos: Vector3, mat: Material, collision := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var n := MeshInstance3D.new()
	n.name = name
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	parent.add_child(n)
	if collision:
		var body := StaticBody3D.new()
		body.name = name + "_Collision"
		parent.add_child(body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		body.position = pos
	return n

func _build_room() -> void:
	var walls := _material(Color(0.105,0.105,0.12))
	var floor_mat := _material(Color(0.12,0.095,0.105))
	var trim := _material(Color(0.035,0.033,0.042),0.45)
	var rust := _material(Color(0.22,0.105,0.06),0.68)
	_box(self,"Floor",Vector3(10,0.25,12),Vector3(0,-0.15,0),floor_mat,true)
	_box(self,"Ceiling",Vector3(10,0.25,12),Vector3(0,3.8,0),trim,true)
	_box(self,"BackWall",Vector3(10,3.8,0.25),Vector3(0,1.75,-6),walls,true)
	_box(self,"LeftWall",Vector3(0.25,3.8,12),Vector3(-5,1.75,0),walls,true)
	_box(self,"RightWall",Vector3(0.25,3.8,12),Vector3(5,1.75,0),walls,true)
	_box(self,"FrontWallLeft",Vector3(3.5,3.8,0.25),Vector3(-3.25,1.75,6),walls,true)
	_box(self,"FrontWallRight",Vector3(3.5,3.8,0.25),Vector3(3.25,1.75,6),walls,true)
	_box(self,"DoorFrameTop",Vector3(3,0.35,0.35),Vector3(0,3.55,6),rust)
	_box(self,"DoorFrameLeft",Vector3(0.25,3.2,0.35),Vector3(-1.4,1.85,6),rust)
	_box(self,"DoorFrameRight",Vector3(0.25,3.2,0.35),Vector3(1.4,1.85,6),rust)
	var door := _box(self,"LockedDoor",Vector3(2.55,3.05,0.18),Vector3(0,1.8,5.88),_material(Color(0.075,0.045,0.038)),true)
	interactables["door"] = door
	_box(self,"BedBase",Vector3(2.8,0.5,4.2),Vector3(-2.65,0.25,-1.1),trim,true)
	_box(self,"Mattress",Vector3(2.65,0.28,4.05),Vector3(-2.65,0.62,-1.1),_material(Color(0.28,0.25,0.27)))
	_box(self,"Pillow",Vector3(1.0,0.2,0.65),Vector3(-2.65,0.83,-2.65),_material(Color(0.48,0.44,0.43)))
	var key := _box(self,"RustyKey",Vector3(0.18,0.035,0.48),Vector3(-2.65,0.96,-2.65),_material(Color(0.72,0.48,0.16),0.35,0.65))
	interactables["key"] = key
	_box(self,"Nightstand",Vector3(0.9,0.8,0.9),Vector3(-4.0,0.4,-2.5),rust,true)
	_box(self,"WindowDark",Vector3(2.2,1.65,0.08),Vector3(0,2.0,-5.82),_material(Color(0.015,0.035,0.065),0.2))
	_box(self,"WindowFrame",Vector3(2.45,0.12,0.2),Vector3(0,2.85,-5.7),trim)
	_box(self,"WindowSill",Vector3(2.45,0.14,0.2),Vector3(0,1.15,-5.7),trim)
	_box(self,"WindowBar",Vector3(0.1,1.7,0.2),Vector3(0,2,-5.7),trim)
	_box(self,"Wardrobe",Vector3(1.7,2.8,1.0),Vector3(3.65,1.25,-3.9),trim,true)
	# Wardrobe door seams and aged brass handles.
	_box(self,"WardrobeSeam",Vector3(0.025,2.55,0.025),Vector3(3.65,1.25,-3.37),rust)
	_box(self,"WardrobeHandleL",Vector3(0.045,0.32,0.045),Vector3(3.43,1.25,-3.34),_material(Color(0.48,0.31,0.12),0.3,0.7))
	_box(self,"WardrobeHandleR",Vector3(0.045,0.32,0.045),Vector3(3.87,1.25,-3.34),_material(Color(0.48,0.31,0.12),0.3,0.7))
	# Room skirting, ceiling trim and worn floor plank seams.
	_box(self,"BackSkirting",Vector3(9.5,0.16,0.08),Vector3(0,0.02,-5.82),trim)
	_box(self,"LeftSkirting",Vector3(0.08,0.16,11.5),Vector3(-4.82,0.02,0),trim)
	_box(self,"RightSkirting",Vector3(0.08,0.16,11.5),Vector3(4.82,0.02,0),trim)
	_box(self,"CeilingTrimBack",Vector3(9.5,0.12,0.12),Vector3(0,3.58,-5.82),trim)
	# A ceiling fixture gives the player a readable light source.
	_box(self,"CeilingLampBase",Vector3(0.9,0.08,0.55),Vector3(0,3.62,0),rust)
	_box(self,"CeilingLampGlass",Vector3(0.72,0.035,0.38),Vector3(0,3.56,0),_material(Color(0.72,0.58,0.36),0.25))
	# Bedside drawer fronts and metal pulls.
	_box(self,"NightstandDrawer",Vector3(0.78,0.22,0.035),Vector3(-4.0,0.53,-2.03),trim)
	_box(self,"NightstandPull",Vector3(0.16,0.035,0.035),Vector3(-4.0,0.53,-1.99),_material(Color(0.52,0.37,0.19),0.3,0.7))
	for i in range(5):
		_box(self,"FloorBoard_%d" % i,Vector3(0.025,0.01,10.5),Vector3(-4+i*2,0.0,0),_material(Color(0.19,0.14,0.15)))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0,0,2.7)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.65
	collision.shape = capsule
	collision.position.y = 0.82
	player.add_child(collision)
	camera = Camera3D.new()
	camera.position = Vector3(0,1.55,0)
	camera.fov = 82
	camera.current = true
	player.add_child(camera)
	var lamp := SpotLight3D.new()
	lamp.name = "Flashlight"
	lamp.light_color = Color(0.78,0.84,1.0)
	lamp.light_energy = 4.2
	lamp.spot_range = 13
	lamp.spot_angle = 34
	lamp.shadow_enabled = true
	lamp.position = Vector3(0,0,-0.2)
	camera.add_child(lamp)
	camera.set_meta("lamp",lamp)

func _build_lighting() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.008,0.01,0.018)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.16,0.18,0.24)
	e.ambient_light_energy = 0.88
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.fog_enabled = true
	e.fog_light_color = Color(0.12,0.14,0.2)
	e.fog_density = 0.012
	env.environment = e
	add_child(env)
	var ceiling := OmniLight3D.new()
	ceiling.position = Vector3(0,3.1,0)
	ceiling.light_color = Color(0.72,0.64,0.55)
	ceiling.light_energy = 1.05
	ceiling.omni_range = 10
	ceiling.shadow_enabled = true
	add_child(ceiling)
	var window_light := OmniLight3D.new()
	window_light.position = Vector3(0,2.1,-5.1)
	window_light.light_color = Color(0.12,0.28,0.55)
	window_light.light_energy = 0.48
	window_light.omni_range = 5
	add_child(window_light)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-32, -28, 0)
	fill.light_color = Color(0.42, 0.48, 0.62)
	fill.light_energy = 0.42
	fill.shadow_enabled = true
	add_child(fill)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	var panel := ColorRect.new()
	panel.color = Color(0.015,0.012,0.02,0.72)
	panel.anchor_right = 1.0
	panel.offset_left = 18
	panel.offset_right = -18
	panel.offset_top = 22
	panel.offset_bottom = 108
	hud.add_child(panel)
	message_label = Label.new()
	message_label.anchor_right = 1.0
	message_label.offset_left = 30
	message_label.offset_right = -30
	message_label.offset_top = 35
	message_label.offset_bottom = 90
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size",28)
	message_label.add_theme_color_override("font_color",Color(0.88,0.84,0.9))
	hud.add_child(message_label)
	battery_label = Label.new()
	battery_label.position = Vector2(-250,-250)
	battery_label.add_theme_font_size_override("font_size",24)
	hud.add_child(battery_label)
	var start := _button("ابدأ - ROOM 13",Vector2(0.5,0.78),Vector2(300,76))
	start.pressed.connect(_start_game)
	var controls := [
		["تفحّص",Vector2(0.14,0.91),_inspect],
		["المفتاح",Vector2(0.38,0.91),_take_key],
		["الباب",Vector2(0.62,0.91),_door],
		["المصباح",Vector2(0.86,0.91),_flashlight]
	]
	for item in controls:
		var b := _button(item[0],item[1],Vector2(132,54))
		b.visible = false
		b.pressed.connect(item[2])
		b.set_meta("game_control",true)

func _button(caption: String, anchor: Vector2, size: Vector2) -> Button:
	var b := Button.new()
	b.text = caption
	b.anchor_left = anchor.x
	b.anchor_right = anchor.x
	b.anchor_top = anchor.y
	b.anchor_bottom = anchor.y
	b.offset_left = -size.x/2
	b.offset_right = size.x/2
	b.offset_top = -size.y/2
	b.offset_bottom = size.y/2
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_color_override("font_color",Color(0.95,0.9,0.95))
	b.add_theme_stylebox_override("normal",_button_style(Color(0.12,0.07,0.12,0.9)))
	b.add_theme_stylebox_override("hover",_button_style(Color(0.25,0.12,0.24,0.96)))
	b.add_theme_stylebox_override("pressed",_button_style(Color(0.36,0.16,0.29,1)))
	hud.add_child(b)
	return b

func _button_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=color
	s.border_color=Color(0.55,0.32,0.5)
	s.set_border_width_all(2)
	s.set_corner_radius_all(12)
	s.content_margin_left=14
	s.content_margin_right=14
	return s

func _start_game() -> void:
	started = true
	for child in hud.get_children():
		if child is Button:
			child.visible = child.has_meta("game_control")
	_show_message("فتّش الغرفة... ولا تثق في الظلال.")

func _show_message(s: String) -> void:
	if message_label:
		message_label.text = s
	if battery_label:
		battery_label.text = "BATTERY  %d%%" % int(battery)

func _inspect() -> void:
	scare_count += 1
	if scare_count >= 2:
		_show_message("هناك شيء يتحرّك خلفك. لا تلتفت.")
		_spawn_shadow()
	else:
		_show_message("نافذة مغلقة... وصوت خدش يأتي من الخزانة.")

func _take_key() -> void:
	if has_key:
		_show_message("المفتاح في يدك. الباب ينتظر.")
	else:
		has_key=true
		interactables["key"].visible=false
		_show_message("أخذت المفتاح الصدئ. سمعت نفسًا قريبًا.")

func _door() -> void:
	if not has_key:
		_show_message("الباب موصد. المفتاح تحت الوسادة.")
		return
	door_open=true
	interactables["door"].visible=false
	_show_message("انفتح الباب... لكن الممر ليس كما تتذكره.")

func _flashlight() -> void:
	flashlight_on = not flashlight_on
	var lamp: SpotLight3D = camera.get_meta("lamp")
	lamp.visible=flashlight_on
	if flashlight_on:
		battery=maxf(0,battery-7)
	_show_message("ضوء المصباح يضعف..." if battery<25 else "المصباح: %s" % ("مضاء" if flashlight_on else "مطفأ"))

func _spawn_shadow() -> void:
	if has_node("ShadowFigure"):
		return
	var figure := _box(self,"ShadowFigure",Vector3(0.75,2.5,0.35),Vector3(0.3,1.2,-4.4),_material(Color(0.008,0.006,0.012)))
	figure.rotation.y=0.35


func _capture_test_screenshot(path: String) -> void:
	# Wait for rendering/import and several frames before reading the viewport.
	for frame in range(90):
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if image.is_empty():
		push_error("VISUAL_TEST_FAILED: viewport image is empty")
		get_tree().quit(2)
		return
	var error := image.save_png(path)
	if error != OK:
		push_error("VISUAL_TEST_FAILED: could not save screenshot, error %d" % error)
		get_tree().quit(3)
		return
	print("VISUAL_TEST_SCREENSHOT=" + path + " size=" + str(image.get_size()))
	get_tree().quit()
