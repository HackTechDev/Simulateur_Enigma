# Trajet du courant en 3D (mode pédagogique, F12) : un fil lumineux, dessiné par-dessus la
# machine, suit le courant de la dernière lettre tapée :
#   touche -> douille du tableau (-> câble -> douille échangée) -> contact du disque
#   d'entrée -> chaque rotor, de droite à gauche (en jaune) -> réflecteur -> rotors de gauche
#   à droite (en rouge) -> disque d'entrée -> tableau -> lampe.
# Sur les faces des rotors, chaque lettre est un contact placé sur un cercle autour de
# l'axe, au 26e de tour de sa lettre : on voit le courant sauter d'un contact à l'autre.
# Les lettres sont celles de `EnigmaMachine.last_trace`, repérées sur les contacts fixes
# (ceux du disque d'entrée). Le 4e rotor de la M4 et l'Uhr n'ont pas de modèle 3D : leur
# changement de lettre se fait sur le segment qui les traverse.
class_name CurrentPath3D
extends Node3D

const FORWARD := Color(1.0, 0.82, 0.25)
const BACKWARD := Color(1.0, 0.32, 0.22)
const RADIUS := 0.0009            # rayon du fil, en mètres
const CONTACT_RADIUS := 0.019     # cercle des contacts autour de l'axe des rotors
const ROTOR_HALF := 0.0095        # demi-épaisseur d'un rotor (faces de contact)
const ENTRY_GAP := 0.012          # disque d'entrée, à droite du rotor de droite
const REFLECTOR_GAP := 0.006      # face du réflecteur, à gauche du rotor de gauche
const GROW_SPEED := 0.9           # vitesse d'apparition du fil, en mètres par seconde

var controller: Node
var hud: Node
var exploded: Node

var _materials := {}
var _segments: Array = []         # [a, b, couleur] dans le repère de la machine
var _total := 0.0
var _shown := 0.0
var _nodes: Array[MeshInstance3D] = []
var _built_segments := 0


func _ready() -> void:
	for c in [FORWARD, BACKWARD]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.no_depth_test = true    # visible à travers le couvercle et les pièces
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority = 10
		_materials[c] = m
	controller.key_pressed.connect(func(_i, _o): rebuild())
	visible = false


func _process(delta: float) -> void:
	var want: bool = hud.trace_panel.visible and not exploded.exploded and not _segments.is_empty()
	if want != visible:
		visible = want
	if not visible or _shown >= _total:
		return
	_shown = minf(_shown + GROW_SPEED * delta, _total)
	_draw_until(_shown)


## Recalcule le fil pour la dernière lettre et le fait réapparaître depuis la touche.
func rebuild() -> void:
	_segments = _path(controller.enigma.last_trace)
	_total = 0.0
	for s in _segments:
		_total += (s[0] as Vector3).distance_to(s[1])
	_shown = 0.0
	for n in _nodes:
		n.queue_free()
	_nodes.clear()
	_built_segments = 0


## Montre le fil complet tout de suite (captures, tests).
func finish() -> void:
	_shown = _total
	_draw_until(_total)


func _draw_until(length: float) -> void:
	var done := 0.0
	for i in _segments.size():
		var a: Vector3 = _segments[i][0]
		var b: Vector3 = _segments[i][1]
		var l := a.distance_to(b)
		if done >= length:
			break
		var part := 1.0 if l <= 0.0 else clampf((length - done) / l, 0.0, 1.0)
		if i < _built_segments:
			done += l
			continue
		var end := a.lerp(b, part)
		var mi: MeshInstance3D
		if i < _nodes.size():
			mi = _nodes[i]
		else:
			mi = MeshInstance3D.new()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.material_override = _materials[_segments[i][2]]
			add_child(mi)
			_nodes.append(mi)
			var joint := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = RADIUS * 1.8
			sphere.height = RADIUS * 3.6
			sphere.radial_segments = 8
			sphere.rings = 4
			joint.mesh = sphere
			joint.material_override = mi.material_override
			joint.position = a
			mi.add_child(joint)
		if a.distance_to(end) > 0.0001:
			mi.mesh = _segment_mesh(a, end)
		if part >= 1.0:
			_built_segments = i + 1
		done += l


static func _segment_mesh(a: Vector3, b: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := (b - a).normalized()
	var side := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := t.cross(side)
	const SIDES := 6
	for k in SIDES:
		var d1 := side * cos(TAU * k / SIDES) + up * sin(TAU * k / SIDES)
		var d2 := side * cos(TAU * (k + 1) / SIDES) + up * sin(TAU * (k + 1) / SIDES)
		for v in [[a, d1], [b, d1], [b, d2], [a, d1], [b, d2], [a, d2]]:
			st.set_normal(v[1])
			st.add_vertex(v[0] + v[1] * RADIUS)
	return st.commit()


# --- Géométrie du trajet ---------------------------------------------------------------

## Contact d'une lettre sur la face d'un rotor (ou d'un disque) placée en `x`.
func _contact(x: float, letter: String) -> Vector3:
	var a := TAU * (letter.unicode_at(0) - 65) / 26.0
	return Vector3(x, controller.ROTOR_AXIS_Y + CONTACT_RADIUS * cos(a),
		controller.ROTOR_AXIS_Z + CONTACT_RADIUS * sin(a))


func _socket(letter: String) -> Vector3:
	return controller.plugboard._sockets[letter]


func _key_top(letter: String) -> Vector3:
	var box: AABB = controller.subtree_aabb(controller._keys[letter])
	return Vector3(box.get_center().x, box.end.y, box.get_center().z)


func _lamp(letter: String) -> Vector3:
	var mi: MeshInstance3D = controller._lamps[letter][0]
	return (mi.global_transform * mi.get_aabb()).get_center()


## Segments [début, fin, couleur] du trajet décrit par `trace`.
func _path(trace: Array[Dictionary]) -> Array:
	var segs: Array = []
	if trace.size() < 3:
		return segs
	var rotors: Array = []          # étages des trois rotors, aller puis retour
	var board_in: Dictionary = trace[0]
	var board_out: Dictionary = trace[-1]
	var refl := {}
	for st in trace:
		var name := String(st.stage)
		if name.begins_with("Rotor "):
			rotors.append(st)
		elif name.begins_with("Réflecteur"):
			refl = st
	if rotors.size() != 6 or refl.is_empty():
		return segs
	var xs: PackedFloat32Array = controller.slot_x
	var entry_x: float = xs[2] + ROTOR_HALF + ENTRY_GAP
	var refl_x: float = xs[0] - ROTOR_HALF - REFLECTOR_GAP
	var pts: Array = []
	# Aller : touche, tableau, disque d'entrée.
	pts.append(_key_top(board_in.in))
	pts.append(_socket(board_in.in))
	if board_in.out != board_in.in:
		pts.append(_socket(board_in.out))
	pts.append(_contact(entry_x, board_in.out))
	# Rotors de droite à gauche : contact d'entrée (face droite), de sortie (face gauche).
	for k in 3:
		var slot := 2 - k
		pts.append(_contact(xs[slot] + ROTOR_HALF, rotors[k].in))
		pts.append(_contact(xs[slot] - ROTOR_HALF, rotors[k].out))
	pts.append(_contact(refl_x, refl.in))
	_add_polyline(segs, pts, FORWARD)
	# Retour : réflecteur, rotors de gauche à droite, disque d'entrée, tableau, lampe.
	pts = [_contact(refl_x, refl.in), _contact(refl_x - 0.01, refl.in), _contact(refl_x - 0.01, refl.out),
		_contact(refl_x, refl.out)]
	for k in 3:
		pts.append(_contact(xs[k] - ROTOR_HALF, rotors[3 + k].in))
		pts.append(_contact(xs[k] + ROTOR_HALF, rotors[3 + k].out))
	pts.append(_contact(entry_x, board_out.in))
	pts.append(_socket(board_out.in))
	if board_out.out != board_out.in:
		pts.append(_socket(board_out.out))
	pts.append(_lamp(board_out.out))
	_add_polyline(segs, pts, BACKWARD)
	return segs


static func _add_polyline(segs: Array, pts: Array, color: Color) -> void:
	for i in pts.size() - 1:
		if (pts[i] as Vector3).distance_to(pts[i + 1]) > 0.0001:
			segs.append([pts[i], pts[i + 1], color])
