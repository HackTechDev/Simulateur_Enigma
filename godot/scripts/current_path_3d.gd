# Trajet du courant en 3D (mode pédagogique, F12) : un fil lumineux suit le courant de la
# dernière lettre tapée à travers les vraies pièces de la réplique :
#   touche -> levier -> microrupteur -> faisceau -> douille du tableau (-> câble -> douille
#   échangée) -> faisceau -> disque d'entrée -> broches et contacts de chaque rotor, de droite
#   à gauche (en jaune) -> réflecteur -> retour par les rotors (en rouge) -> tableau ->
#   faisceau -> carte des lampes -> lampe.
#
# Toutes les cotes sont relevées sur la CAO (en mm, repère FreeCAD : x à droite, y vers
# l'arrière, z en haut ; `_cad` les convertit). Les faisceaux suivent la pièce « Frame Wire
# Bundles » (« Input Wires » et « Key Switches/Lamps »), qui n'est que dans le sous-ensemble du
# bâti : les fils des lampes passent derrière les microrupteurs et remontent par la gauche.
#
# Contacts : 26 par face, sur un cercle de 22,6 mm. L'indice d'un contact fixe (disque
# d'entrée, réflecteur) croît vers l'arrière, comme les lettres des bagues, à partir de la
# fenêtre du couvercle (A), un cran en avant du sommet. B et O tombent ainsi au sommet et en
# bas, là où la CAO du réflecteur D n'a pas de douille : c'est la paire fixe. Le contrôleur a
# aligné les broches des rotors, qui sont décalées d'un demi-cran dans la CAO.
#
# Le 4e rotor de la M4 et l'Uhr n'ont pas de modèle 3D : la lettre change sur le segment qui
# les traverse. Dans un réflecteur fermé (A, B, C), le courant passe d'un contact à l'autre sur
# la carte ; avec le D, il suit le cavalier.
class_name CurrentPath3D
extends Node3D

const FORWARD := Color(1.0, 0.82, 0.25)
const BACKWARD := Color(1.0, 0.32, 0.22)
const HIDDEN_ALPHA := 0.55        # partie du fil masquée par une pièce
const RADIUS := 0.0008            # rayon du fil, en mètres
const BEAD := 2.0                 # renflement du fil à chaque contact (× RADIUS)
const SIDES := 7
const CORNER := 0.004             # arrondi des coudes
var grow_time := 1.6              # durée d'apparition du fil (préférences ; 0 : immédiate)

const STEP := TAU / 26.0
const CONTACT_RADIUS := 0.0226
## Cotes en x, relatives au centre d'un rotor.
const PIN_TIP := 0.0145           # pointe des broches à ressort, face droite
const WIRE_PLANE := -0.004        # fils croisés, sous le « Wire Cover »
const OUTPUT_FACE := -0.0115      # plots en laiton, face gauche
## Cotes en x, dans la machine.
const ENTRY_FACE := 0.0214        # plots du disque d'entrée (« Input Box »)
const ENTRY_BOARD := 0.0281
const REFLECTOR_PIN := -0.062
const REFLECTOR_BOARD := -0.0749

## Faisceaux (mm, repère CAO), du tableau de connexions vers l'arrière.
const PANEL_BACK_Y := -126.0
const HARNESS_X := 122.2
const INPUT_Z := 71.0
const KEYS_Z := 62.0
const INPUT_WIRES := [[122.2, -61], [116.2, -53.3], [109.2, -47.5], [109.2, 4.1], [113.3, 20], [113.3, 25.3],
	[109, 28.4], [51.8, 28], [34.1, 28], [28.1, 34], [28.1, 47.9]]
const KEY_WIRES := [[122.2, -61, 62], [116.2, -53.3, 62], [109.2, -47.7, 62], [109.2, 0, 62], [103.2, 9, 53.9]]
const LAMP_WIRES := [[-102.3, 9, 53.9], [-109.3, 0, 62], [-109.3, -39.4, 62], [-109.3, -47, 58.8],
	[-109.3, -56, 64], [-109.3, -53.5, 70.5], [-109.3, -3.1, 70.5], [-109.3, 1.1, 75], [-109.3, 1.1, 86.9]]
const RETURN_OFFSET := Vector3(-0.0018, -0.0018, 0)   # aller et retour côte à côte

const SHADER := "shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled%s;
uniform vec4 color : source_color;
uniform float shown = 0.0;
void fragment() {
	if (UV.x > shown) { discard; }
	ALBEDO = color.rgb;
	ALPHA = color.a;
}"

signal stage_changed   # le signal entre dans un étage, ou en sort

# Suivi du signal aux flèches : un appui bref mène à l'étage voisin, un appui maintenu fait
# défiler. Les rotors et le réflecteur, courts, prennent une part fixe du temps de parcours.
const GUIDED_TIME := 7.0          # s, de la touche à la lampe (didacticiel et défilement)
const CORE_SHARE := 0.6           # part passée dans les rotors et le réflecteur
const STEP_TIME := 0.45           # s, d'un étage à l'autre
const HOLD_DELAY := 0.35          # s, au-delà l'appui est « maintenu »

var guided := false               # didacticiel : le fil pousse lentement
var manual := false               # une flèche a pris la main, jusqu'à la prochaine lettre
var stage := -1                   # indice, dans _stages, de l'étage où est la pointe ; -1 : entre deux
var _stages: Array = []           # {start, end (longueurs de fil), first, last (lignes de last_trace), core}
var _marks: Array = []            # repères posés par _path, convertis en _stages par rebuild
var _core_length := 0.0
var _dir := 0                     # flèche enfoncée : -1, 0, 1
var _dir_time := 0.0
var _goal := -1.0                 # longueur à atteindre après un appui bref ; -1 : aucune
var _goal_speed := 0.0

var controller: Node
var hud: Node
var exploded: Node

var held := false                # le ralenti (slow_motion.gd) fait avancer le fil lui-même
var _segments: Array = []         # [a, b, couleur] dans le repère de la machine
var _total := 0.0
var _shown := 0.0
var _dirty := false               # trajet à recalculer à la prochaine image visible
var _wires: Array[MeshInstance3D] = []      # aller, retour
var _wire_materials: Array = []   # [matériau visible, matériau masqué] de chaque fil


func _ready() -> void:
	var shaders: Array[Shader] = []
	for mode in ["", ", depth_test_disabled"]:
		var sh := Shader.new()
		sh.code = SHADER % mode
		shaders.append(sh)
	for c: Color in [FORWARD, BACKWARD]:
		# Deux passes : le fil derrière les pièces, atténué, puis sa partie visible.
		var front := ShaderMaterial.new()
		front.shader = shaders[0]
		front.set_shader_parameter("color", c)
		front.render_priority = 11
		var behind := ShaderMaterial.new()
		behind.shader = shaders[1]
		behind.set_shader_parameter("color", Color(c, HIDDEN_ALPHA))
		behind.render_priority = 10
		behind.next_pass = front
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = behind
		add_child(mi)
		_wires.append(mi)
		_wire_materials.append([front, behind])
	controller.key_pressed.connect(func(_i, _o): _dirty = true)
	visible = false


func _process(delta: float) -> void:
	visible = (hud.trace_panel.visible and not exploded.exploded
		and not controller.enigma.last_trace.is_empty())
	if not visible:
		_dir = 0
		return
	if held:
		return
	if _dirty:
		rebuild()
		if controller.auto_typing:   # frappe rapide : pas le temps de voir le fil pousser
			_set_shown(_total)
	if manual:
		_move_by_hand(delta)
	elif _shown < _total:
		var speed := _guided_speed() if guided and grow_time > 0.0 else _total / maxf(grow_time, 0.001)
		_set_shown(minf(_shown + speed * delta, _total))


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.keycode in [KEY_LEFT, KEY_RIGHT]:
		return
	var way := 1 if event.keycode == KEY_RIGHT else -1
	if not event.pressed:
		if _dir == way:
			_dir = 0
		return
	if not visible or held or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	get_viewport().set_input_as_handled()
	if event.echo:
		return
	if _dirty:
		rebuild()
	_dir = way
	_dir_time = 0.0
	manual = true
	_goal = _next_stop(_goal if _goal >= 0.0 else _shown, way)
	_goal_speed = absf(_goal - _shown) / STEP_TIME


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:   # le relâchement n'arrivera pas
		_dir = 0


func _move_by_hand(delta: float) -> void:
	_dir_time += delta
	if _dir != 0 and _dir_time > HOLD_DELAY:
		_goal = -1.0
		_set_shown(clampf(_shown + _dir * _guided_speed() * delta, 0.0, _total))
	elif _goal >= 0.0:
		_set_shown(move_toward(_shown, _goal, _goal_speed * delta))
		if is_equal_approx(_shown, _goal):
			_goal = -1.0


## Arrêts : la touche, la sortie de chaque étage, la lampe.
func _next_stop(from: float, way: int) -> float:
	var stops: Array = [0.0]
	stops.append_array(_stages.map(func(s): return s.end))
	stops.append(_total)
	if way < 0:
		stops.reverse()
	for s: float in stops:
		if (s - from) * way > 0.0005:
			return s
	return stops[-1]


func _guided_speed() -> float:
	if stage >= 0 and _stages[stage].core:
		return _core_length / (GUIDED_TIME * CORE_SHARE)
	return (_total - _core_length) / (GUIDED_TIME * (1.0 - CORE_SHARE))


## Lignes de last_trace où se trouve le signal : [première, dernière], ou [] entre deux étages.
func current_rows() -> Array:
	return [] if stage < 0 else [_stages[stage].first, _stages[stage].last]


## Recalcule le fil pour la dernière lettre ; il réapparaît depuis la touche.
func rebuild() -> void:
	_dirty = false
	manual = false
	_goal = -1.0
	_segments = []
	_marks = []
	_stages = []
	_total = 0.0
	var lines := _path(controller.enigma.last_trace)
	for i in lines.size():
		var color := FORWARD if i == 0 else BACKWARD
		var pts := _round_corners(lines[i])
		_wires[i].mesh = _tube(pts, _total)
		for k in pts.size() - 1:
			_segments.append([pts[k][0], pts[k + 1][0], color])
			_total += (pts[k][0] as Vector3).distance_to(pts[k + 1][0])
	_place_stages()
	_set_shown(0.0)


## Longueur de fil au début et à la fin de chaque étage : les coudes arrondis ont déplacé
## les points, on prend le plus proche en avançant toujours.
func _place_stages() -> void:
	_core_length = 0.0
	var i := 0
	var at := 0.0
	for m in _marks:
		var ends: Array[float] = []
		for p: Vector3 in [m.from, m.to]:
			var best := INF
			var best_i := i
			var best_at := at
			var run := at
			for k in range(i, _segments.size()):
				if _segments[k][2] == m.color and p.distance_to(_segments[k][0]) < best - 1e-6:
					best = p.distance_to(_segments[k][0])
					best_i = k
					best_at = run
				run += (_segments[k][0] as Vector3).distance_to(_segments[k][1])
				if _segments[k][2] == m.color and p.distance_to(_segments[k][1]) < best - 1e-6:
					best = p.distance_to(_segments[k][1])
					best_i = k + 1
					best_at = run
			i = best_i
			at = best_at
			ends.append(at)
		_stages.append({"start": ends[0], "end": ends[1], "first": m.first, "last": m.last, "core": m.core})
		if m.core:
			_core_length += ends[1] - ends[0]


## Note l'étage parcouru depuis le point d'indice `from` de la ligne en construction.
func _mark(pts: Array, from: int, color: Color, first: int, last: int, core := true) -> void:
	_marks.append({"from": pts[from][0], "to": pts[-1][0], "color": color, "first": first, "last": last, "core": core})


## Pointe du fil, dans le repère de la machine.
func tip() -> Vector3:
	var left := _shown
	for s in _segments:
		var length: float = (s[0] as Vector3).distance_to(s[1])
		if left <= length:
			return (s[0] as Vector3).lerp(s[1], left / maxf(length, 1e-6))
		left -= length
	return _segments[-1][1] if not _segments.is_empty() else Vector3.ZERO


## Vrai quand la pointe est sur le fil du retour, après le réflecteur.
func going_back() -> bool:
	var left := _shown
	for s in _segments:
		left -= (s[0] as Vector3).distance_to(s[1])
		if left <= 0.0:
			return s[2] == BACKWARD
	return true


## Montre le fil complet tout de suite (captures, tests).
func finish() -> void:
	if _dirty:
		rebuild()
	_set_shown(_total)


func _set_shown(length: float) -> void:
	_shown = length
	for pair in _wire_materials:
		for m: ShaderMaterial in pair:
			m.set_shader_parameter("shown", length + 0.001)
	var now := -1
	for i in _stages.size():
		if length > _stages[i].start and length <= _stages[i].end + 0.0001:
			now = i
			break
	if now != stage:
		stage = now
		stage_changed.emit()


# --- Maillage --------------------------------------------------------------------------

## Points [position, contact ?] : remplace chaque coude par un petit arc. Les contacts, qui
## portent un renflement, restent à leur place exacte.
static func _round_corners(pts: Array) -> Array:
	var clean: Array = []
	for p in pts:
		if clean.is_empty() or (clean[-1][0] as Vector3).distance_to(p[0]) > 0.0002:
			clean.append(p)
	var out: Array = [clean[0]]
	for i in range(1, clean.size() - 1):
		var p: Vector3 = clean[i][0]
		var a: Vector3 = clean[i - 1][0]
		var b: Vector3 = clean[i + 1][0]
		var da := p.distance_to(a)
		var db := p.distance_to(b)
		if clean[i][1] or (a - p).angle_to(b - p) > PI - 0.15:
			out.append(clean[i])
			continue
		var p0 := p.lerp(a, minf(CORNER, da * 0.45) / da)
		var p2 := p.lerp(b, minf(CORNER, db * 0.45) / db)
		for k in 5:
			var t := k / 4.0
			out.append([p0.lerp(p, t).lerp(p.lerp(p2, t), t), false])
	out.append(clean[-1])
	return out


## Tube le long des points ; UV.x est la distance depuis la touche (`start` pour le premier
## point), que le shader compare à la longueur montrée.
static func _tube(pts: Array, start: float) -> ArrayMesh:
	var spine: Array = []   # [position, rayon]
	for i in pts.size():
		var p: Vector3 = pts[i][0]
		if pts[i][1] and i > 0 and i < pts.size() - 1:
			var before := (pts[i - 1][0] as Vector3)
			var after := (pts[i + 1][0] as Vector3)
			var l := RADIUS * 1.6
			spine.append([p.move_toward(before, minf(l, p.distance_to(before) * 0.4)), RADIUS])
			spine.append([p, RADIUS * BEAD])
			spine.append([p.move_toward(after, minf(l, p.distance_to(after) * 0.4)), RADIUS])
		else:
			spine.append([p, RADIUS * (BEAD if pts[i][1] else 1.0)])
	spine.push_front([spine[0][0], 0.0])   # bouts fermés
	spine.push_back([spine[-1][0], 0.0])
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var side := Vector3.ZERO
	var dist := start
	for i in spine.size():
		var p: Vector3 = spine[i][0]
		if i > 0:
			dist += p.distance_to(spine[i - 1][0])
		var t: Vector3 = ((spine[mini(i + 1, spine.size() - 1)][0] as Vector3) - (spine[maxi(i - 1, 0)][0] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		side = side.normalized()
		var up := t.cross(side)
		for k in SIDES:
			var a := TAU * k / SIDES
			verts.append(p + (side * cos(a) + up * sin(a)) * (spine[i][1] as float))
			uvs.append(Vector2(dist, 0))
		if i > 0:
			for k in SIDES:
				var a0 := (i - 1) * SIDES + k
				var a1 := (i - 1) * SIDES + (k + 1) % SIDES
				idx.append_array([a0, a0 + SIDES, a1 + SIDES, a0, a1 + SIDES, a1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Géométrie des pièces ----------------------------------------------------------------

static func _cad(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y) * 0.001


## Contact n° `index` d'un cercle de contacts, dans le plan `x`. L'indice est fractionnaire le
## long des fils croisés d'un rotor.
func _contact(x: float, index: float, radius := CONTACT_RADIUS) -> Vector3:
	var a := (index - 1.0) * STEP   # B (1) au sommet, A un cran en avant
	return Vector3(x, controller.ROTOR_AXIS_Y + radius * cos(a),
		controller.ROTOR_AXIS_Z - radius * sin(a))


static func _index(letter: String) -> int:
	return letter.unicode_at(0) - 65


func _key_top(letter: String) -> Vector3:
	var box: AABB = controller.subtree_aabb(controller._keys[letter])
	return Vector3(box.get_center().x, box.end.y, box.get_center().z)


func _lamp(letter: String) -> Vector3:
	var mi: MeshInstance3D = controller._lamps[letter][0]
	return (mi.global_transform * mi.get_aabb()).get_center()


static func _add(pts: Array, p: Vector3, contact := false) -> void:
	pts.append([p, contact])


## Touche, levier, microrupteur, puis faisceau jusqu'à l'arrière du tableau de connexions.
func _key_to_panel(pts: Array, letter: String) -> void:
	var top := _key_top(letter)
	var x := top.x * 1000.0
	var y := -top.z * 1000.0
	_add(pts, top, true)
	for p in [[y, 65.5], [y + 7, 65.5], [y + 45, 61], [y + 59, 55]]:   # tige, puis levier
		_add(pts, _cad(x, p[0], p[1]))
	_add(pts, _cad(x + 1, y + 67, 60), true)     # microrupteur
	_add(pts, _cad(x + 1, y + 75.5, 70), true)   # sa borne
	_add(pts, _cad(x + 1, 9, 66))
	_add(pts, _cad(x + 1, 9, 53.9))
	for i in range(KEY_WIRES.size() - 1, -1, -1):
		_add(pts, _cad(KEY_WIRES[i][0], KEY_WIRES[i][1], KEY_WIRES[i][2]))
	_add(pts, _cad(HARNESS_X, PANEL_BACK_Y, KEYS_Z))


func _panel_to_lamp(pts: Array, letter: String) -> void:
	_add(pts, _cad(HARNESS_X, PANEL_BACK_Y, KEYS_Z) + RETURN_OFFSET)
	for p in KEY_WIRES + LAMP_WIRES:
		_add(pts, _cad(p[0], p[1], p[2]) + RETURN_OFFSET)
	# Carte des lampes : le long du bord arrière, puis jusqu'à la douille de la lampe.
	var lamp := _lamp(letter)
	_add(pts, _cad(-109.3, 2.5, 87.2))
	_add(pts, Vector3(lamp.x, 0.0872, -0.0025))
	_add(pts, Vector3(lamp.x, 0.0872, lamp.z))
	_add(pts, lamp, true)


## Douille d'arrivée, câble éventuel, douille de départ. `back_z` : hauteur (mm) des faisceaux
## qui arrivent à l'arrière du tableau et qui en repartent.
func _through_panel(pts: Array, from: String, to: String, in_z: float, out_z: float, offset: Vector3) -> void:
	var board: Node = controller.plugboard
	var a: Vector3 = board._sockets[from]
	var b: Vector3 = board._sockets[to]
	var back := -PANEL_BACK_Y * 0.001
	_add(pts, Vector3(a.x, in_z * 0.001, back) + offset)
	_add(pts, Vector3(a.x, a.y, back))
	_add(pts, a, true)
	if from != to:
		if controller.enigma.uhr_enabled:   # pas de boîtier 3D : saut direct devant le tableau
			_add(pts, a + Vector3(0, 0, 0.03))
			_add(pts, b + Vector3(0, 0, 0.03))
		else:
			for p in board.cable_points(from, to):
				_add(pts, p)
		_add(pts, b, true)
	_add(pts, Vector3(b.x, b.y, back))
	_add(pts, Vector3(b.x, out_z * 0.001, back) + offset)


## Traverse un rotor centré en `x`, d'une face à l'autre (`forward` : de droite à gauche).
func _through_rotor(pts: Array, x: float, from: String, to: String, forward: bool) -> void:
	var i0 := float(_index(from))
	var i1 := float(_index(to))
	var faces := [x + PIN_TIP, x + OUTPUT_FACE]
	if not forward:
		faces.reverse()
	_add(pts, _contact(faces[0], i0), true)
	# Fil croisé entre les deux cartes : au plus court, en contournant l'axe.
	var turn := fposmod(i1 - i0 + 13.0, 26.0) - 13.0
	for k in 9:
		var t := k / 8.0
		var r := CONTACT_RADIUS - 0.009 * sin(PI * t) * absf(turn) / 13.0
		_add(pts, _contact(x + WIRE_PLANE, i0 + turn * t, r))
	_add(pts, _contact(faces[1], i1), true)


func _through_reflector(pts: Array, from: String, to: String) -> void:
	_add(pts, _contact(REFLECTOR_PIN, _index(from)), true)
	_add(pts, _contact(REFLECTOR_BOARD, _index(from)))
	var a := EnigmaMachine.bletchley_to_german(from)
	var b := EnigmaMachine.bletchley_to_german(to)
	var rw: Node = controller.reflector_wiring
	if controller.enigma.reflector_name == "D" and a != "" and b != "":
		_add(pts, Vector3(REFLECTOR_BOARD, rw._sockets[a].y, rw._sockets[a].z))
		_add(pts, rw._sockets[a], true)
		for p in rw.jumper_points(a, b):
			_add(pts, p)
		_add(pts, rw._sockets[b], true)
		_add(pts, Vector3(REFLECTOR_BOARD, rw._sockets[b].y, rw._sockets[b].z))
	_add(pts, _contact(REFLECTOR_BOARD, _index(to)))


## Les deux lignes du trajet, aller et retour : listes de points [position, contact ?].
func _path(trace: Array[Dictionary]) -> Array:
	var rotors: Array = []          # étages des trois rotors, aller puis retour
	var rows: Array[int] = []       # leurs lignes dans `trace`
	var refl := {}
	for i in trace.size():
		var st := trace[i]
		if String(st.stage).begins_with("Rotor "):
			rotors.append(st)
			rows.append(i)
		elif String(st.stage).begins_with("Réflecteur"):
			refl = st
	if rotors.size() != 6 or refl.is_empty():
		return []
	var board_in: Dictionary = trace[0]
	var board_out: Dictionary = trace[-1]
	var xs: PackedFloat32Array = controller.slot_x

	var go: Array = []
	_key_to_panel(go, board_in.in)
	var from := go.size()
	_through_panel(go, board_in.in, board_in.out, KEYS_Z, INPUT_Z, Vector3.ZERO)
	_mark(go, from, FORWARD, 0, 0, false)
	_add(go, _cad(HARNESS_X, PANEL_BACK_Y, INPUT_Z))
	for p in INPUT_WIRES:
		_add(go, _cad(p[0], p[1], INPUT_Z))
	_add(go, _contact(ENTRY_BOARD, _index(board_in.out)))
	_add(go, _contact(ENTRY_FACE, _index(board_in.out)), true)
	for k in 3:
		from = go.size()
		_through_rotor(go, xs[2 - k], rotors[k].in, rotors[k].out, true)
		_mark(go, from, FORWARD, rows[k], rows[k])
	_add(go, _contact(REFLECTOR_PIN, _index(refl.in)), true)

	var back: Array = []
	_through_reflector(back, refl.in, refl.out)
	_add(back, _contact(REFLECTOR_PIN, _index(refl.out)), true)
	_mark(back, 0, BACKWARD, rows[2] + 1, rows[3] - 1)   # avec le 4e rotor de la M4, sans modèle 3D
	for k in 3:
		from = back.size()
		_through_rotor(back, xs[k], rotors[3 + k].in, rotors[3 + k].out, false)
		_mark(back, from, BACKWARD, rows[3 + k], rows[3 + k])
	_add(back, _contact(ENTRY_FACE, _index(board_out.in)), true)
	_add(back, _contact(ENTRY_BOARD, _index(board_out.in)))
	for i in range(INPUT_WIRES.size() - 1, -1, -1):
		_add(back, _cad(INPUT_WIRES[i][0], INPUT_WIRES[i][1], INPUT_Z) + RETURN_OFFSET)
	_add(back, _cad(HARNESS_X, PANEL_BACK_Y, INPUT_Z) + RETURN_OFFSET)
	from = back.size()
	_through_panel(back, board_out.in, board_out.out, INPUT_Z, KEYS_Z, RETURN_OFFSET)
	_mark(back, from, BACKWARD, trace.size() - 1, trace.size() - 1, false)
	_panel_to_lamp(back, board_out.out)
	return [go, back]
