# Décor d'évocation, construit dans le même espace que la maquette.
extends Node3D

const WOOD := Color("75452c")
const DARK := Color("422b22")
const PAPER := Color("e4cd9d")
const COPPER := Color("bc8d4e")
const INK := Color("202928")
var exhibit
var hands: Array[Node3D] = []
var last := -1
var paper: MeshInstance3D


func block(pos: Vector3, dims: Vector3, color: Color, cylinder := false) -> MeshInstance3D:
	return exhibit.shape(self, pos, dims, color, cylinder)


func build(model: Node) -> void:
	exhibit = model
	window_material.shader = preload("res://scripts/museum/window.gdshader")
	for i in 42:
		block(Vector3(i * 0.32 - 6.56, -1.38, 1.8), Vector3(0.315, 0.12, 12), WOOD.darkened((i * 13 % 7) * 0.045))
	block(Vector3(0, 1.3, -2.05), Vector3(13.5, 5.3, 0.1), Color("a99f80"))
	for i in 48:
		block(Vector3(i * 0.28 - 6.58, -0.5, -1.98), Vector3(0.275, 1.65, 0.08), Color("3c5143"))
	block(Vector3(0, 0.33, -1.93), Vector3(13.5, 0.072, 0.13), DARK)
	for x in [-6.5, -2.17, 2.17, 6.5]:
		block(Vector3(x, 1.25, -1.90), Vector3(0.13, 5.2, 0.18), DARK)
	for x in [-4.3, 4.3]:
		block(Vector3(x, 1.6, -1.92), Vector3(2.94, 1.93, 0.1), DARK)
		for j in 4:
			for k in 2:
				var glass := block(Vector3(x + (j - 1.5) * 0.7, 1.6 + (k - 0.5) * 0.9, -1.85), Vector3(0.65, 0.84, 0.04), Color("567983"))
				glass.material_override = window_material
	# Meuble à fiches et poignées de laiton.
	block(Vector3(-3.45, -0.23, -0.82), Vector3(2.2, 2.18, 0.95), DARK)
	for i in 4:
		for j in 6:
			var p := Vector3(-4.23 + i * 0.52, -1.11 + j * 0.35, -0.32)
			var drawer := Node3D.new()
			drawer.position = p
			add_child(drawer)
			drawers.append(drawer)
			exhibit.shape(drawer, Vector3.ZERO, Vector3(0.505, 0.323, 0.08), WOOD)
			exhibit.shape(drawer, Vector3(0, 0.04, 0.05), Vector3(0.23, 0.09, 0.02), PAPER)
			exhibit.shape(drawer, Vector3(0, -0.07, 0.09), Vector3(0.18, 0.035, 0.09), COPPER)
			exhibit.shape(drawer, Vector3(0, -0.06, -0.29), Vector3(0.48, 0.17, 0.54), DARK)
			exhibit.shape(drawer, Vector3(0, 0.04, -0.29), Vector3(0.39, 0.07, 0.42), PAPER)
	_desk()
	_clock()
	_enclose()
	_aisles()
	_cupboard()
	_objects()
	visibility_changed.connect(_lighting)
	for x in [-2.4, 2.4]:
		block(Vector3(x, 3.03, 0), Vector3(0.025, 1.5, 0.025), INK, true)
		block(Vector3(x, 2.28, 0), Vector3(0.81, 0.18, 0.81), INK, true)
		block(Vector3(x, 2.18, 0), Vector3(0.68, 0.05, 0.68), Color("fff3cf"), true)
		_light(Vector3(x, 2.04, 0.6), 5, 1.8)


func _light(pos: Vector3, reach: float, intensity: float) -> void:
	var glow := OmniLight3D.new()
	glow.position = pos
	glow.light_color = Color("ffc586")
	glow.omni_range = reach
	glow.light_energy = intensity
	glow.light_specular = 0.05
	add_child(glow)


func _desk() -> void:
	block(Vector3(3.57, -0.21, 0.72), Vector3(2.85, 0.13, 1.62), WOOD)
	for x in [2.28, 4.86]:
		for z in [0.07, 1.37]:
			block(Vector3(x, -0.81, z), Vector3(0.13, 1.05, 0.13), DARK)
	block(Vector3(4.44, -0.10, 0.35), Vector3(0.49, 0.09, 0.49), COPPER, true)
	block(Vector3(4.44, 0.28, 0.35), Vector3(0.057, 0.78, 0.057), COPPER, true)
	block(Vector3(4.44, 0.67, 0.35), Vector3(0.68, 0.24, 0.32), Color("1a573f"))
	_light(Vector3(4.42, 0.48, 0.42), 1.55, 0.55)
	for i in 5:
		block(Vector3(4.17, -0.13 + i * 0.018, 1.05), Vector3(0.71, 0.017, 0.48), PAPER.darkened(i * 0.025)).rotation.y = i * 0.08
	block(Vector3(3, -0.035, 0.8), Vector3(1.02, 0.2, 0.84), INK)
	block(Vector3(3, 0.14, 0.54), Vector3(0.95, 0.27, 0.32), INK)
	block(Vector3(3, 0.27, 0.5), Vector3(0.12, 1.1, 0.12), DARK, true).rotation.z = PI / 2
	paper = block(Vector3(3, 0.46, 0.5), Vector3(0.72, 0.40, 0.012), PAPER)
	for i in 10:
		for j in 3:
			block(Vector3(2.61 + i * 0.084, 0.085 + j * 0.016, 1.08 - j * 0.105), Vector3(0.068, 0.054, 0.068), PAPER, true)


func _clock() -> void:
	var clock := Node3D.new()
	add_child(clock)
	clock.position = Vector3(0, 2.02, -1.79)
	exhibit.disc(clock, 0, 1.04, 0.15, INK)
	exhibit.disc(clock, 0.09, 0.93, 0.04, PAPER)
	for i in 12:
		var angle := TAU * i / 12
		exhibit.shape(clock, Vector3(sin(angle) * 0.40, cos(angle) * 0.40, 0.12), Vector3(0.021, 0.08, 0.01), INK).rotation.z = -angle
	for i in 3:
		var hand := Node3D.new()
		hands.append(hand)
		clock.add_child(hand)
		var length := 0.23 + 0.075 * i
		exhibit.shape(hand, Vector3(0, length / 2, 0.14 + i * 0.014), Vector3(0.038 - i * 0.012, length, 0.01), INK if i < 2 else Color.FIREBRICK)


func _process(_delta: float) -> void:
	if not visible:
		return
	var now := Time.get_time_dict_from_system()
	if now.second == last:
		return
	last = now.second
	hands[0].rotation.z = -TAU * (now.hour + now.minute / 60.0) / 12.0
	hands[1].rotation.z = -TAU * now.minute / 60.0
	hands[2].rotation.z = -TAU * now.second / 60.0


var enclosure := Node3D.new()


func _enclose() -> void:
	add_child(enclosure)
	enclosure.hide()
	for x in [-6.5, 6.5]:
		exhibit.shape(enclosure, Vector3(x, 1.3, 2.85), Vector3(0.13, 5.3, 9.8), Color("847b62"))
	exhibit.shape(enclosure, Vector3(0, 1.3, 7.7), Vector3(13, 5.3, 0.15), Color("907d64"))
	exhibit.shape(enclosure, Vector3(0, 3.83, 2.85), Vector3(13, 0.12, 9.8), Color("786c56"))


# Les deux répliques fixes partagent les maillages de la maquette centrale.
func _aisles() -> void:
	var batches := {}
	for assembly in [exhibit.cabinet, exhibit.spindle, exhibit.loom]:
		for part in assembly.find_children("*", "MeshInstance3D", true, false):
			if not part.visible or not part.material_override or part.get_parent() == exhibit.marker:
				continue
			var key := Vector2i(part.mesh.get_instance_id() & 0x7fffffff, part.material_override.get_instance_id() & 0x7fffffff)
			if not batches.has(key):
				batches[key] = [part.mesh, part.material_override, []]
			batches[key][2].append(part.global_transform)
	for sign_x in [-1, 1]:
		var station := Node3D.new()
		enclosure.add_child(station)
		station.position = Vector3(sign_x * 5.45, 0, 4.65)
		station.rotation.y = -sign_x * PI / 2
		for batch in batches.values():
			var group := MultiMeshInstance3D.new()
			var instances := MultiMesh.new()
			instances.transform_format = MultiMesh.TRANSFORM_3D
			instances.mesh = batch[0]
			instances.instance_count = batch[2].size()
			for i in instances.instance_count:
				instances.set_instance_transform(i, batch[2][i])
			group.multimesh = instances
			group.material_override = batch[1]
			station.add_child(group)
		exhibit.walk.obstacles.append(Rect2(sign_x * 5.45 - 0.85, 2.48, 1.7, 4.34))
		exhibit.shape(station, Vector3(0, -0.29, 1.7), Vector3(1.7, 0.10, 0.74), WOOD)
		for x in [-0.73, 0.73]:
			exhibit.shape(station, Vector3(x, -0.84, 1.7), Vector3(0.10, 1, 0.60), DARK)
		exhibit.shape(station, Vector3(0, -0.22, 1.7), Vector3(0.56, 0.04, 0.39), PAPER)
		exhibit.walk.obstacles.append(Rect2(sign_x * 3.75 - 0.58, 3.58, 1.16, 2.14))


var drawers: Array[Node3D] = []
var doors: Array[Node3D] = []
var motions := {}


func _cupboard() -> void:
	exhibit.shape(enclosure, Vector3(0, 0.02, 7.47), Vector3(2.6, 2.67, 0.26), DARK)
	for y in [-1.25, -0.44, 0.38, 1.24]:
		exhibit.shape(enclosure, Vector3(0, y, 7.15), Vector3(2.58, 0.07, 0.49), WOOD)
		for i in 7:
			if y < 1:
				exhibit.shape(enclosure, Vector3(i * 0.32 - 1, y + 0.32, 7.14), Vector3(0.28, 0.56, 0.34), PAPER.darkened(i * 0.06))
	for sign_x in [-1, 1]:
		var door := Node3D.new()
		enclosure.add_child(door)
		door.position = Vector3(1.3 * sign_x, 0, 6.84)
		doors.append(door)
		exhibit.shape(door, Vector3(-sign_x * 0.65, 0, 0), Vector3(1.28, 2.62, 0.09), WOOD)
		exhibit.shape(door, Vector3(-sign_x * 1.19, 0, -0.08), Vector3(0.06, 0.25, 0.09), COPPER)
	exhibit.walk.obstacles.append(Rect2(-1.55, 5.26, 3.1, 2.5))


func _toggle_part(part: Node3D, property: String, closed: float, opened: float) -> bool:
	var active := not bool(part.get_meta("open", false))
	part.set_meta("open", active)
	if motions.has(part): motions[part].kill()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	motions[part] = tween
	tween.tween_property(part, property, opened if active else closed, 0.42)
	if exhibit.reduced: tween.custom_step(1)
	return active


func interact(origin: Vector3, ray: Vector3, limit: float) -> bool:
	var selected: Node3D
	for piece in drawers + doors:
		var drawer := piece in drawers
		if not drawer and not enclosure.visible: continue
		var bounds := AABB(Vector3(-0.253, -0.163, -0.04), Vector3(0.506, 0.326, 0.16))
		if not drawer:
			bounds = AABB(Vector3(0 if piece == doors[0] else -1.3, -1.31, -0.13), Vector3(1.3, 2.62, 0.18))
		var hit = bounds.intersects_ray(piece.to_local(origin), piece.global_basis.inverse() * ray)
		if hit != null:
			var distance := origin.distance_to(piece.to_global(hit))
			if distance < limit:
				selected = piece
				limit = distance
	for i in exhibits.size():
		var hit = exhibits[i].intersects_ray(origin, ray)
		if hit != null and origin.distance_to(hit) < limit:
			exhibit.object_requested.emit(i)
			return true
	if not selected: return false
	if selected in drawers:
		if _toggle_part(selected, "position:z", -0.32, 0.17):
			exhibit.file_requested.emit(floori(drawers.find(selected) / 6.0))
	else:
		_toggle_part(selected, "rotation:y", 0, 1.48 if selected == doors[0] else -1.48)
	return true


const EUROPE := preload("res://scripts/museum/media/europe.svg")
const RED := Color("a92720")
var year_label := Label3D.new()
var receiver := Node3D.new()
var exhibits := [
	AABB(Vector3(2.16, -0.15, 0.02), Vector3(0.52, 0.36, 0.46)),
	AABB(Vector3(3.43, -0.15, -0.055), Vector3(0.68, 0.47, 0.45)),
	AABB(Vector3(2.32, 0.27, -1.85), Vector3(0.68, 0.91, 0.12)),
	AABB(Vector3(-3.78, 1.02, -1.83), Vector3(1.71, 1.75, 0.12)),
]


func _objects() -> void:
	block(Vector3(2.42, -0.066, 0.25), Vector3(0.37, 0.16, 0.33), RED)
	block(Vector3(2.42, 0.022, 0.30), Vector3(0.19, 0.023, 0.19), INK, true)
	for i in 10:
		var a := i * TAU / 10
		block(Vector3(2.42 + 0.067 * sin(a), 0.038, 0.30 + 0.067 * cos(a)), Vector3(0.024, 0.009, 0.024), PAPER, true)
	add_child(receiver)
	receiver.position = Vector3(2.42, 0.118, 0.135)
	exhibit.shape(receiver, Vector3.ZERO, Vector3(0.42, 0.073, 0.085), RED)
	for x in [-0.19, 0.19]:
		exhibit.shape(receiver, Vector3(x, -0.036, 0), Vector3(0.12, 0.126, 0.127), RED, true)
	block(Vector3(3.77, 0.074, 0.16), Vector3(0.65, 0.43, 0.40), DARK)
	block(Vector3(3.77, 0.185, 0.365), Vector3(0.52, 0.059, 0.015), PAPER)
	for i in 10:
		block(Vector3(3.55 + i * 0.03, 0.015, 0.365), Vector3(0.017, 0.19, 0.016), COPPER)
	for x in [3.91, 4.03]:
		block(Vector3(x, 0.013, 0.38), Vector3(0.09, 0.06, 0.09), INK, true).rotation.x = PI / 2
	block(Vector3(2.66, 0.73, -1.8), Vector3(0.64, 0.88, 0.065), PAPER)
	year_label.position = Vector3(2.66, 0.83, -1.75)
	year_label.modulate = RED
	year_label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	year_label.font_size = 56
	year_label.pixel_size = 0.0035
	year_label.text = "1940"
	add_child(year_label)
	block(Vector3(-2.93, 1.90, -1.81), Vector3(1.74, 1.78, 0.07), DARK)
	var map := Sprite3D.new()
	map.transparent = false
	map.texture = EUROPE
	map.pixel_size = 0.0017
	map.position = Vector3(-2.93, 1.90, -1.765)
	add_child(map)


var window_material := ShaderMaterial.new()
var night := false


func weather(dark: bool, wet: bool, still: bool) -> void:
	night = dark
	window_material.set_shader_parameter("night", dark)
	window_material.set_shader_parameter("rain", wet)
	window_material.set_shader_parameter("still", still)
	_lighting()


func _lighting() -> void:
	var dim := night and visible
	exhibit.sun.light_energy = 0.16 if dim else 1.15
	exhibit.camera.environment.ambient_light_energy = 0.18 if dim else 0.62
	exhibit.camera.environment.ambient_light_color = Color("99aed9") if dim else Color("efefdf")
