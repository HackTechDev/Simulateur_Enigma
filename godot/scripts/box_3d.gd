# Coffret en bois animé (F10) : le couvercle bascule vers l'arrière, retenu par ses deux
# compas articulés, puis la porte avant se rabat et dégage le tableau de connexions.
# Les câbles du tableau se branchent alors un par un (plugboard_3d.gd).
# La fermeture fait l'inverse, après avoir refermé le volet des rotors et le couvercle de
# la machine.
# Au lancement interactif, le coffret s'ouvre de lui-même (voir main.gd).
#
# La CAO enregistre le coffret ouvert. Les charnières viennent de la géométrie : le bord du
# couvercle vient se poser sur le haut des côtés, son arrière à l'aplomb du fond ; la porte
# se relève d'un quart de tour au-dessus de la traverse avant.
extends Node

signal opened_changed(open: bool)

@export var controller: Node
@export var machine_root: Node3D

## Charnière du couvercle du coffret (repère glTF : y, z en m) et angle de fermeture.
const LID_HINGE := Vector3(0.0, 0.0900, -0.1572)
const LID_CLOSED := 105.6   # degrés
const LID_TIME := 1.3
## Charnière de la porte avant : elle se relève de 90°.
const DOOR_HINGE := Vector3(0.0, -0.0028, 0.1786)
const DOOR_CLOSED := -90.0
const DOOR_TIME := 0.7
## Compas (dans le plan y, z) : pivot du petit bras sur le coffret, articulation des deux
## bras, pivot du grand bras sur le couvercle (couvercle ouvert).
const STAY_S := Vector2(0.0771, -0.0856)
const STAY_J := Vector2(0.1127, -0.1230)
const STAY_L := Vector2(0.1815, -0.1955)

var is_open := true
var _busy := false
var _lid_pivot: Node3D
var _door_pivot: Node3D
var _short_pivots: Array[Node3D] = []
var _long_pivots: Array[Node3D] = []
var _lid_angle := 0.0        # degrés de fermeture (0 : ouvert)
var _joint := STAY_J


func _ready() -> void:
	var box := machine_root.find_child("Box Assembly", true, false) as Node3D
	if box == null:
		return
	var lid := box.find_child("Box Lid Assembly*", false, false) as Node3D
	var door := box.find_child("Box Front Door Assembly", false, false) as Node3D
	if lid == null or door == null:
		return   # modèle construit sans le coffret détaillé (voir tools/build_models.sh)
	BoxNotice.add(lid as MeshInstance3D)
	_lid_pivot = _pivot(box, "Box Lid Pivot", LID_HINGE, [lid])
	_door_pivot = _pivot(box, "Box Door Pivot", DOOR_HINGE, [door])
	for n in box.get_children():
		var name := String(n.name)
		if name.begins_with("Box Lid Stay Short Link"):
			var x: float = controller.subtree_aabb(n).get_center().x
			_short_pivots.append(_pivot(box, name + " Pivot", Vector3(x, STAY_S.x, STAY_S.y), [n]))
		elif name.begins_with("Box Lid Stay Long Link"):
			var x: float = controller.subtree_aabb(n).get_center().x
			_long_pivots.append(_pivot(box, name + " Pivot", Vector3(x, STAY_L.x, STAY_L.y), [n]))


func _pivot(parent: Node3D, name: String, at: Vector3, parts: Array) -> Node3D:
	var p := Node3D.new()
	p.name = name
	parent.add_child(p)
	p.global_position = at
	for n in parts:
		n.reparent(p)
	return p


func toggle() -> void:
	set_open(not is_open)


func busy() -> bool:
	return _busy


## Ouvre ou ferme le coffret. À la fermeture, le couvercle de la machine se ferme d'abord.
func set_open(open: bool, animate := true) -> void:
	if _lid_pivot == null or _busy or (open == is_open and animate):
		return
	is_open = open
	if not animate:
		if not open:   # la machine se range couvercle et volet fermés
			controller.set_rotor_cover_closed(true, false)
			controller.set_lid_closed(true, false)
		_set_lid(0.0 if open else LID_CLOSED)
		_door_pivot.rotation.x = 0.0 if open else deg_to_rad(DOOR_CLOSED)
		controller.box_closed = not open
		controller.door_closed = not open
		if open:
			controller.plugboard.deploy(false)
		else:
			controller.plugboard.stow(false)
		opened_changed.emit(open)
		return
	_busy = true
	if open:
		controller.show_hint("")
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_method(_set_lid, _lid_angle, 0.0, LID_TIME)
		await tw.finished
		controller.box_closed = false
		controller._sound("key_up")
		tw = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(_door_pivot, "rotation:x", 0.0, DOOR_TIME)
		await tw.finished
		controller.door_closed = false
		controller._sound("lid")
		controller.plugboard.deploy()   # les câbles se branchent un par un, sans bloquer
	else:
		controller.release_key()
		controller.box_closed = true
		controller.door_closed = true
		await controller.plugboard.stow()   # branchés, les câbles traverseraient la porte
		# Le volet des rotors, monté sur le couvercle de la machine, se ferme d'abord : ouvert,
		# il dépasserait du coffret.
		if not controller.is_rotor_cover_closed():
			controller.set_rotor_cover_closed(true)
			await get_tree().create_timer(controller.COVER_TIME + 0.1).timeout
		if not controller.is_lid_closed():
			controller.set_lid_closed(true)
			await get_tree().create_timer(controller.LID_TIME + 0.1).timeout
		var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_door_pivot, "rotation:x", deg_to_rad(DOOR_CLOSED), DOOR_TIME)
		await tw.finished
		controller._sound("detent")
		tw = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_method(_set_lid, _lid_angle, LID_CLOSED, LID_TIME)
		await tw.finished
		controller._sound("lid")
		controller.show_hint("Coffret fermé : F10 pour l'ouvrir.")
	_busy = false
	opened_changed.emit(open)


## Pose le couvercle du coffret et les deux compas pour un angle de fermeture (degrés).
func _set_lid(deg: float) -> void:
	_lid_angle = deg
	var a := deg_to_rad(deg)
	_lid_pivot.rotation.x = a
	# Pivot du grand bras, entraîné par le couvercle.
	var h := Vector2(LID_HINGE.y, LID_HINGE.z)
	var l := h + (STAY_L - h).rotated(a)
	var j := _solve_joint(l)
	_joint = j
	var s_angle := (j - STAY_S).angle() - (STAY_J - STAY_S).angle()
	var l_angle := (j - l).angle() - (STAY_J - STAY_L).angle()
	for p in _short_pivots:
		p.rotation.x = s_angle
	for p in _long_pivots:
		p.position = Vector3(p.position.x, l.x, l.y)
		p.rotation.x = l_angle


## Articulation des deux bras : à la longueur de chacun de ses deux pivots, du côté le plus
## proche de la position précédente. Couvercle presque fermé, les bras se replient dans le
## coffret au-delà de ce que permet leur longueur : on les garde alignés.
func _solve_joint(l: Vector2) -> Vector2:
	var ls := (STAY_J - STAY_S).length()
	var ll := (STAY_J - STAY_L).length()
	var d := (l - STAY_S).length()
	var u := (l - STAY_S) / d
	if d >= ls + ll:
		return STAY_S + u * ls
	if d <= absf(ll - ls):
		return STAY_S - u * ls
	var along := (ls * ls - ll * ll + d * d) / (2.0 * d)
	var h := sqrt(maxf(ls * ls - along * along, 0.0))
	var base := STAY_S + u * along
	var perp := Vector2(-u.y, u.x)
	var j1 := base + perp * h
	var j2 := base - perp * h
	return j1 if j1.distance_to(_joint) <= j2.distance_to(_joint) else j2
