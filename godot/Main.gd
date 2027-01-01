extends Node3D

class VirtualJoystick:
	extends Control
	signal vector_changed(value: Vector2)
	var knob := Vector2.ZERO
	var active := false
	var finger := -1
	func _ready() -> void:
		custom_minimum_size = Vector2(150, 150)
		mouse_filter = Control.MOUSE_FILTER_STOP
		queue_redraw()
	func _draw() -> void:
		var center := size * 0.5
		draw_circle(center, 67.0, Color(0.04, 0.07, 0.09, 0.42))
		draw_arc(center, 67.0, 0, TAU, 64, Color(0.85, 0.9, 1, 0.65), 3.0)
		draw_circle(center + knob, 29.0, Color(0.75, 0.84, 0.92, 0.78))
		draw_arc(center + knob, 29.0, 0, TAU, 48, Color.WHITE, 2.0)
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed:
				active = true
				finger = event.index
				_update_knob(event.position)
			elif event.index == finger:
				active = false
				finger = -1
				knob = Vector2.ZERO
				vector_changed.emit(Vector2.ZERO)
				queue_redraw()
		elif event is InputEventScreenDrag and active and event.index == finger:
			_update_knob(event.position)
		elif event is InputEventMouseButton:
			if event.pressed:
				active = true
				_update_knob(event.position)
			else:
				active = false
				knob = Vector2.ZERO
				vector_changed.emit(Vector2.ZERO)
				queue_redraw()
		elif event is InputEventMouseMotion and active:
			_update_knob(event.position)
	func _update_knob(point: Vector2) -> void:
		var delta := point - size * 0.5
		if delta.length() > 48.0:
			delta = delta.normalized() * 48.0
		knob = delta
		vector_changed.emit(Vector2(delta.x / 48.0, delta.y / 48.0))
		queue_redraw()

var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var move_vector := Vector2.ZERO
var yaw := 0.0
var pitch := -0.18
var run_mode := false
var npc_nodes: Array[CharacterBody3D] = []
var npc_names := ["Алишер", "Малика", "Бекзод", "Сардор", "Зарина", "Рустам"]
var status_label: Label
var talk_button: Button
var dialogue_panel: PanelContainer
var dialogue_label: Label
var active_npc: CharacterBody3D
var joystick: VirtualJoystick
var player_parts: Array[MeshInstance3D] = []
var npc_parts: Dictionary = {}
var walk_clock := 0.0

func _ready() -> void:
	randomize()
	_build_lighting()
	_build_ground()
	_build_city()
	_build_player()
	_build_npcs()
	_build_ui()

func _material(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _textured_material(base: Color, tile := false) -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var wave := sin(float(x) * 0.23) * 0.018 + cos(float(y) * 0.17) * 0.014
			var grain := randf_range(-0.035, 0.035)
			var c := base
			if tile:
				var grout := (x % 16 < 2 or y % 16 < 2)
				if grout:
					c = base.darkened(0.32)
				else:
					var motif := sin(float(x) * 0.42) * cos(float(y) * 0.42)
					c = base.lerp(Color("#23899a"), clamp((motif - 0.35) * 0.45, 0.0, 0.32))
			c = c.lightened(wave + grain)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.86
	mat.uv1_scale = Vector3(2, 2, 2)
	return mat

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, collision := true) -> void:
	var body: Node3D = StaticBody3D.new() if collision else Node3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	body.add_child(mesh)
	if collision:
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
	parent.add_child(body)

func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)

func _build_ground() -> void:
	_add_box(self, Vector3(180, 1, 180), Vector3(0, -0.55, 0), _textured_material(Color("#bcae91")))
	var road := _textured_material(Color("#55565a"))
	for x in range(-5, 6):
		_add_box(self, Vector3(4.2, 0.08, 180), Vector3(x * 12.0, 0.02, 0), road, false)
	for z in range(-5, 6):
		_add_box(self, Vector3(180, 0.08, 4.2), Vector3(0, 0.03, z * 12.0), road, false)
	var sidewalk := _textured_material(Color("#d8c9a9"))
	for x in range(-5, 6):
		for z in range(-5, 6):
			_add_box(self, Vector3(7.3, 0.12, 7.3), Vector3(x * 12.0, 0.08, z * 12.0), sidewalk, false)

func _build_city() -> void:
	var facade_colors := [Color("#d8b98a"), Color("#c99f70"), Color("#e2c99d"), Color("#b98e69"), Color("#d6c09a")]
	var tile_mat := _textured_material(Color("#287f91"), true)
	for x in range(-5, 6):
		for z in range(-5, 6):
			if abs(x) < 2 and abs(z) < 2:
				continue
			if (x + z) % 2 == 0:
				var h := randf_range(6.0, 13.0)
				var w := randf_range(5.0, 8.0)
				var px := x * 12.0
				var pz := z * 12.0
				var facade := _textured_material(facade_colors[randi() % facade_colors.size()])
				_add_box(self, Vector3(w, h, w), Vector3(px, h * 0.5, pz), facade)
				# Repeated windows, frames and decorative ceramic strips.
				for floor_i in range(1, int(h / 2.8)):
					for side_i in [-1, 1]:
						_add_box(self, Vector3(0.9, 1.15, 0.08), Vector3(px + side_i * 1.35, 1.2 + floor_i * 2.5, pz + w * 0.505), _material(Color("#315c69")), false)
						_add_box(self, Vector3(1.15, 0.12, 0.12), Vector3(px + side_i * 1.35, 0.58 + floor_i * 2.5, pz + w * 0.53), _material(Color("#eee0c3")), false)
				if (x * z) % 3 == 0:
					_add_box(self, Vector3(w * 0.62, 1.0, 0.14), Vector3(px, h * 0.72, pz + w * 0.51), tile_mat, false)
	# Registan-inspired trio with patterned portals and decorative crowns.
	for i in range(3):
		var px := (i - 1) * 13.0
		_add_box(self, Vector3(10, 13, 2), Vector3(px, 6.5, -48), _textured_material(Color("#d5b17c")))
		_add_box(self, Vector3(4.5, 8.8, 0.25), Vector3(px, 5.3, -46.82), tile_mat, false)
		_add_box(self, Vector3(5.2, 0.35, 0.4), Vector3(px, 10.0, -46.65), _material(Color("#e9d1a4")), false)
		_add_box(self, Vector3(2.5, 2.5, 0.3), Vector3(px, 10.7, -46.7), tile_mat, false)

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation = rot
	node.material_override = mat
	parent.add_child(node)
	return node

func _make_human(clothes: Color, skin: Color, hair: Color, female_style := false) -> CharacterBody3D:
	var root := CharacterBody3D.new()
	var shirt := _material(clothes)
	var skin_mat := _material(skin)
	var hair_mat := _material(hair)
	var pants := _material(Color("#343b49") if not female_style else Color("#463b50"))
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.31
	torso_mesh.height = 0.82
	_part(root, torso_mesh, Vector3(0, 1.12, 0), shirt)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.235
	head_mesh.height = 0.47
	_part(root, head_mesh, Vector3(0, 1.78, 0), skin_mat)
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.245
	hair_mesh.height = 0.30
	_part(root, hair_mesh, Vector3(0, 1.94, -0.025), hair_mat)
	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.13
	leg_mesh.height = 0.78
	var left_leg := _part(root, leg_mesh, Vector3(-0.17, 0.47, 0), pants)
	var right_leg := _part(root, leg_mesh, Vector3(0.17, 0.47, 0), pants)
	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.105
	arm_mesh.height = 0.68
	var left_arm := _part(root, arm_mesh, Vector3(-0.40, 1.13, 0), shirt, Vector3(0, 0, -0.12))
	var right_arm := _part(root, arm_mesh, Vector3(0.40, 1.13, 0), shirt, Vector3(0, 0, 0.12))
	var shoe_mesh := BoxMesh.new()
	shoe_mesh.size = Vector3(0.27, 0.14, 0.42)
	_part(root, shoe_mesh, Vector3(-0.17, 0.08, -0.07), _material(Color("#24252a")))
	_part(root, shoe_mesh, Vector3(0.17, 0.08, -0.07), _material(Color("#24252a")))
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.9
	collision.shape = capsule
	collision.position.y = 0.95
	root.add_child(collision)
	root.set_meta("limbs", [left_leg, right_leg, left_arm, right_arm])
	return root

func _build_player() -> void:
	player = _make_human(Color("#315d9a"), Color("#b77e58"), Color("#25201d"))
	player.position = Vector3(0, 0, 8)
	add_child(player)
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.5, 0)
	player.add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 2.5, 6.8)
	camera.current = true
	camera.fov = 72
	camera_pivot.add_child(camera)
	camera.look_at(Vector3(0, 1.2, 0), Vector3.UP)

func _build_npcs() -> void:
	var outfits := [Color("#a45b3b"), Color("#6c8d57"), Color("#8c669a"), Color("#b48a45"), Color("#4c788b"), Color("#a45c70")]
	for i in range(npc_names.size()):
		var npc := _make_human(outfits[i], Color("#bd8965"), Color("#29221d"), i % 2 == 1)
		npc.position = Vector3(float(i - 3) * 4.0, 0, -12.0 - float(i % 2) * 5.0)
		npc.set_meta("npc_name", npc_names[i])
		npc.set_meta("walk_angle", randf() * TAU)
		add_child(npc)
		npc_nodes.append(npc)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var top := Label.new()
	top.text = "GTA: SAMARKAND  |  GODOT 4"
	top.position = Vector2(18, 14)
	top.add_theme_font_size_override("font_size", 19)
	layer.add_child(top)
	status_label = Label.new()
	status_label.text = "Гуляй по городу"
	status_label.position = Vector2(18, 44)
	status_label.add_theme_font_size_override("font_size", 15)
	layer.add_child(status_label)
	joystick = VirtualJoystick.new()
	joystick.anchor_left = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_right = 0.0
	joystick.anchor_bottom = 1.0
	joystick.position = Vector2(24, -174)
	joystick.vector_changed.connect(func(v: Vector2): move_vector = v)
	layer.add_child(joystick)
	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right.position = Vector2(-160, -150)
	right.add_theme_constant_override("separation", 8)
	layer.add_child(right)
	var run_button := Button.new()
	run_button.text = "БЕГ"
	run_button.custom_minimum_size = Vector2(132, 52)
	run_button.button_down.connect(func(): run_mode = true)
	run_button.button_up.connect(func(): run_mode = false)
	right.add_child(run_button)
	talk_button = Button.new()
	talk_button.text = "Поговорить"
	talk_button.custom_minimum_size = Vector2(132, 52)
	talk_button.visible = false
	talk_button.pressed.connect(_talk)
	right.add_child(talk_button)
	var center := Button.new()
	center.text = "К Регистану"
	center.custom_minimum_size = Vector2(132, 48)
	center.pressed.connect(func(): player.global_position = Vector3(0, 0, -34))
	right.add_child(center)
	dialogue_panel = PanelContainer.new()
	dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.position = Vector2(-190, -170)
	dialogue_panel.custom_minimum_size = Vector2(380, 110)
	dialogue_panel.visible = false
	layer.add_child(dialogue_panel)
	dialogue_label = Label.new()
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.text = "Привет!"
	dialogue_panel.add_child(dialogue_label)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			yaw -= event.relative.x * 0.006
			pitch = clamp(pitch - event.relative.y * 0.004, -0.75, 0.3)
			camera_pivot.rotation = Vector3(pitch, yaw, 0)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		yaw -= event.relative.x * 0.006
		pitch = clamp(pitch - event.relative.y * 0.004, -0.75, 0.3)
		camera_pivot.rotation = Vector3(pitch, yaw, 0)

func _physics_process(delta: float) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var direction := basis * Vector3(move_vector.x, 0, move_vector.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	var current_speed := 8.0 if run_mode else 4.5
	player.velocity.x = direction.x * current_speed
	player.velocity.z = direction.z * current_speed
	player.velocity.y -= 22.0 * delta
	player.move_and_slide()
	if direction.length() > 0.1:
		player.rotation.y = atan2(direction.x, direction.z)
	walk_clock += delta * (9.0 if run_mode else 6.0)
	var moving := direction.length() > 0.1
	var limbs: Array = player.get_meta("limbs")
	for i in range(limbs.size()):
		limbs[i].rotation.x = sin(walk_clock + (PI if i % 2 == 1 else 0.0)) * (0.65 if moving else 0.0)
	var closest: CharacterBody3D = null
	var closest_distance := 4.0
	for npc in npc_nodes:
		var d := npc.global_position.distance_to(player.global_position)
		if d < closest_distance:
			closest_distance = d
			closest = npc
		var target_angle: float = npc.get_meta("walk_angle")
		npc.global_position.x += cos(target_angle) * delta * 0.55
		npc.global_position.z += sin(target_angle) * delta * 0.55
		if randf() < delta * 0.12:
			npc.set_meta("walk_angle", randf() * TAU)
		npc.rotation.y = target_angle
		var npc_limbs: Array = npc.get_meta("limbs")
		for i in range(npc_limbs.size()):
			npc_limbs[i].rotation.x = sin(Time.get_ticks_msec() * 0.006 + (PI if i % 2 == 1 else 0.0)) * 0.25
	active_npc = closest
	talk_button.visible = closest != null
	if closest != null:
		status_label.text = "Рядом: " + str(closest.get_meta("npc_name"))
	else:
		status_label.text = "Гуляй по Самарканду"

func _talk() -> void:
	if active_npc == null:
		return
	var n := str(active_npc.get_meta("npc_name"))
	dialogue_label.text = n + ": Салом! Добро пожаловать в Самарканд. Регистан находится к северу отсюда."
	dialogue_panel.visible = true
