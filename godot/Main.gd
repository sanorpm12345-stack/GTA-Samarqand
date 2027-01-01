extends Node3D

const CITY_SIZE := 12
var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var move_vector := Vector2.ZERO
var look_touch := -1
var last_look := Vector2.ZERO
var yaw := 0.0
var pitch := -0.18
var speed := 5.0
var run_mode := false
var npc_nodes: Array[CharacterBody3D] = []
var npc_names := ["Алишер", "Малика", "Бекзод", "Сардор", "Зарина", "Рустам"]
var status_label: Label
var talk_button: Button
var dialogue_panel: PanelContainer
var dialogue_label: Label
var active_npc: CharacterBody3D

func _ready() -> void:
	_build_lighting()
	_build_ground()
	_build_city()
	_build_player()
	_build_npcs()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)

func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, collision := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _material(color)
	body.add_child(mesh)
	if collision:
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
	parent.add_child(body)
	return body

func _build_ground() -> void:
	_box(self, Vector3(180, 1, 180), Vector3(0, -0.55, 0), Color("#b7a98b"))
	for x in range(-5, 6):
		_box(self, Vector3(3.5, 0.08, 180), Vector3(x * 12.0, 0.02, 0), Color("#77716a"), false)
	for z in range(-5, 6):
		_box(self, Vector3(180, 0.08, 3.5), Vector3(0, 0.03, z * 12.0), Color("#77716a"), false)

func _build_city() -> void:
	var palette := [Color("#d8b98a"), Color("#c99f70"), Color("#e2c99d"), Color("#b98e69"), Color("#d6c09a")]
	for x in range(-5, 6):
		for z in range(-5, 6):
			if abs(x) < 2 and abs(z) < 2:
				continue
			if (x + z) % 2 == 0:
				var h := randf_range(5.0, 12.0)
				var w := randf_range(5.0, 8.0)
				_box(self, Vector3(w, h, w), Vector3(x * 12.0, h * 0.5, z * 12.0), palette[randi() % palette.size()])
				# Simple blue tile accent on selected facades.
				if (x * z) % 3 == 0:
					_box(self, Vector3(w * 0.55, 1.1, 0.12), Vector3(x * 12.0, h * 0.68, z * 12.0 + w * 0.51), Color("#247a91"), false)
	# Registan-inspired landmark: three monumental facades and blue central portal.
	for i in range(3):
		var x := (i - 1) * 13.0
		_box(self, Vector3(10, 13, 2), Vector3(x, 6.5, -48), Color("#d5b17c"))
		_box(self, Vector3(4.2, 8.5, 0.25), Vector3(x, 5.5, -46.85), Color("#176d83"), false)
		_box(self, Vector3(2.5, 2.5, 0.3), Vector3(x, 10.3, -46.8), Color("#248ca0"), false)

func _make_person(color: Color, height := 1.8) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = height
	var mesh := MeshInstance3D.new()
	mesh.mesh = capsule
	mesh.position.y = height * 0.5
	mesh.material_override = _material(color)
	body.add_child(mesh)
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = height
	shape_node.shape = shape
	shape_node.position.y = height * 0.5
	body.add_child(shape_node)
	return body

func _build_player() -> void:
	player = _make_person(Color("#315d9a"))
	player.position = Vector3(0, 0, 8)
	add_child(player)
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.45, 0)
	player.add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 2.5, 6.5)
	camera.current = true
	camera.fov = 72
	camera_pivot.add_child(camera)
	camera.look_at(Vector3(0, 1.2, 0), Vector3.UP)

func _build_npcs() -> void:
	for i in range(npc_names.size()):
		var npc := _make_person([Color("#a45b3b"), Color("#6c8d57"), Color("#8c669a")][i % 3], 1.7)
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
	var controls := HBoxContainer.new()
	controls.position = Vector2(18, -88)
	controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls.add_theme_constant_override("separation", 8)
	layer.add_child(controls)
	for action in ["Вперёд", "Назад", "Влево", "Вправо", "Бег"]:
		var b := Button.new()
		b.text = action
		b.custom_minimum_size = Vector2(76, 52)
		b.button_down.connect(_button_action.bind(action, true))
		b.button_up.connect(_button_action.bind(action, false))
		controls.add_child(b)
	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right.position = Vector2(-160, -145)
	right.add_theme_constant_override("separation", 8)
	layer.add_child(right)
	talk_button = Button.new()
	talk_button.text = "Поговорить"
	talk_button.custom_minimum_size = Vector2(140, 52)
	talk_button.visible = false
	talk_button.pressed.connect(_talk)
	right.add_child(talk_button)
	var center := Button.new()
	center.text = "К Регистану"
	center.custom_minimum_size = Vector2(140, 48)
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

func _button_action(action: String, down: bool) -> void:
	match action:
		"Вперёд": move_vector.y = -1.0 if down else 0.0
		"Назад": move_vector.y = 1.0 if down else 0.0
		"Влево": move_vector.x = -1.0 if down else 0.0
		"Вправо": move_vector.x = 1.0 if down else 0.0
		"Бег": run_mode = down

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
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
	var current_speed := 8.0 if run_mode else 4.5
	player.velocity.x = direction.x * current_speed
	player.velocity.z = direction.z * current_speed
	player.velocity.y -= 22.0 * delta
	player.move_and_slide()
	if direction.length() > 0.1:
		player.rotation.y = atan2(direction.x, direction.z)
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
