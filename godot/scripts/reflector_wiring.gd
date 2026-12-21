# Câblage du réflecteur D en 3D, comme sur la réplique : double-clic sur le réflecteur
# (couvercle ouvert) pour le sortir de la machine ; il se présente face à la caméra, avec ses
# 24 douilles bananes de 3 mm repérées en notation allemande (sans J ni Y). Un clic sur deux
# douilles libres les relie par un cavalier ; un clic sur une douille câblée retire son cavalier.
# Le nouveau câblage s'applique dès que les 12 paires sont posées. Double-clic ou Échap : le
# réflecteur reprend sa place (un câblage incomplet est abandonné, l'ancien est gardé).
#
# Les 26 contacts sont répartis tous les 360°/26 ; les deux positions opposées sans douille
# portent la paire fixe (B et O dans l'alphabet du courant). La CAO ne grave pas de lettres
# face aux douilles : leur ordre est déduit des contacts des rotors. L'indice croît vers
# l'arrière, comme les lettres des bagues, à partir de la fenêtre (A), un cran en avant du
# sommet ; B et O tombent alors juste sur les deux positions sans douille.
#
# Réflecteurs A, B et C (et les minces de la M4) : le modèle CAO n'a que le D. Ils prennent son
# boîtier, marqué de leur lettre, avec un couvercle annulaire à la place des douilles et des
# cavaliers : leur câblage est fixe. On peut les sortir pour les regarder, pas les câbler.
extends Node

signal pairs_changed   # cavalier posé ou retiré, réflecteur remis en place

@export var controller: Node
@export var camera: Camera3D
@export var machine_root: Node3D

const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
## Douilles (mesurées sur la pièce « Reflector Base ») : cercle de 31,3 mm, face côté rotors.
const HOLE_RADIUS := 0.0313
const FACE_X := -0.0636
const FIXED_CONTACTS := [1, 14]   # B et O : contacts sans douille, reliés à demeure
const SHOW_POINT := Vector3(-0.01, 0.20, 0.09)
const LIFT_OUT := Vector3(0.0, 0.10, 0.0)
const OUT_TIME := 0.9
const CAMERA_DISTANCE := 0.30
const JUMPER_COLOR := Color(0.62, 0.12, 0.08)
## Lettre peinte sur le boîtier : la surface rouge porte aussi le repère rond, plus en arrière.
const LETTER_MIN_Z := -0.0625
const LETTER_SIZE := 0.0062           # hauteur de la capitale
const COVER_INNER := 0.0262           # les broches (cercle de 22,6 mm) restent visibles
const COVER_OUTER := 0.0355
const COVER_THICKNESS := 0.0006
const COVER_SCREWS := 3
const SELECT_COLOR := Color(1.0, 0.75, 0.3)

var _carrier: Node3D
var _center := Vector3.ZERO           # centre du réflecteur sur l'axe (repère du modèle)
var _sockets := {}                    # lettre (notation allemande) -> position (repère du modèle)
var _socket_bodies: Array[StaticBody3D] = []
var _labels: Array[Label3D] = []
var _jumpers := {}                    # paire -> Node3D
var _pairs := PackedStringArray()     # câblage en cours de modification
var _selected := ""
var _marker: MeshInstance3D
var _plug_material: StandardMaterial3D
var _wire_material: StandardMaterial3D
var _out := false
var _moving := false
var _camera_saved := {}
var _letter_d: MeshInstance3D         # le « D » peint, détaché du boîtier
var _letter: MeshInstance3D           # la lettre des autres réflecteurs
var _cover: MeshInstance3D            # couvercle qui cache les douilles


func _ready() -> void:
	controller.reflector_wiring = self
	_setup.call_deferred()


func _setup() -> void:
	var refl := machine_root.find_child("Reflector Assembly", true, false) as Node3D
	if refl == null:
		return
	_center = Vector3(controller.subtree_aabb(refl).get_center().x, controller.ROTOR_AXIS_Y, controller.ROTOR_AXIS_Z)
	_carrier = Node3D.new()
	_carrier.name = "Reflector Carrier"
	refl.get_parent().add_child(_carrier)
	refl.reparent(_carrier)
	var body := StaticBody3D.new()
	body.set_meta("kind", "reflector")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var aabb: AABB = controller.subtree_aabb(refl)
	box.size = aabb.size
	shape.shape = box
	shape.position = aabb.get_center()
	body.add_child(shape)
	_carrier.add_child(body)

	_plug_material = StandardMaterial3D.new()
	_plug_material.albedo_color = Color(0.78, 0.62, 0.32)
	_plug_material.metallic = 0.9
	_plug_material.roughness = 0.35
	_wire_material = StandardMaterial3D.new()
	_wire_material.albedo_color = JUMPER_COLOR
	_wire_material.roughness = 0.7
	for k in 26:
		if k in FIXED_CONTACTS:
			continue
		var a := deg_to_rad((k - FIXED_CONTACTS[0]) * 360.0 / 26.0)
		var dir := Vector3(0, cos(a), -sin(a))
		var p := Vector3(FACE_X, _center.y, _center.z) + dir * HOLE_RADIUS
		var letter := EnigmaMachine.bletchley_to_german(ALPHABET[k])
		_sockets[letter] = p
		var sb := StaticBody3D.new()
		sb.set_meta("kind", "ukw_socket")
		sb.set_meta("letter", letter)
		sb.collision_layer = 0
		var cs := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.0034
		cs.shape = sphere
		sb.add_child(cs)
		sb.position = p + Vector3(0.001, 0, 0)
		_carrier.add_child(sb)
		_socket_bodies.append(sb)
		var label := Label3D.new()
		label.text = letter
		label.font_size = 40
		label.pixel_size = 0.00009
		label.outline_size = 10
		label.modulate = Color(1.0, 0.93, 0.75)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(FACE_X + 0.002, _center.y, _center.z) + dir * (HOLE_RADIUS + 0.0062)
		label.visible = false
		_carrier.add_child(label)
		_labels.append(label)
	_marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.0028
	ring.outer_radius = 0.0040
	_marker.mesh = ring
	_marker.rotation.z = PI / 2   # anneau à plat sur la face (normale +x)
	var mm := StandardMaterial3D.new()
	mm.albedo_color = SELECT_COLOR
	mm.emission_enabled = true
	mm.emission = SELECT_COLOR
	mm.emission_energy_multiplier = 3.0
	_marker.material_override = mm
	_marker.visible = false
	_carrier.add_child(_marker)
	_split_letter()
	_make_cover()
	controller.settings_changed.connect(_on_settings_changed)
	_on_settings_changed()


func _on_settings_changed() -> void:
	_show_model()
	_sync_from_machine()


## Vrai si le réflecteur choisi se câble à la main (le D).
func wirable() -> bool:
	return controller.enigma.reflector_name == "D"


## Montre le réflecteur choisi : le D avec ses douilles, ou un réflecteur fermé et sa lettre.
func _show_model() -> void:
	var open := wirable()
	_letter_d.visible = open
	_letter.visible = not open
	_cover.visible = not open
	(_letter.mesh as TextMesh).text = String(controller.enigma.reflector_name).left(1)
	for p in _jumpers:
		_jumpers[p].visible = open
	if not open:
		_selected = ""
		_marker.visible = false
	for l in _labels:
		l.visible = open and _out
	for b in _socket_bodies:
		b.collision_layer = 1 if open and _out and not _moving else 0
	if _out and not _moving:
		_show_hint()


## Détache le « D » peint du boîtier, pour pouvoir le remplacer par une autre lettre.
func _split_letter() -> void:
	var can := _carrier.find_child("Reflector Can", true, false) as MeshInstance3D
	var source := can.mesh
	var body := ArrayMesh.new()
	var paint := ArrayMesh.new()
	var bounds := AABB()
	var overrides: Array[Material] = []
	for s in source.get_surface_count():
		overrides.append(can.get_surface_override_material(s))
		var arrays := source.surface_get_arrays(s)
		var mat := source.surface_get_material(s) as BaseMaterial3D
		if mat and mat.albedo_color.r > 0.8 and mat.albedo_color.g < 0.1:   # surface rouge
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var kept := PackedInt32Array()
			var moved := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				var tri := idx.slice(i, i + 3)
				if verts[tri[0]].z > LETTER_MIN_Z:
					for k in tri:
						bounds = bounds.expand(verts[k]) if not moved.is_empty() else AABB(verts[k], Vector3.ZERO)
						moved.append(k)
				else:
					kept.append_array(tri)
			arrays[Mesh.ARRAY_INDEX] = moved
			paint.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			paint.surface_set_material(0, can.get_active_material(s))
			arrays[Mesh.ARRAY_INDEX] = kept
		body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		body.surface_set_material(s, mat)
	can.mesh = body
	for s in overrides.size():
		can.set_surface_override_material(s, overrides[s])
	_letter_d = MeshInstance3D.new()
	_letter_d.mesh = paint
	can.add_child(_letter_d)

	# L'autre lettre, à la même place : à plat, tangente au cylindre du boîtier.
	var text := TextMesh.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["DejaVu Sans", "Liberation Sans", "sans-serif"])
	font.font_weight = 700
	text.font = font
	text.font_size = 64
	text.pixel_size = LETTER_SIZE / 64.0 / 0.73   # la capitale fait 0,73 de la taille
	text.depth = 0.0004
	text.material = paint.surface_get_material(0)
	_letter = MeshInstance3D.new()
	_letter.mesh = text
	var c := bounds.get_center()
	var out := Vector3(0, c.y - _center.y, c.z - _center.z).normalized()
	var top := Vector2(bounds.end.y - _center.y, bounds.position.z - _center.z).length()
	_letter.transform = Transform3D(Basis(Vector3.RIGHT, out.cross(Vector3.RIGHT), out),
		Vector3(c.x, _center.y, _center.z) + out * top)
	can.add_child(_letter)


## Couvercle des réflecteurs fermés : un anneau noir vissé sur la face, autour des broches.
## Il suit la pièce « Reflector Base » dans la vue éclatée.
func _make_cover() -> void:
	var base := _carrier.find_child("Reflector Base", true, false) as MeshInstance3D
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(0, COVER_INNER), Vector2(COVER_THICKNESS, COVER_INNER),
		Vector2(COVER_THICKNESS, COVER_OUTER), Vector2(0, COVER_OUTER)]   # (x, rayon)
	const SEGMENTS := 72
	for k in SEGMENTS:
		var a0 := TAU * k / SEGMENTS
		var a1 := TAU * (k + 1) / SEGMENTS
		for i in 3:
			var p: Vector2 = profile[i]
			var q: Vector2 = profile[i + 1]
			var n2 := Vector2(q.y - p.y, p.x - q.x).normalized()
			var quad := [[p, a0], [q, a0], [q, a1], [p, a1]]
			for v in [0, 2, 1, 0, 3, 2]:
				var pt: Vector2 = quad[v][0]
				var a: float = quad[v][1]
				st.set_normal(Vector3(n2.x, n2.y * cos(a), n2.y * sin(a)))
				st.add_vertex(Vector3(pt.x, pt.y * cos(a), pt.y * sin(a)))
	_cover = MeshInstance3D.new()
	_cover.mesh = st.commit()
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.035, 0.033, 0.03)
	black.roughness = 0.45
	_cover.material_override = black
	_cover.position = Vector3(FACE_X, _center.y, _center.z)
	base.add_child(_cover)
	for k in COVER_SCREWS:
		var a := TAU * (k + 0.5) / COVER_SCREWS
		var screw := MeshInstance3D.new()
		var head := CylinderMesh.new()
		head.top_radius = 0.0017
		head.bottom_radius = 0.0019
		head.height = 0.0006
		screw.mesh = head
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color(0.72, 0.72, 0.70)
		steel.metallic = 0.8
		steel.roughness = 0.4
		screw.material_override = steel
		screw.rotation.z = -PI / 2
		screw.position = Vector3(COVER_THICKNESS + 0.0002, HOLE_RADIUS * cos(a), HOLE_RADIUS * sin(a))
		_cover.add_child(screw)


## Cavaliers posés d'après le câblage de la machine (réglages F1, messages…).
func _sync_from_machine() -> void:
	if _out:
		return
	_pairs = controller.enigma.get_ukw_d_wiring().split(" ", false)
	_rebuild_jumpers()


func busy() -> bool:
	return _out or _moving


func is_out() -> bool:
	return _out


func toggle() -> void:
	if _out:
		put_back()
	else:
		take_out()


## Sort le réflecteur et le présente, face aux douilles, devant la caméra.
## `move_camera` à false : l'appelant (le didacticiel) place lui-même la caméra.
func take_out(move_camera := true) -> void:
	if _carrier == null or _out or _moving:
		return
	if controller.is_lid_closed():
		controller.show_hint("Ouvrez d'abord le couvercle (F5) pour sortir le réflecteur.", 3.0)
		return
	if controller.rotor_handling and controller.rotor_handling.busy():
		return
	controller.release_key()
	_moving = true
	_out = true
	_pairs = controller.enigma.get_ukw_d_wiring().split(" ", false)
	_rebuild_jumpers()
	for l in _labels:
		l.visible = wirable()
	controller.set_lid_raised(true)
	_camera_saved = {}
	if move_camera:
		_camera_saved = {"target": camera.target, "distance": camera.distance}
		_tween_camera(SHOW_POINT, CAMERA_DISTANCE)
	controller._sound("key_up")
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(_place, 0.0, 1.0, OUT_TIME)
	await tw.finished
	_moving = false
	_show_model()   # douilles cliquables, message


## Remet le réflecteur en place ; un câblage incomplet est abandonné.
func put_back() -> void:
	if not _out or _moving:
		return
	_moving = true
	_selected = ""
	_marker.visible = false
	for b in _socket_bodies:
		b.collision_layer = 0
	var current: String = controller.enigma.get_ukw_d_wiring()
	if _pairs.size() != 12:
		controller.show_hint("Câblage incomplet (%d paires sur 12) : l'ancien câblage est gardé." % _pairs.size(), 4.0)
		_pairs = current.split(" ", false)
		_rebuild_jumpers()
	else:
		controller.show_hint("")
	if not _camera_saved.is_empty():
		_tween_camera(_camera_saved.target, _camera_saved.distance)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(_place, 1.0, 0.0, OUT_TIME)
	await tw.finished
	for l in _labels:
		l.visible = false
	controller._sound("detent")
	controller.set_lid_raised(false)
	_out = false
	_moving = false
	_sync_from_machine()   # la clé a pu changer pendant qu'il était sorti
	pairs_changed.emit()


## Remplace tous les cavaliers ; les 12 paires posées, le câblage s'applique à la machine.
func set_pairs(pairs: PackedStringArray) -> void:
	_pairs = pairs.duplicate()
	_selected = ""
	_marker.visible = false
	_rebuild_jumpers()
	if _pairs.size() == 12:
		controller.apply_settings({"ukw_d": " ".join(_pairs)})
	if _out and not _moving:
		_show_hint()


## Clic sur une douille du réflecteur sorti.
func socket_clicked(letter: String) -> void:
	if not _out or _moving or not wirable():
		return
	var pair := _pair_of(letter)
	if pair != "":
		_pairs.remove_at(_pairs.find(pair))
		_selected = ""
		_marker.visible = false
		controller._sound("plug_out")
	elif _selected == "":
		_selected = letter
		_marker.position = _sockets[letter] + Vector3(0.0012, 0, 0)
		_marker.visible = true
		controller._sound("detent")
		_show_hint()
		return
	elif _selected == letter:
		_selected = ""
		_marker.visible = false
		_show_hint()
		return
	else:
		_pairs.append(_selected + letter if _selected < letter else letter + _selected)
		_selected = ""
		_marker.visible = false
		controller._sound("plug_in")
	_rebuild_jumpers()
	pairs_changed.emit()
	if _pairs.size() == 12:
		var err: String = controller.apply_settings({"ukw_d": " ".join(_pairs)})
		if err != "":
			controller.show_hint(err, 4.0)
			return
	_show_hint()


func _show_hint() -> void:
	if not wirable():
		controller.show_hint("Réflecteur %s : câblage fixe, rien à régler\nLe réflecteur D se câble à la main : choisissez-le dans les réglages (F1) · double-clic ou Échap : remettre en place"
			% controller.enigma.reflector_name)
		return
	var text := "Réflecteur D : %d paires sur 12" % _pairs.size()
	if _pairs.size() == 12:
		text += " · câblage appliqué"
	if _selected != "":
		text += " · douille %s choisie : cliquez sur l'autre extrémité" % _selected
	controller.show_hint(text + "\nClic sur deux douilles : cavalier · clic sur une douille câblée : le retirer"
		+ " · J et Y : paire fixe · double-clic ou Échap : remettre en place")


## Place le réflecteur entre sa position (t = 0) et sa présentation (t = 1) : il se soulève,
## puis avance en pivotant d'un quart de tour, douilles vers l'avant.
func _place(t: float) -> void:
	var lifted := _center + LIFT_OUT
	var pos: Vector3
	var turn := 0.0
	if t < 0.45:
		pos = _center.lerp(lifted, smoothstep(0.0, 1.0, t / 0.45))
	else:
		var u := smoothstep(0.0, 1.0, (t - 0.45) / 0.55)
		pos = lifted.lerp(SHOW_POINT, u)
		turn = -PI / 2 * u
	_carrier.transform = Transform3D(Basis(Vector3.UP, turn), pos) * Transform3D(Basis(), -_center)


func _rebuild_jumpers() -> void:
	for p in _jumpers:
		_jumpers[p].queue_free()
	_jumpers.clear()
	for p in _pairs:
		_jumpers[p] = _make_jumper(p[0], p[1])


## Cavalier : deux fiches bananes et un fil qui s'arrondit au-dessus de la face.
func _make_jumper(a: String, b: String) -> Node3D:
	var root := Node3D.new()
	root.visible = wirable()
	_carrier.add_child(root)
	for letter in [a, b]:
		var plug := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.0021
		cyl.bottom_radius = 0.0021
		cyl.height = 0.005
		plug.mesh = cyl
		plug.material_override = _plug_material
		plug.rotation.z = PI / 2
		plug.position = _sockets[letter] + Vector3(0.0025, 0, 0)
		root.add_child(plug)
	var wire := MeshInstance3D.new()
	wire.mesh = controller.plugboard._tube(jumper_points(a, b), 0.0009, 6)
	wire.material_override = _wire_material
	root.add_child(wire)
	return root


## Courbe du fil d'un cavalier, d'une douille à l'autre.
func jumper_points(a: String, b: String) -> PackedVector3Array:
	var p0: Vector3 = _sockets[a] + Vector3(0.005, 0, 0)
	var p3: Vector3 = _sockets[b] + Vector3(0.005, 0, 0)
	var bulge := 0.006 + p0.distance_to(p3) * 0.35
	var p1 := p0 + Vector3(bulge, 0, 0)
	var p2 := p3 + Vector3(bulge, 0, 0)
	var pts := PackedVector3Array()
	for i in 25:
		var s := i / 24.0
		var u := 1.0 - s
		pts.append(u * u * u * p0 + 3 * u * u * s * p1 + 3 * u * s * s * p2 + s * s * s * p3)
	return pts


func _pair_of(letter: String) -> String:
	for p in _pairs:
		if p.contains(letter):
			return p
	return ""


func _tween_camera(target: Vector3, distance: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_parallel()
	tw.tween_property(camera, "target", target, OUT_TIME)
	tw.tween_method(func(d: float): camera.distance = d; camera._apply(), camera.distance, distance, OUT_TIME)
