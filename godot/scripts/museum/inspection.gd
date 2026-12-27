extends SubViewportContainer

var screen := SubViewport.new()
var lens := Camera3D.new()
var piece: Node3D
var radius := 0.48


func _ready() -> void:
	stretch = true
	custom_minimum_size.y = 248
	screen.own_world_3d = true
	add_child(screen)
	screen.add_child(lens)
	lens.near = 0.005
	lens.fov = 38
	lens.position.z = radius
	var light := DirectionalLight3D.new()
	screen.add_child(light)
	light.rotation_degrees = Vector3(-25, 30, 0)
	light.light_energy = 1.65
	lens.environment = Environment.new()
	lens.environment.background_mode = Environment.BG_COLOR
	lens.environment.background_color = Color("101719")
	lens.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color = Color.WHITE
	lens.environment.ambient_light_energy = 0.52


func examine(wheel: Node3D) -> void:
	if piece:
		piece.free()
	piece = Node3D.new()
	screen.add_child(piece)
	var replica: Node3D = wheel.inspection_copy()
	piece.add_child(replica)
	replica.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.053))
	replica.get_child(0).show()
	piece.rotation = Vector3(0.15, -0.35, 0)
	lens.position.z = radius


func _gui_input(event: InputEvent) -> void:
	if not piece:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		piece.rotate_y(event.relative.x * 0.012)
		piece.rotate_x(event.relative.y * 0.012)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var factor := 0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1
			lens.position.z = clampf(lens.position.z * factor, 0.21, 0.8)
			accept_event()
