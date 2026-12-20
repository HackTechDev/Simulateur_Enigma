# Rotors manipulés à la main, couvercle ouvert :
#  - Glisser un rotor le long de l'arbre : le couvercle se relève, l'arbre sort, le rotor suit
#    la souris ; lâché sur un autre emplacement, il prend sa place et l'autre rotor la sienne.
#    Chaque rotor garde sa bague et la lettre de sa fenêtre.
#  - Double-clic sur un rotor : il sort de la machine et vient devant la caméra. La molette
#    tourne sa bague à lettres sur le corps du rotor (Ringstellung) : on voit l'encoche, portée
#    par la bague, se déplacer par rapport au câblage. Double-clic ou Échap : il reprend sa place.
# Tant qu'un rotor est sorti, la frappe est impossible.
extends Node

@export var controller: Node
@export var camera: Camera3D
@export var machine_root: Node3D

## Où le rotor sorti est présenté (repère glTF, m) : devant le couvercle, au-dessus des lampes.
const SHOW_POINT := Vector3(0.0, 0.20, 0.09)
## Étape intermédiaire de la sortie : on soulève avant d'avancer, pour dégager le bâti.
const LIFT_OUT := Vector3(0.0, 0.085, 0.02)
const OUT_TIME := 0.8
const DRAG_LIFT := 0.012       # le rotor glissé se soulève un peu de son emplacement
const SHAFT_OUT := 0.12        # l'arbre glisse vers la droite le temps de l'échange
const MOVE_TIME := 0.3
const DRAG_THRESHOLD := 8.0
const CAMERA_DISTANCE := 0.32

var _shaft: Node3D
var _shaft_rest := Vector3.ZERO
var _ring_bodies: Array[StaticBody3D] = []
var _press_slot := -1
var _press_pos := Vector2.ZERO
var _dragging := false
var _drag_model := -1
var _inspected := -1           # modèle sorti (molette n° 1, 2 ou 3), ou -1
var _moving := false
var _camera_saved := {}


func _ready() -> void:
	controller.rotor_handling = self
	_setup.call_deferred()   # après la mise en place des rotors par le contrôleur


func _setup() -> void:
	_shaft = machine_root.find_child("Frame Rolor Shaft", true, false) as Node3D
	if _shaft:
		_shaft_rest = _shaft.position
	for m in 3:
		# Zone de la molette du rotor sorti : elle suit son support. Inactive tant qu'il est en place.
		var body := StaticBody3D.new()
		body.set_meta("kind", "rotor_ring")
		body.set_meta("model", m)
		body.collision_layer = 0
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.052
		cyl.height = 0.032
		shape.shape = cyl
		shape.rotation.z = PI / 2
		body.add_child(shape)
		controller.rotor_carriers[m].add_child(body)
		body.global_position = controller.model_center(m)
		_ring_bodies.append(body)


## Vrai si un rotor est sorti, en cours de déplacement ou tenu à la souris.
func busy() -> bool:
	return _inspected >= 0 or _dragging or _moving


func inspected_slot() -> int:
	return controller.slot_model.find(_inspected) if _inspected >= 0 else -1


## Appui sur un rotor (appelé par le contrôleur). Renvoie vrai pour suivre un glisser.
func press(slot: int, screen_pos: Vector2, double_click: bool) -> bool:
	if _moving:
		return false
	if double_click:
		_press_slot = -1
		var model: int = controller.slot_model[slot]
		if _inspected == model:
			put_back()
		elif _inspected < 0:
			take_out(slot)
		return false
	if _inspected >= 0:
		return false
	_press_slot = slot
	_press_pos = screen_pos
	return true


func drag_motion(screen_pos: Vector2) -> void:
	if _press_slot < 0:
		return
	if not _dragging:
		if screen_pos.distance_to(_press_pos) < DRAG_THRESHOLD:
			return
		if controller.is_lid_closed():
			controller.show_hint("Ouvrez d'abord le couvercle (F5) pour changer l'ordre des rotors.", 3.0)
			_press_slot = -1
			return
		_dragging = true
		_drag_model = controller.slot_model[_press_slot]
		controller.release_key()
		controller.set_lid_raised(true)
		_slide_shaft(true)
		controller.show_hint("Lâchez le rotor sur un autre emplacement pour l'échanger.")
		controller._sound("detent")
	var x := _axis_x(screen_pos)
	var lo: float = controller.slot_x[0] - 0.02
	var hi: float = controller.slot_x[2] + 0.02
	var carrier: Node3D = controller.rotor_carriers[_drag_model]
	carrier.position = Vector3(clampf(x, lo, hi) - controller._model_home[_drag_model], DRAG_LIFT, 0)


func drag_release(screen_pos: Vector2) -> void:
	if _dragging:
		drag_motion(screen_pos)   # le rotor se pose là où la souris le lâche
	var src := _press_slot
	_press_slot = -1
	if not _dragging:
		return
	_dragging = false
	var carrier: Node3D = controller.rotor_carriers[_drag_model]
	var x: float = carrier.position.x + controller._model_home[_drag_model]
	var target := 0
	for s in 3:
		if absf(x - controller.slot_x[s]) < absf(x - controller.slot_x[target]):
			target = s
	if target != src:
		var other: int = controller.slot_model[target]
		controller.swap_slots(src, target)
		controller.show_hint("Rotors échangés : %s à gauche, %s au milieu, %s à droite." % Array(
			controller.enigma.rotor_names), 3.0)
		_move_carrier(other)
	else:
		controller.show_hint("", 0.0)
	_move_carrier(_drag_model)
	controller._sound("detent")
	_moving = true
	await get_tree().create_timer(MOVE_TIME).timeout
	_slide_shaft(false)
	await get_tree().create_timer(MOVE_TIME).timeout
	controller.set_lid_raised(false)
	_moving = false


## Sort le rotor d'un emplacement et le présente devant la caméra.
func take_out(slot: int) -> void:
	if controller.is_lid_closed():
		controller.show_hint("Ouvrez d'abord le couvercle (F5) pour sortir un rotor.", 3.0)
		return
	controller.release_key()
	var model: int = controller.slot_model[slot]
	_inspected = model
	_moving = true
	controller.set_lid_raised(true)
	_camera_saved = {"target": camera.target, "distance": camera.distance}
	var carrier: Node3D = controller.rotor_carriers[model]
	var rest: Vector3 = controller.carrier_rest(model)
	var shown: Vector3 = rest + SHOW_POINT - controller.model_center(model)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(carrier, "position", rest + LIFT_OUT, OUT_TIME * 0.45)
	tw.tween_property(carrier, "position", shown, OUT_TIME * 0.55)
	_tween_camera(SHOW_POINT, CAMERA_DISTANCE)
	controller._sound("key_up")
	await tw.finished
	_ring_bodies[model].collision_layer = 1
	_moving = false
	_show_ring_hint()


## Remet le rotor sorti à sa place.
func put_back() -> void:
	if _inspected < 0 or _moving:
		return
	var model := _inspected
	_ring_bodies[model].collision_layer = 0
	_moving = true
	var carrier: Node3D = controller.rotor_carriers[model]
	var rest: Vector3 = controller.carrier_rest(model)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(carrier, "position", rest + LIFT_OUT, OUT_TIME * 0.55)
	tw.tween_property(carrier, "position", rest, OUT_TIME * 0.45)
	if not _camera_saved.is_empty():
		_tween_camera(_camera_saved.target, _camera_saved.distance)
	controller.show_hint("")
	await tw.finished
	controller._sound("detent")
	controller.set_lid_raised(false)
	_inspected = -1
	_moving = false


## Molette sur le rotor sorti : la bague tourne d'un cran sur le corps. La lettre de la
## fenêtre tourne avec la bague, le câblage ne bouge pas (position - bague constante).
func turn_ring(delta: int) -> void:
	var slot := inspected_slot()
	if slot < 0 or _moving:
		return
	var rings: String = controller.enigma.get_rings()
	var pos: String = controller.enigma.get_positions()
	var r := String.chr(65 + posmod(rings.unicode_at(slot) - 65 + delta, 26))
	var p := String.chr(65 + posmod(pos.unicode_at(slot) - 65 + delta, 26))
	controller.apply_settings({
		"rings": rings.left(slot) + r + rings.substr(slot + 1),
		"positions": pos.left(slot) + p + pos.substr(slot + 1),
	})
	controller._sound("detent")
	_show_ring_hint()


func _show_ring_hint() -> void:
	var slot := inspected_slot()
	if slot < 0:
		return
	var e: EnigmaMachine = controller.enigma
	var ring := e.get_rings().unicode_at(slot) - 64
	var notches := PackedStringArray()
	for ch in EnigmaMachine.ROTORS[e.rotor_names[slot]].notches:
		notches.append(ch)
	controller.show_hint(("Rotor %s (%s) · bague %02d (%s) · encoche : %s · fenêtre : %s\n"
		+ "Molette : tourner la bague · double-clic ou Échap : remettre le rotor en place") % [
		e.rotor_names[slot], ["gauche", "milieu", "droite"][slot], ring, String.chr(64 + ring),
		" et ".join(notches), e.get_positions()[slot]])


func _move_carrier(model: int) -> void:
	var carrier: Node3D = controller.rotor_carriers[model]
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(carrier, "position", controller.carrier_rest(model), MOVE_TIME)


func _slide_shaft(out: bool) -> void:
	if _shaft == null:
		return
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_shaft, "position", _shaft_rest + (Vector3(SHAFT_OUT, 0, 0) if out else Vector3.ZERO), MOVE_TIME)


## Abscisse, sur l'axe des rotors, du point visé par la souris.
func _axis_x(screen_pos: Vector2) -> float:
	var plane := Plane(Vector3(0, 0, 1), controller.ROTOR_AXIS_Z)
	var hit = plane.intersects_ray(camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
	return hit.x if hit != null else 0.0


func _tween_camera(target: Vector3, distance: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_parallel()
	tw.tween_property(camera, "target", target, OUT_TIME)
	tw.tween_method(func(d: float): camera.distance = d; camera._apply(), camera.distance, distance, OUT_TIME)
