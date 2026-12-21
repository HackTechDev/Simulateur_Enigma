# Tableau de connexions en 3D : douilles cliquables, fiches et câbles.
#
#  - 1er clic sur une douille libre : elle est sélectionnée (repère lumineux).
#  - 2e clic sur une autre douille libre : un câble relie les deux lettres.
#  - Clic sur une douille déjà câblée : le câble est retiré.
#  - Glisser depuis une douille libre jusqu'à une autre : un câble les relie ; le câble suit
#    la souris pendant le geste. Glisser une fiche branchée : elle se débranche et se rebranche
#    là où on la lâche (dans le vide : le câble est retiré).
# Les douilles suivent la disposition du clavier : rangées QWERTZUIO / ASDFGHJK / PYXCVBNML.
# Le modèle de fiche vient de la CAO (« Patch Panel Plug Assembly », branchée sur Q à l'origine).
#
# Coffret fermé, les câbles sont rangés (`stow`) : ils traverseraient la porte avant. Une fois la
# porte rabattue, ils se branchent un par un (`deploy`), dans l'ordre des fiches de la machine ;
# une touche ou un clic termine le branchement. Ce n'est qu'un affichage : le chiffrement utilise
# les fiches réglées dès le départ. Avec `animate_changes`, un changement de fiches se voit aussi :
# les câbles retirés se débranchent, puis les nouveaux se branchent ; les câbles communs restent.
extends Node

## Branchement animé : `index` est la paire en cours, égal à pairs.size() quand tout est branché ;
## `pairs` est vide quand les câbles sont rangés.
signal plugging_changed(pairs: PackedStringArray, index: int)

@export var machine_root: Node3D
@export var controller: Node

const ROWS := ["QWERTZUIO", "ASDFGHJK", "PYXCVBNML"]
const MAX_CABLES := 13
const CABLE_RADIUS := 0.0022
## Dessus en bois de la porte avant rabattue (repère du tableau, identique au repère glTF
## au repos), mesuré sur la CAO : 4 mm. Le câble ne descend pas plus bas.
const FLOOR_Y := 0.004
const CABLE_COLOR := Color(0.11, 0.09, 0.08)
const SELECT_COLOR := Color(1.0, 0.75, 0.3)

var _panel_box: AABB
var _panel: Node3D                 # les câbles lui sont rattachés (ils suivent la vue éclatée)
var _sockets := {}            # lettre -> centre de la douille (repère de machine_root)
var _plug_template: MeshInstance3D
var _plug_origin := Vector3.ZERO   # centre de la douille où la fiche CAO est branchée
var _plug_tail_z := 0.0            # arrière de la fiche (départ du câble), en z
var _cables := {}             # paire triée « AB » -> Node3D
var _selected := ""
var _marker: MeshInstance3D
var _cable_material: StandardMaterial3D
# Glisser en cours : douille de départ, extrémité fixe, câble déplacé et câble provisoire.
var _press_letter := ""
var _press_pos := Vector2.ZERO
var _dragging := false
var _drag_anchor := ""
var _drag_pair := ""
var _drag_node: Node3D
const DRAG_THRESHOLD := 8.0
# Branchement animé : la fiche arrive de l'avant.
const PLUG_FROM := Vector3(0, 0, 0.03)
const PLUG_TIME := 0.25
const PLUG_PAUSE := 0.10
const UNPLUG_TIME := 0.15
const UNPLUG_STEP := 0.06
const CHANGE_DELAY := 0.6              # le temps que la caméra arrive devant le tableau
## Vrai le temps d'un apply_settings dont le changement de fiches doit être animé.
var animate_changes := false
var interrupted := false               # dernier branchement terminé par une touche ou un clic
var _stowed := false
var _active := false                   # branchement en cours
var _plugging := PackedStringArray()   # ses paires, celles qui restent d'abord
var _target_plugs := ""                # les fiches qu'il doit donner
var _leaving: Array[Node3D] = []       # câbles retirés, en train de se débrancher
var _moves: Array[Tween] = []
var _plug_run := 0                     # change à chaque branchement ou rangement


func _ready() -> void:
	var panel := machine_root.find_child("Patch Panel Assembly", true, false) as Node3D
	assert(panel != null, "Tableau de connexions introuvable (relancer tools/build_models.sh)")
	_panel = panel
	_panel_box = controller.subtree_aabb(panel)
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


# --- Branchement animé -----------------------------------------------------------

## Milieu du bord droit du tableau (repère global) : la liste des fiches s'affiche à côté.
func right_edge() -> Vector3:
	return Vector3(_panel_box.end.x, _panel_box.get_center().y, _panel_box.end.z)


func is_plugging() -> bool:
	return _active


## Une touche ou un clic gauche termine le branchement ; l'événement garde son effet normal.
func _input(event: InputEvent) -> void:
	if not _active:
		return
	if ((event is InputEventKey and event.pressed and not event.echo)
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
		interrupted = true
		finish_plugging()


## Range les câbles avant de fermer la porte du coffret.
func stow(animate := true) -> void:
	finish_plugging()
	_plug_run += 1
	var run := _plug_run
	_stowed = true
	plugging_changed.emit(PackedStringArray(), 0)   # la liste des fiches s'efface
	_selected = ""
	_marker.visible = false
	if animate and not await _unplug(_cables.values(), run):
		return
	_settle_cables()


## Débranche des câbles à la suite ; faux si un autre mouvement a pris la place.
func _unplug(cables: Array, run: int) -> bool:
	for cable: Node3D in cables:
		if not is_instance_valid(cable):
			continue
		var tw := cable.create_tween()
		_moves.append(tw)
		tw.tween_property(cable, "position", PLUG_FROM, UNPLUG_TIME)
		tw.tween_callback(cable.hide)
		_sound("plug_out")
		await get_tree().create_timer(UNPLUG_STEP).timeout
		if run != _plug_run:
			return false
	if not cables.is_empty():
		await get_tree().create_timer(UNPLUG_TIME).timeout
	return run == _plug_run


## Branche les câbles un par un, porte ouverte.
func deploy(animate := true) -> void:
	finish_plugging()
	_stowed = false
	if not animate or _cables.is_empty():
		_plug_run += 1
		_settle_cables()
		return
	_start(PackedStringArray(), controller.enigma.get_plugboard().split(" ", false), 0.0)


## Rebranche devant l'utilisateur tous les câbles déjà en place (didacticiel).
func replay() -> void:
	if _stowed or _cables.is_empty():
		return
	finish_plugging()
	for p in _cables:
		_cables[p].visible = false
	_start(PackedStringArray(), controller.enigma.get_plugboard().split(" ", false), CHANGE_DELAY)


## Débranche les câbles de `_leaving`, puis branche `entering` un par un ; `kept` ne bouge pas.
func _start(kept: PackedStringArray, entering: PackedStringArray, delay: float) -> void:
	_plug_run += 1
	var run := _plug_run
	_active = true
	interrupted = false
	_target_plugs = controller.enigma.get_plugboard()
	_plugging = kept + entering
	var pairs := _plugging
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
		if run != _plug_run:
			return
	if not await _unplug(_leaving, run):
		return
	for i in range(kept.size(), pairs.size()):
		plugging_changed.emit(pairs, i)
		var cable: Node3D = _cables[pairs[i]]
		cable.position = PLUG_FROM
		cable.visible = true
		var tw := cable.create_tween()
		_moves.append(tw)
		tw.tween_property(cable, "position", Vector3.ZERO, PLUG_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		await get_tree().create_timer(PLUG_TIME).timeout
		if run != _plug_run:
			return
		_sound("plug_in")
		await get_tree().create_timer(PLUG_PAUSE).timeout
		if run != _plug_run:
			return
	finish_plugging()


## Termine tout de suite le branchement en cours.
func finish_plugging() -> void:
	if not _active:
		return
	_active = false
	_plug_run += 1
	for cable in _leaving:
		cable.queue_free()
	_leaving.clear()
	var pairs := _plugging
	_plugging = PackedStringArray()
	_settle_cables()
	plugging_changed.emit(pairs, pairs.size())


## Tous les câbles à leur place définitive : branchés, ou cachés si le coffret est fermé.
func _settle_cables() -> void:
	for tw in _moves:
		tw.kill()
	_moves.clear()
	for p in _cables:
		var cable: Node3D = _cables[p]
		cable.position = Vector3.ZERO
		cable.visible = not _stowed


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

## Appui sur une douille (appelé par le contrôleur) : le geste devient un clic ou un glisser.
## Renvoie vrai pour recevoir la suite du geste (drag_motion, drag_release).
func press(letter: String, screen_pos: Vector2) -> bool:
	_press_letter = letter
	_press_pos = screen_pos
	_dragging = false
	return true


func drag_motion(screen_pos: Vector2) -> void:
	if _press_letter == "":
		return
	if not _dragging:
		if screen_pos.distance_to(_press_pos) < DRAG_THRESHOLD:
			return
		_begin_drag()
		if not _dragging:
			return
	_update_drag(screen_pos)


func drag_release(screen_pos: Vector2) -> void:
	var start := _press_letter
	_press_letter = ""
	if start == "":
		return
	if not _dragging:
		socket_clicked(start)
		return
	_dragging = false
	if _drag_node:
		_drag_node.queue_free()
		_drag_node = null
	var target: String = controller.socket_at(screen_pos)
	var pairs := _pairs_without(_drag_pair)
	var free := target != "" and target != _drag_anchor and _pair_of(target) in ["", _drag_pair]
	if free:
		pairs.append(_sorted_pair(_drag_anchor, target))
		_sound("plug_in")
	elif _drag_pair != "" and target == "":
		_sound("plug_out")   # fiche lâchée dans le vide : le câble est retiré
	else:
		pairs = _pairs_without("")   # geste annulé
		if _drag_pair != "":
			_cables[_drag_pair].visible = not _stowed
	_drag_pair = ""
	_commit(pairs)


## Début du glisser : une fiche branchée se débranche, sinon un nouveau câble part de la douille.
func _begin_drag() -> void:
	_selected = ""
	_marker.visible = false
	_drag_pair = _pair_of(_press_letter)
	if _drag_pair != "":
		_drag_anchor = _drag_pair.replace(_press_letter, "")
		_cables[_drag_pair].visible = false
		_sound("plug_out")
	else:
		if _cables.size() >= MAX_CABLES:
			return
		_drag_anchor = _press_letter
	_dragging = true
	_drag_node = Node3D.new()
	_drag_node.name = "Cable en cours"
	_panel.add_child(_drag_node)


## Le câble provisoire va de la fiche fixe à une fiche tenue sous la souris, devant le tableau.
func _update_drag(screen_pos: Vector2) -> void:
	for c in _drag_node.get_children():
		c.queue_free()
	var cam: Camera3D = controller.camera
	var plane := Plane(Vector3(0, 0, 1), _plug_tail_z + 0.02)
	var hit = plane.intersects_ray(cam.project_ray_origin(screen_pos), cam.project_ray_normal(screen_pos))
	if hit == null:
		return
	var local: Vector3 = _panel.to_local(hit)
	var anchor_tail := _plug_tail(_drag_anchor)
	var plug := MeshInstance3D.new()
	plug.mesh = _plug_template.mesh
	plug.position = _plug_template.position + Vector3(local.x - _plug_origin.x, local.y - _plug_origin.y, 0.02)
	_drag_node.add_child(plug)
	var fixed := MeshInstance3D.new()
	fixed.mesh = _plug_template.mesh
	fixed.position = _plug_template.position + _socket_offset(_drag_anchor)
	_drag_node.add_child(fixed)
	var tail := _plug_template.get_aabb().get_center() + Vector3(local.x - _plug_origin.x, local.y - _plug_origin.y, 0)
	var cable := MeshInstance3D.new()
	cable.mesh = _tube(_cable_path(anchor_tail, Vector3(tail.x, tail.y, _plug_tail_z + 0.016)), CABLE_RADIUS)
	cable.material_override = _cable_material
	_drag_node.add_child(cable)


func _socket_offset(letter: String) -> Vector3:
	var offset: Vector3 = _sockets[letter] - _plug_origin
	offset.z = 0.0   # toutes les douilles sont dans le plan du panneau
	return offset


## Départ du câble à l'arrière de la fiche branchée sur une douille.
func _plug_tail(letter: String) -> Vector3:
	var tail := _plug_template.get_aabb().get_center() + _socket_offset(letter)
	return Vector3(tail.x, tail.y, _plug_tail_z - 0.004)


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
	if _active and plugs != _target_plugs:
		finish_plugging()   # les fiches ont changé pendant le branchement
	var animate := animate_changes and not _stowed
	var kept := PackedStringArray()
	var entering := PackedStringArray()
	for p in _cables.keys():
		if not wanted.has(p):
			if animate:
				_leaving.append(_cables[p])
			else:
				_cables[p].queue_free()
			_cables.erase(p)
	for p: String in wanted:
		if _cables.has(p):
			kept.append(p)
		else:
			_cables[p] = _make_cable(p[0], p[1])
			_cables[p].visible = not _stowed and not animate
			entering.append(p)
	if animate and not (entering.is_empty() and _leaving.is_empty()):
		_start(kept, entering, CHANGE_DELAY)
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
		plug.position = _plug_template.position + _socket_offset(letter)
		root.add_child(plug)
		ends.append(_plug_tail(letter))
	var cable := MeshInstance3D.new()
	cable.mesh = _tube(_cable_path(ends[0], ends[1]), CABLE_RADIUS)
	cable.material_override = _cable_material
	root.add_child(cable)
	return root


## Tracé d'un câble branché, d'une fiche à l'autre (fil du trajet du courant).
func cable_points(a: String, b: String) -> PackedVector3Array:
	return _cable_path(_plug_tail(a), _plug_tail(b))


## Courbe du câble : sort de chaque fiche vers l'avant puis pend sous le tableau. Elle ne
## descend pas sous le dessus de la porte avant rabattue (FLOOR_Y) : un câble long, ou
## branché en bas du tableau, repose dessus au lieu de la traverser.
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
		var p := u * u * u * p0 + 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t * p3
		p.y = maxf(p.y, FLOOR_Y + CABLE_RADIUS)
		pts.append(p)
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
