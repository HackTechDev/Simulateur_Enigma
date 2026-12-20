# Vue éclatée (F6) : les sous-ensembles s'écartent les uns des autres. Le survol d'un
# sous-ensemble le met en évidence et affiche son nom ; un clic ouvre sa fiche d'information
# et écarte ses pièces à leur tour (second niveau) ; le survol nomme alors chaque pièce.
# Un nouveau clic sur le même sous-ensemble le referme.
# Pendant la vue éclatée, la frappe est suspendue (les lampes ne sont plus à leur place).
extends Node

signal toggled(exploded: bool)

@export var machine_root: Node3D
@export var controller: Node
@export var camera: Camera3D
## Panneau des fiches (info_panel.gd), fourni par le HUD.
var info_panel: Control

const TIME := 0.9
const STAGGER := 0.03
## Second niveau : chaque pièce s'éloigne du centre de son sous-ensemble de
## SPREAD_BASE + SPREAD_GAIN × sa distance à ce centre.
const SPREAD_BASE := 0.015
const SPREAD_GAIN := 1.3
const SPREAD_TIME := 0.6

## Nom affiché, fiche, nœuds du modèle, déplacement (m, repère glTF : y en haut, z vers l'avant).
const PARTS := [
	["Couvercle", "lid", ["Lid Assembly"], Vector3(0, 0.22, -0.10)],
	["Enveloppe du boîtier", "case", ["Case Assembly"], Vector3(0, 0, -0.30)],
	["Réflecteur D", "reflector", ["Reflector Assembly"], Vector3(-0.14, 0.20, 0)],
	["Rotor gauche", "rotors", ["Rotor 1 Assembly"], Vector3(-0.06, 0.20, 0)],
	["Rotor du milieu", "rotors", ["Rotor 2 Assembly"], Vector3(0, 0.20, 0)],
	["Rotor droit", "rotors", ["Rotor 3 Assembly"], Vector3(0.06, 0.20, 0)],
	["Arbre des rotors", "frame", ["Frame Rolor Shaft"], Vector3(0, 0.13, 0)],
	["Supports des rotors", "frame", ["Frame Left Rotor Bearing Plate Assembly",
		"Frame Right Rotor Bearing Plate Assembly", "Frame Rotor Trident Assembly",
		"Frame Rotor to Case Bracket Left Assembly", "Frame Rotor to Case Bracket Right Assembly"],
		Vector3(0, 0.07, -0.05)],
	["Crantage des rotors", "frame", ["Frame Rotor Detent Hold Off Assembly"], Vector3(0, 0.03, -0.12)],
	["Boîte à piles", "battery-box", ["Battery Box Assembly"], Vector3(0.17, 0.04, -0.12)],
	["Interrupteur d'alimentation", "power-switch", ["Power Switch Panel Assembly"], Vector3(0.20, 0.13, 0.02)],
	["Tableau des lampes", "lamp-board", ["Lamp Board Assembly"], Vector3(0, 0.12, 0.05)],
	["Capot du clavier", "keyboard", ["Keyboard Top Cover Assembly"], Vector3(0, 0.08, 0.16)],
	["Touches et plaque de butée", "keyboard", ["Keyboard Key Stop-Guide Assembly"], Vector3(0, 0.035, 0.20)],
	["Contacts du clavier", "switch-board", ["Switch Board Micro Switch Mount Plate Assembly"], Vector3(0, 0.0, 0.12)],
	["Tableau de connexions", "patch-panel", ["Patch Panel Assembly"], Vector3(0, 0, 0.21)],
	["Basculeur", "rocker", ["Rocker Assembly"], Vector3(0, 0, 0)],
	["Base", "frame", ["Base Plate Assembly"], Vector3(0, 0, 0)],
]

var exploded := false
var _entries := []          # {label, sheet, roots: Array[Node3D], offset, meshes, local_aabbs}
var _base := {}             # racine -> position au repos
var _hover := -1
var _overlay: StandardMaterial3D
var _label: Label
var _banner: Label
var _box: Array[Node3D] = []
var _box_was_visible := true
var _focus := -1            # sous-ensemble dont les pièces sont écartées, ou -1
var _part_rest := {}        # MeshInstance3D -> position au repos
var _hover_part: MeshInstance3D


func _ready() -> void:
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_overlay.albedo_color = Color(1.0, 0.7, 0.3, 0.22)
	for n in machine_root.find_children("Box Assembly*", "Node3D", true, false):
		_box.append(n)

	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_label.visible = false
	layer.add_child(_label)
	_banner = Label.new()
	_banner.text = "Vue éclatée : survolez un sous-ensemble · clic : sa fiche et ses pièces · F6 pour revenir"
	_banner.add_theme_font_size_override("font_size", 18)
	_banner.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 6)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_top = 196
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.visible = false
	layer.add_child(_banner)
	_setup.call_deferred()   # après la mise en place des pivots (rotors, couvercle)


func _setup() -> void:
	for p in PARTS:
		var roots: Array[Node3D] = []
		for name in p[2]:
			var n := machine_root.find_child(name, true, false) as Node3D
			if n == null:
				push_warning("Vue éclatée : nœud introuvable « %s »" % name)
				continue
			while n.get_parent() != machine_root:
				n = n.get_parent()
			roots.append(n)
		var meshes: Array[MeshInstance3D] = []
		var local_aabbs: Array[AABB] = []
		for r in roots:
			var inv := r.global_transform.affine_inverse()
			var box := AABB()
			var first := true
			var list: Array = r.find_children("*", "MeshInstance3D", true, false)
			if r is MeshInstance3D:
				list.append(r)
			for mi: MeshInstance3D in list:
				if mi.owner == null:
					continue   # câbles, cavaliers… créés par le simulateur : pas des pièces CAO
				meshes.append(mi)
				var a: AABB = (inv * mi.global_transform) * mi.get_aabb()
				box = a if first else box.merge(a)
				first = false
			local_aabbs.append(box)
		_entries.append({"label": p[0], "sheet": p[1], "roots": roots, "offset": p[3],
			"meshes": meshes, "local_aabbs": local_aabbs})


func toggle() -> void:
	set_exploded(not exploded)


func set_exploded(on: bool, animate := true) -> void:
	if on == exploded:
		return
	exploded = on
	controller.release_key()
	controller.locked = on
	DetailLevels.reveal_inner(on)
	if on:
		controller.set_lid_closed(false, animate)
		_box_was_visible = _box[0].visible if _box else false
		for b in _box:
			b.visible = false
		for e in _entries:
			for r in e.roots:
				_base[r] = r.position
	else:
		_set_focus(-1, animate)
		for b in _box:
			b.visible = _box_was_visible
	var k := 0
	for e in _entries:
		for r: Node3D in e.roots:
			var target: Vector3 = _base[r] + (e.offset if on else Vector3.ZERO)
			if animate:
				var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
				tw.tween_interval(k * STAGGER if on else 0.0)
				tw.tween_property(r, "position", target, TIME)
			else:
				r.position = target
		k += 1
	if on:
		var cam_tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		cam_tw.set_parallel()
		cam_tw.tween_method(_camera_distance, camera.distance, maxf(camera.distance, 1.25), TIME)
		cam_tw.tween_property(camera, "target", Vector3(0, 0.13, 0), TIME)
	_banner.visible = on
	_set_hover(-1)
	toggled.emit(on)


func _camera_distance(d: float) -> void:
	camera.distance = d
	camera._apply()


func _unhandled_input(event: InputEvent) -> void:
	if not exploded:
		return
	if event is InputEventMouseMotion:
		if event.button_mask == 0:
			_set_hover(_pick(event.position))
			_hover_part = _pick_part(event.position)
			if _hover >= 0:
				_label.text = _entries[_hover].label
				if _hover_part:
					_label.text += " · " + _part_name(_hover_part)
			_label.position = event.position + Vector2(18, 10)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var i := _pick(event.position)
		if i >= 0:
			info_panel.show_sheet(_entries[i].sheet)
			info_panel.visible = true
			_set_focus(-1 if i == _focus else i, true)
			get_viewport().set_input_as_handled()


## Second niveau : écarte les pièces d'un sous-ensemble (et referme le précédent).
func _set_focus(i: int, animate: bool) -> void:
	if _focus >= 0:
		_spread(_focus, false, animate)
	_focus = i
	if i >= 0:
		_spread(i, true, animate)


func focused_label() -> String:
	return _entries[_focus].label if _focus >= 0 else ""


func _spread(i: int, on: bool, animate: bool) -> void:
	var parts: Array[MeshInstance3D] = _entries[i].meshes
	if parts.size() < 2:
		return
	var center := Vector3.ZERO
	var box := AABB()
	for k in parts.size():
		var a: AABB = parts[k].global_transform * parts[k].get_aabb()
		box = a if k == 0 else box.merge(a)
		center += a.get_center()
	center /= parts.size()
	# Les pièces empilées sur un axe (rotors) s'écartent à peine : l'écart est amplifié le long
	# des dimensions courtes du sous-ensemble, jusqu'à 3 fois.
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var gain := Vector3.ONE
	for ax in 3:
		gain[ax] = clampf(longest / maxf(box.size[ax], 1e-4), 1.0, 3.0)
	for mi in parts:
		var rest: Vector3 = _part_rest.get_or_add(mi, mi.position)
		var target := rest
		if on:
			var d: Vector3 = (mi.global_transform * mi.get_aabb().get_center()) - center
			var w := Vector3.ZERO if d.length() < 1e-5 else d.normalized() * (SPREAD_BASE + d.length() * SPREAD_GAIN)
			w *= gain
			target = rest + mi.get_parent().global_basis.inverse() * w
		if animate:
			var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(mi, "position", target, SPREAD_TIME)
		else:
			mi.position = target


## Pièce du sous-ensemble ouvert sous la souris (la plus petite boîte touchée), ou null.
func _pick_part(screen_pos: Vector2) -> MeshInstance3D:
	if _focus < 0:
		return null
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var best: MeshInstance3D = null
	var best_volume := INF
	for mi: MeshInstance3D in _entries[_focus].meshes:
		var box: AABB = mi.global_transform * mi.get_aabb()
		if box.intersects_ray(from, dir) != null and box.get_volume() < best_volume:
			best_volume = box.get_volume()
			best = mi
	return best


## Nom lisible d'une pièce CAO : sans suffixe de copie ni « Assembly ».
static func _part_name(mi: Node) -> String:
	var n := String(mi.name)
	var re := RegEx.create_from_string("(_\\d+)+$")
	n = re.sub(n, "")
	return n.replace(" Assembly", "").strip_edges()


## Sous-ensemble sous la souris : parmi les boîtes englobantes touchées par le rayon,
## la plus petite (un rotor plutôt que la base qui l'entoure), ou -1.
func _pick(screen_pos: Vector2) -> int:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var best := -1
	var best_volume := INF
	for i in _entries.size():
		var e: Dictionary = _entries[i]
		for j in e.roots.size():
			var box: AABB = e.roots[j].global_transform * e.local_aabbs[j]
			if box.intersects_ray(from, dir) != null and box.get_volume() < best_volume:
				best_volume = box.get_volume()
				best = i
	return best


func _set_hover(i: int) -> void:
	if i == _hover:
		return
	if _hover >= 0:
		for mi: MeshInstance3D in _entries[_hover].meshes:
			mi.material_overlay = null
	_hover = i
	_label.visible = i >= 0
	if i >= 0:
		_label.text = _entries[i].label
		for mi: MeshInstance3D in _entries[i].meshes:
			mi.material_overlay = _overlay


func hovered_label() -> String:
	return _entries[_hover].label if _hover >= 0 else ""
