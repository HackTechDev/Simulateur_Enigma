# Tableau de connexions en 3D : douilles cliquables, fiches et câbles.
#
#  - 1er clic sur une douille libre : elle est sélectionnée (repère lumineux).
#  - 2e clic sur une autre douille libre : un câble relie les deux lettres.
#  - Clic sur une douille déjà câblée : le câble est retiré.
# Les douilles suivent la disposition du clavier : rangées QWERTZUIO / ASDFGHJK / PYXCVBNML.
# Le modèle de fiche vient de la CAO (« Patch Panel Plug Assembly », branchée sur Q à l'origine).
extends Node

@export var machine_root: Node3D
@export var controller: Node

const ROWS := ["QWERTZUIO", "ASDFGHJK", "PYXCVBNML"]
const MAX_CABLES := 13
const CABLE_RADIUS := 0.0022
const CABLE_COLOR := Color(0.11, 0.09, 0.08)
const SELECT_COLOR := Color(1.0, 0.75, 0.3)

var _panel: Node3D                 # les câbles lui sont rattachés (ils suivent la vue éclatée)
var _sockets := {}            # lettre -> centre de la douille (repère de machine_root)
var _plug_template: MeshInstance3D
var _plug_origin := Vector3.ZERO   # centre de la douille où la fiche CAO est branchée
var _plug_tail_z := 0.0            # arrière de la fiche (départ du câble), en z
var _cables := {}             # paire triée « AB » -> Node3D
var _selected := ""
var _marker: MeshInstance3D
var _cable_material: StandardMaterial3D


func _ready() -> void:
	var panel := machine_root.find_child("Patch Panel Assembly", true, false) as Node3D
	assert(panel != null, "Tableau de connexions introuvable (relancer tools/build_models.sh)")
	_panel = panel
	_setup_sockets(panel)
	_setup_plug(panel)
	_cable_material = StandardMaterial3D.new()
	_cable_material.albedo_color = CABLE_COLOR
	_cable_material.roughness = 0.85
	_cable_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.0055
	ring.outer_radius = 0.0075
	_marker.mesh = ring
	_marker.rotation.x = PI / 2   # anneau face à l'avant
	var mm := StandardMaterial3D.new()
	mm.albedo_color = SELECT_COLOR
	mm.emission_enabled = true
	mm.emission = SELECT_COLOR
	mm.emission_energy_multiplier = 3.0
	_marker.material_override = mm
	_marker.visible = false
	_panel.add_child(_marker)
	controller.settings_changed.connect(_sync_from_machine)
	_sync_from_machine()


## Repère les 26 douilles et leur donne une lettre d'après leur rangée et leur position.
func _setup_sockets(panel: Node) -> void:
	var found := []
	for n in panel.get_children():
		if n is MeshInstance3D and String(n.name).begins_with("Banana Jack Socket"):
			found.append(n)
	assert(found.size() == 26, "26 douilles attendues, %d trouvées" % found.size())
	found.sort_custom(func(a, b): return a.get_aabb().get_center().y > b.get_aabb().get_center().y)
	var start := 0
	for r in 3:
		var row := found.slice(start, start + ROWS[r].length())
		start += ROWS[r].length()
		row.sort_custom(func(a, b): return a.get_aabb().get_center().x < b.get_aabb().get_center().x)
		for k in row.size():
			var letter: String = ROWS[r][k]
			var sock: MeshInstance3D = row[k]
			var c: Vector3 = sock.get_aabb().get_center()
			_sockets[letter] = c
			if String(sock.name).contains("Inserted"):
				_plug_origin = c
			# Zone cliquable : la douille, prolongée vers l'avant jusqu'à la face du panneau.
			var aabb: AABB = sock.get_aabb()
			var body := StaticBody3D.new()
			body.set_meta("kind", "socket")
			body.set_meta("letter", letter)
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(aabb.size.x, aabb.size.y, aabb.size.z + 0.012)
			shape.shape = box
			shape.position = c + Vector3(0, 0, 0.006)
			body.add_child(shape)
			sock.add_child(body)


func _setup_plug(panel: Node) -> void:
	_plug_template = panel.find_child("Patch Panel Plug Assembly", false, false) as MeshInstance3D
	assert(_plug_template != null, "Modèle de fiche introuvable")
	_plug_template.visible = false
	var b := _plug_template.get_aabb()
	_plug_tail_z = b.end.z


# --- Actions -----------------------------------------------------------------

func socket_clicked(letter: String) -> void:
	var pair := _pair_of(letter)
	if pair != "":
		_selected = ""
		_marker.visible = false
		_commit(_pairs_without(pair))
		_sound("plug_out")
	elif _selected == "":
		if _cables.size() >= MAX_CABLES:
			return
		_selected = letter
		_sound("detent")
		_marker.position = _sockets[letter] + Vector3(0, 0, 0.0085)
		_marker.visible = true
	elif _selected == letter:
		_selected = ""
		_marker.visible = false
	else:
		var a := _selected
		_selected = ""
		_marker.visible = false
		var pairs := _pairs_without("")
		pairs.append(_sorted_pair(a, letter))
		_commit(pairs)
		_sound("plug_in")


func _commit(pairs: PackedStringArray) -> void:
	controller.set_plugboard(" ".join(pairs))   # déclenche settings_changed -> _sync_from_machine


## Recrée les câbles pour refléter le tableau de connexions de la machine.
func _sync_from_machine() -> void:
	var wanted := {}
	var plugs: String = controller.enigma.get_plugboard()
	for p in plugs.split(" ", false):
		wanted[p] = true
	for p in _cables.keys():
		if not wanted.has(p):
			_cables[p].queue_free()
			_cables.erase(p)
	for p in wanted:
		if not _cables.has(p):
			_cables[p] = _make_cable(p[0], p[1])
	if _selected != "" and _pair_of(_selected) != "":
		_selected = ""
		_marker.visible = false


# --- Construction des câbles ---------------------------------------------------

func _make_cable(a: String, b: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Cable %s%s" % [a, b]
	_panel.add_child(root)
	var ends := []
	for letter in [a, b]:
		var plug := MeshInstance3D.new()
		plug.mesh = _plug_template.mesh
		var offset: Vector3 = _sockets[letter] - _plug_origin
		offset.z = 0.0   # toutes les douilles sont dans le plan du panneau
		plug.position = _plug_template.position + offset
		root.add_child(plug)
		var tail := _plug_template.get_aabb().get_center() + offset
		ends.append(Vector3(tail.x, tail.y, _plug_tail_z - 0.004))
	var cable := MeshInstance3D.new()
	cable.mesh = _tube(_cable_path(ends[0], ends[1]), CABLE_RADIUS)
	cable.material_override = _cable_material
	root.add_child(cable)
	return root


## Courbe du câble : sort de chaque fiche vers l'avant puis pend sous le tableau.
func _cable_path(p0: Vector3, p3: Vector3) -> PackedVector3Array:
	var span := p0.distance_to(p3)
	var sag := Vector3(0, -0.03 - span * 0.35, 0.025 + span * 0.15)
	var p1 := p0 + Vector3(0, 0, 0.03) + sag * 0.6
	var p2 := p3 + Vector3(0, 0, 0.03) + sag * 0.6
	var pts := PackedVector3Array()
	var n := 32
	for i in n + 1:
		var t := float(i) / n
		var u := 1.0 - t
		pts.append(u * u * u * p0 + 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t * p3)
	return pts


## Tube de section ronde le long d'une polyligne.
static func _tube(pts: PackedVector3Array, radius: float, sides := 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	# Repère transporté le long de la courbe (évite les torsions du tube).
	var first_t := (pts[1] - pts[0]).normalized()
	var side := first_t.cross(Vector3.UP if absf(first_t.y) < 0.9 else Vector3.RIGHT).normalized()
	for i in pts.size():
		var tangent := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = (side - tangent * side.dot(tangent)).normalized()
		var up := tangent.cross(side)
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(side * cos(a) + up * sin(a))
		rings.append(ring)
	for i in pts.size() - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			var quad := [[i, k], [i + 1, k], [i + 1, k2], [i, k], [i + 1, k2], [i, k2]]
			for q in quad:
				var dir: Vector3 = rings[q[0]][q[1]]
				st.set_normal(dir)
				st.add_vertex(pts[q[0]] + dir * radius)
	return st.commit()


# --- Utilitaires -----------------------------------------------------------------

func _pair_of(letter: String) -> String:
	for p in _cables:
		if p.contains(letter):
			return p
	return ""


func _pairs_without(pair: String) -> PackedStringArray:
	var out := PackedStringArray()
	for p in _cables:
		if p != pair:
			out.append(p)
	return out


static func _sorted_pair(a: String, b: String) -> String:
	return a + b if a < b else b + a


func _sound(name: String) -> void:
	if controller.sfx:
		controller.sfx.play(name)
