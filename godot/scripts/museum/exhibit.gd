# Maquette d'exposition. Dimensions et câbles illustratifs.
extends SubViewportContainer

const ENAMEL := Color("244441")
const EDGE := Color("121e20")
const BRASS := Color("deb778")
const NICKEL := Color("a6b0a7")
const PAINT := [Color("ad4941"), Color("365e86"), Color("688757")]
var viewport := SubViewport.new()
var camera := Camera3D.new()
var cabinet := Node3D.new()
var spindle := Node3D.new()
var loom := Node3D.new()
const Drum := preload("res://scripts/museum/drum.gd")
var batch_drums := true
var wheels: Array[Node3D] = []
var reduced := false
var fine_details: Array[Node3D] = []
var sun: DirectionalLight3D
var finishes := {}
var shapes := {}
var yaw := -0.22
var pitch := 0.13
var distance := 5.2
var target := Vector3.ZERO


func _ready() -> void:
	stretch = true
	viewport.own_world_3d = true
	add_child(viewport)
	for part in [camera, cabinet, spindle, loom]:
		viewport.add_child(part)
	camera.fov = 36
	_setup_film()
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("192728")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("efefdf")
	camera.environment.ambient_light_energy = 0.62
	for angle in [Vector3(-42, -35, 0), Vector3(-30, 150, 0)]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = angle
		light.light_energy = 1.15
		light.light_specular = 0.1
		light.shadow_enabled = angle.y < 0
		if light.shadow_enabled: sun = light
		light.directional_shadow_max_distance = 18
		light.light_color = Color("ffe6be") if angle.y < 0 else Color("c2dfe5")
		viewport.add_child(light)
	_build()
	spindle.add_child(marker)
	disc(marker, 0.01, 0.195, 0.02, Color("f5bd45"))
	disc(marker, 0.024, 0.139, 0.012, EDGE)
	marker.hide()
	_hardware()
	_gears()
	_patina()
	viewport.add_child(room)
	room.build(self)
	# Les répliques latérales ont déjà copié les pièces de la maquette.
	if batch_drums:
		Drum.batch(spindle, wheels)
	room.hide()
	resized.connect(frame)
	frame()


func shape(parent: Node, pos: Vector3, dims: Vector3, color: Color, round_part := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	if not shapes.has(round_part):
		if round_part:
			var cylinder := CylinderMesh.new()
			cylinder.radial_segments = 24
			cylinder.height = 1
			shapes[true] = cylinder
		else:
			shapes[false] = BoxMesh.new()
	mesh.mesh = shapes[round_part]
	if not finishes.has(color):
		var finish := StandardMaterial3D.new()
		finish.albedo_color = color
		finish.metallic = 0.43 if color in [BRASS, NICKEL] else 0.14
		finish.roughness = 0.39
		finishes[color] = finish
	mesh.material_override = finishes[color]
	mesh.position = pos
	mesh.scale = dims
	parent.add_child(mesh)
	return mesh


func disc(parent: Node, z: float, diameter: float, depth: float, color: Color) -> void:
	shape(parent, Vector3(0, 0, z), Vector3(diameter, depth, diameter), color, true).rotation.x = PI / 2


func _build() -> void:
	var alphabet := _alphabet()
	shape(cabinet, Vector3.ZERO, Vector3(3.84, 2.26, 0.64), ENAMEL)
	for sign_x in [-1, 1]:
		var x: float = sign_x * 1.86
		shape(cabinet, Vector3(x, 0, 0), Vector3(0.09, 2.44, 0.74), EDGE)
		shape(cabinet, Vector3(x, 0, 0.375), Vector3(0.012, 2.32, 0.012), BRASS)
		for z in [-0.24, 0.24]:
			shape(cabinet, Vector3(x, -1.26, z), Vector3(0.14, 0.12, 0.14), EDGE)
	for y in [-1.15, 1.15, -0.37, 0.37]:
		shape(cabinet, Vector3(0, y, 0), Vector3(3.88, 0.064, 0.72), EDGE)
		shape(cabinet, Vector3(0, y, 0.36), Vector3(3.77, 0.009, 0.01), BRASS)
	for bank in 3:
		var h := (1 - bank) * 0.74
		shape(cabinet, Vector3(-0.15, h, 0.325), Vector3(3.23, 0.647, 0.02), EDGE)
		for col in 12:
			var x := (col - 5.5) * 0.265 - 0.15
			for row in 3:
				var wheel := Drum.new()
				wheel.position = Vector3(x, h + (1 - row) * 0.211, 0.35)
				spindle.add_child(wheel)
				wheels.append(wheel)
				homes.append(wheel.position)
				var ring := MeshInstance3D.new()
				ring.mesh = alphabet
				ring.position.z = 0.144
				ring.visibility_range_end = 3.8
				wheel.add_child(ring)
				var number := Label3D.new()
				number.text = "%03d" % wheels.size()
				number.font_size = 32
				number.pixel_size = 0.0007
				number.position = wheel.position + Vector3(0.117, 0, 0.01)
				number.rotation.z = PI / 2
				number.modulate = BRASS
				spindle.add_child(number)
				fine_details.append(ring)
				fine_details.append(number)
				disc(wheel, 0.015, 0.202, 0.035, NICKEL)
				disc(wheel, 0.083, 0.188, 0.12, PAINT[row])
				disc(wheel, 0.145, 0.137, 0.01, EDGE)
				disc(wheel, 0.16, 0.055, 0.035, BRASS)
				disc(wheel, -0.013, 0.087, 0.026, BRASS)
				disc(wheel, -0.051, 0.032, 0.075, NICKEL)
				shape(wheel, Vector3(0, 0.050, 0.154), Vector3(0.010, 0.036, 0.009), Color.FLORAL_WHITE)
		var door := Node3D.new()
		cabinet.add_child(door)
		doors.append(door)
		door.position = Vector3(1.79, h, 0.421)
		shape(door, Vector3(-0.15, 0, 0), Vector3(0.30, 0.638, 0.028), ENAMEL)
		shape(door, Vector3(-0.264, -0.084, 0.034), Vector3(0.025, 0.103, 0.042), BRASS)
		for i in 6:
			shape(door, Vector3(-0.15, 0.18 - i * 0.055, 0.016), Vector3(0.18, 0.023, 0.02), EDGE)
		shape(door, Vector3(-0.15, -0.21, 0.018), Vector3(0.26, 0.094, 0.01), EDGE)
		var tag := Label3D.new()
		tag.text = "BTM   0%d" % (bank + 1)
		tag.font_size = 34
		tag.pixel_size = 0.0014
		tag.position = Vector3(-0.15, -0.21, 0.026)
		tag.modulate = BRASS
		door.add_child(tag)
		tags.append(tag)
		shape(loom, Vector3(0, h, -0.34), Vector3(3.48, 0.62, 0.04), EDGE)
		for i in 18:
			var x := (i - 8.5) * 0.184
			var prev := Vector3(x, h + 0.23, -0.38)
			for j in range(1, 9):
				var t := j / 8.0
				var next := Vector3(x + sin(t * PI) * 0.11, h + 0.23 - t * 0.46, -0.38 - sin(t * PI) * (0.13 + i % 3 * 0.04))
				var wire := shape(loom, (prev + next) / 2, Vector3(0.019, 0.019, prev.distance_to(next) + 0.005), [BRASS, PAINT[0], NICKEL][i % 3])
				wire.look_at(next, Vector3.RIGHT)
				prev = next


var speed := 0.0


func animate(time: float, active: bool, duration: float) -> void:
	# Intégrale d'une rampe de deux secondes à chaque extrémité.
	var left := duration - time
	speed = clampf(minf(time, left) / 2, 0, 1) if active else 0.0
	var phase := time - 1
	if time < 2:
		phase = time * time / 4
	elif left < 2:
		phase = duration - 2 - left * left / 4
	cabinet.position.x = 0.0 if reduced else sin(time * 48) * 0.0016 * speed
	for i in gears.size():
		gears[i].rotation.z = -phase + PI / 16 if i % 3 == 1 else phase
	for i in wheels.size():
		if i == detached: continue
		wheels[i].rotation.z = i * 0.71 - phase * [2.4, 1.7, 0.8][i % 3]


func frame() -> void:
	if walk.active:
		walk.orient(camera)
		return
	var radius := distance * maxf(1, 1.46 * size.y / maxf(1, size.x))
	camera.position = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * radius
	camera.look_at(target)
	if room.is_inside_tree():
		room.visible = room_enabled and camera.position.z > 0.15 and camera.position.y > -1.2


func _gui_input(event: InputEvent) -> void:
	if walk.active:
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			walk.heading -= event.relative.x * 0.005
			walk.elevation = clampf(walk.elevation - event.relative.y * 0.005, -1.35, 1.35)
			walk.orient(camera)
			return
		if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT: return
	if workshop and _drag_event(event):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_at = event.position
		elif pressed_at.distance_to(event.position) < 5:
			var id := pick(event.position)
			if id >= 0: selected.emit(id)
			elif id == -2: archives.emit()
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		manual.emit()
		yaw -= event.relative.x * 0.008
		pitch = clampf(pitch + event.relative.y * 0.008, -1.3, 1.3)
		frame()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			manual.emit()
			distance = clampf(distance * (0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 2, 13)
			frame()


signal manual
signal archives
signal file_requested(index: int)
signal object_requested(index: int)
signal selected(index: int)

var exploded := false
var movement: Tween
var pressed_at := Vector2.ZERO


func separate(value: bool, rear_only := false) -> void:
	if walk.active: walking(false)
	exploded = value
	if movement:
		movement.kill()
	movement = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	movement.tween_property(spindle, "position:z", 1.15 if value else 0.0, 0.6)
	movement.tween_property(loom, "position:z", -1.15 if value or rear_only else 0.0, 0.6)
	if reduced: movement.custom_step(1.0)
	yaw = -0.97 if value else -0.15
	pitch = 0.27 if value else 0.13
	distance = 6.8 if value else 5.2
	frame()


func pick(point: Vector2) -> int:
	var origin := camera.project_ray_origin(point)
	var ray := camera.project_ray_normal(point)
	var best := INF
	var id := -1
	for part in [cabinet, spindle, loom]:
		var bounds := AABB(Vector3(-1.92, -1.21, -0.33), Vector3(3.84, 2.42, 0.66))
		if part == spindle:
			bounds = AABB(Vector3(-1.76, -1.06, 0.34), Vector3(3.22, 2.12, 0.19))
		if part == loom:
			bounds = AABB(Vector3(-1.74, -1.06, -0.60), Vector3(3.48, 2.12, 0.26))
		var hit = bounds.intersects_ray(origin - part.position, ray)
		if hit != null:
			var dist := origin.distance_to(hit + part.position)
			if dist < best:
				best = dist
				id = [cabinet, spindle, loom].find(part)
	if room.visible:
		if room.interact(origin, ray, best): return -1
		var files := AABB(Vector3(-4.55, -1.32, -1.3), Vector3(2.2, 2.18, 1.1))
		var point_hit = files.intersects_ray(origin, ray)
		if point_hit != null and origin.distance_to(point_hit) < best:
			return -2
	return id


var room_enabled := false
var room := preload("res://scripts/museum/room.gd").new()


func visit(active: bool) -> void:
	if walk.active: walking(false)
	room_enabled = active
	distance = 8.6 if active else 5.2
	target = Vector3(0, 0.44, 0) if active else Vector3.ZERO
	yaw = -0.12
	pitch = 0.14
	frame()


# Piste de visite échantillonnée selon le temps du pupitre, y compris après pause.
const TOUR := [
	[0.0, -0.12, 0.14, 8.6],
	[4.0, -0.12, 0.14, 5.2],
	[8.0, 0.48, 0.06, 3.2],
	[13.0, 2.92, 0.22, 6.1],
	[16.0, 3.34, 0.12, 5.4],
	[21.0, 5.82, 0.18, 5.7],
	[24.0, TAU - 0.12, 0.14, 8.6],
]


func tour(t: float) -> void:
	for i in range(1, TOUR.size()):
		var end: Array = TOUR[i]
		var start: Array = TOUR[i - 1]
		if t <= end[0]:
			var progress := smoothstep(start[0], end[0], t)
			yaw = lerpf(start[1], end[1], progress)
			pitch = lerpf(start[2], end[2], progress)
			distance = lerpf(start[3], end[3], progress)
			frame()
			return


# Un seul maillage pour les 26 caractères, partagé par tous les tambours.
func _alphabet() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 26:
		var glyph := TextMesh.new()
		glyph.text = String.chr(65 + i)
		glyph.font_size = 40
		glyph.pixel_size = 0.00036
		glyph.depth = 0.0004
		var placement := Transform3D(Basis.IDENTITY, Vector3(0, 0.081, 0))
		surface.append_from(glyph, 0, placement.rotated(Vector3.BACK, -TAU * i / 26.0))
	return surface.commit()


func _hardware() -> void:
	var nut := CylinderMesh.new()
	nut.radial_segments = 6
	nut.height = 1
	for sign_x in [-1, 1]:
		for i in 11:
			var y := (i - 5) * 0.226
			var p := Vector3(sign_x * 1.86, y, 0.39)
			var bolt := shape(cabinet, p, Vector3(0.048, 0.024, 0.048), NICKEL, true)
			bolt.rotation.x = PI / 2
			if i % 2 == 0:
				bolt.mesh = nut
				shape(cabinet, p + Vector3(0, 0, 0.013), Vector3(0.032, 0.006, 0.004), EDGE).rotation.z = i
	for bank in 3:
		var y := (1 - bank) * 0.74
		for offset in [-0.23, 0.23]:
			shape(cabinet, Vector3(1.79, y + offset, 0.421), Vector3(0.043, 0.119, 0.043), BRASS, true)
		for i in 13:
			shape(cabinet, Vector3(-1.72 + i * 0.263, y + 0.37, 0.372), Vector3(0.024, 0.013, 0.024), NICKEL, true).rotation.x = PI / 2


func _patina() -> void:
	var grain := FastNoiseLite.new()
	grain.frequency = 0.18
	var texture := ImageTexture.create_from_image(grain.get_image(128, 128))
	for tint in [NICKEL, BRASS, ENAMEL, EDGE] + PAINT:
		var material: StandardMaterial3D = finishes[tint]
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 2
		material.roughness_texture = texture
		material.metallic = 0.68 if tint == NICKEL else (0.54 if tint == BRASS else 0.19)
		material.roughness = 0.64 if tint in [BRASS, NICKEL] else 0.92
	var rng := RandomNumberGenerator.new()
	rng.seed = 1941
	for i in 64:
		var x := rng.randf_range(-1.78, 1.78)
		var y := 1.15 if i % 2 else -1.15
		shape(cabinet, Vector3(x, y + rng.randf_range(0.012, 0.031), 0.361),
			Vector3(rng.randf_range(0.009, 0.064), 0.003, 0.002), NICKEL).rotation.z = rng.randf_range(-0.15, 0.15)


var gears: Array[Node3D] = []


func _gears() -> void:
	for bank in 3:
		for i in 3:
			var gear := Node3D.new()
			cabinet.add_child(gear)
			gears.append(gear)
			gear.position = Vector3(1.63, (1 - bank) * 0.74 + (1 - i) * 0.19, 0.364)
			disc(gear, 0, 0.17, 0.029, BRASS)
			disc(gear, 0.016, 0.125, 0.006, EDGE)
			disc(gear, 0.024, 0.04, 0.016, NICKEL)
			for j in 16:
				var p := Vector3(0, 0.092, 0).rotated(Vector3.BACK, j * TAU / 16)
				shape(gear, p, Vector3(0.015, 0.023, 0.024), BRASS).rotation.z = j * TAU / 16
			for j in 3:
				shape(gear, Vector3(0, 0, 0.02), Vector3(0.013, 0.14, 0.006), BRASS).rotation.z = j * PI / 3


var tags: Array[Label3D] = []
var doors: Array[Node3D] = []
var hinges := {}


func open_panel(index: int, opened: bool) -> void:
	if hinges.has(index):
		hinges[index].kill()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	hinges[index] = tween
	tween.tween_property(doors[index], "rotation:y", 1.86 if opened else 0.0, 0.42)
	doors[index].set_meta("open", opened)
	if reduced: tween.custom_step(1.0)


signal part_changed
var workshop := false
var detached := -1
var drag := -1
var homes: Array[Vector3] = []
var marker := Node3D.new()
const TRAY := Vector3(0, -1.46, 0.62)


func _slot(point: Vector2, z: float) -> Variant:
	var origin := camera.project_ray_origin(point)
	var ray := camera.project_ray_normal(point)
	if ray.z > -0.15:
		return null
	return Plane(Vector3.BACK, z).intersects_ray(origin, ray)


func lift(index: int) -> void:
	if detached != -1:
		return
	detached = index
	marker.position = homes[index]
	marker.show()
	park()


func park() -> void:
	drag = -1
	if detached >= 0:
		wheels[detached].position = TRAY
	part_changed.emit()


func replace_wheel() -> void:
	if detached >= 0:
		wheels[detached].position = homes[detached]
		detached = -1
	drag = -1
	marker.hide()
	part_changed.emit()


func _drag_event(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_at = event.position
			for i in wheels.size():
				if detached >= 0 and detached != i:
					continue
				var p := wheels[i].global_position
				var hit = _slot(event.position, p.z + 0.14)
				if hit != null and Vector2(hit.x - p.x, hit.y - p.y).length() < 0.103:
					drag = i
					return true
		elif drag >= 0:
			var id := drag
			drag = -1
			if detached < 0:
				lift(id)
			elif _over_marker(event.position):
				replace_wheel()
			else:
				park()
			return true
	if event is InputEventMouseMotion and drag >= 0:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if detached >= 0: park()
			drag = -1
			return true
		if detached < 0 and pressed_at.distance_to(event.position) > 4:
			var id := drag
			lift(id)
			drag = id
		if detached >= 0:
			var hit = _slot(event.position, spindle.global_position.z + 0.84)
			if hit != null:
				wheels[drag].global_position = hit - Vector3.BACK * 0.14
		return true
	return false


func _over_marker(point: Vector2) -> bool:
	var center := marker.global_position + Vector3.BACK * 0.02
	var hit = _slot(point, center.z)
	return hit != null and center.distance_to(hit) < 0.105


func graphics(shadows: bool, details: bool, reduce_motion: bool) -> void:
	sun.shadow_enabled = shadows
	reduced = reduce_motion
	if reduced:
		cabinet.position.x = 0
	for part in fine_details:
		part.visible = details


var walk := preload("res://scripts/museum/walk.gd").new()
signal returned


func walking(active: bool) -> void:
	walk.active = active
	walk.keys.clear()
	room.enclosure.visible = active
	camera.fov = 70 if active else 36
	if active:
		room.show()
		walk.orient(camera)
	else:
		frame()
		returned.emit()


func _process(delta: float) -> void:
	if walk.active and not walk.keys.is_empty():
		walk.advance(delta)
		walk.orient(camera)


signal leave_requested


func _input(event: InputEvent) -> void:
	if not walk.active or not event is InputEventKey:
		return
	if event.keycode == KEY_ESCAPE and event.pressed:
		leave_requested.emit()
		get_viewport().set_input_as_handled()
	elif walk.key(event):
		get_viewport().set_input_as_handled()


# Uniquement dans la caméra de la maquette. Les volets et le pupitre restent nets.
var film := MeshInstance3D.new()
var emulsion := ShaderMaterial.new()


func _setup_film() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	film.mesh = quad
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	film.ignore_occlusion_culling = true
	film.position.z = -1
	emulsion.shader = preload("res://scripts/museum/film.gdshader")
	emulsion.render_priority = -127   # Laisser les inscriptions 3D transparentes au premier plan.
	film.material_override = emulsion
	film.hide()
	camera.add_child(film)


func film_effects(mono: bool, grain: bool, dust: bool, blur: bool) -> void:
	film.visible = mono or grain or dust or blur
	emulsion.set_shader_parameter("monochrome", mono)
	emulsion.set_shader_parameter("grain", grain)
	emulsion.set_shader_parameter("dust", dust)
	emulsion.set_shader_parameter("depth_blur", blur)
	emulsion.set_shader_parameter("still", reduced)
