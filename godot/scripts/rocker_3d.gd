# Basculeur et cliquets (piste 54) : à chaque touche, le basculeur pivote et ses trois cliquets
# montent d'un cran. Un cliquet engagé pousse une dent de la roue à rochet de son rotor ; au
# relâchement, il redescend en glissant sur le dos de la dent suivante.
#
# Chaque cliquet est à cheval sur la roue de son rotor et sur la bague du rotor voisin, à droite :
# la bague le tient écarté, sauf quand son encoche passe devant lui. Le cliquet de droite n'a pas
# de voisin et travaille toujours. Au double pas, c'est le cliquet de gauche, dans l'encoche du
# rotor du milieu, qui entraîne aussi celui-ci : celui du milieu reste écarté.
#
# Suivent aussi le mouvement : les deux ressorts de rappel du basculeur, et les bras de crantage,
# dont le galet passe d'un creux à l'autre de la molette quand le rotor tourne.
#
# Cotes relevées sur la CAO (repère glTF, en m, plan y, z). La pointe d'un cliquet au repos est
# juste sous une dent, les rotors étant alignés par machine_controller.gd (piste 50).
class_name Rocker3D
extends Node

const PIVOT := Vector2(0.029, -0.018)        # axe du basculeur
const SHAFT := Vector2(0.029, -0.1155)       # axe des cliquets, au bout du basculeur
const TIP_RADIUS := 0.0334                   # pointe au creux de la dent, depuis l'axe des rotors
const TIP_ANGLE := deg_to_rad(92.2)          # mesuré du haut vers l'arrière
const CREST_RADIUS := 0.0363                 # sommet des dents
const HELD_RADIUS := 0.0377                  # pointe posée sur la bague du voisin
const STEP := TAU / 26.0
const FALL_SPEED := 0.15                     # m/s : rappel par le ressort
const RETURN_TIME := 0.12
const PAWLS := ["Rocker Ratchet Driver Assembly_003", "Rocker Ratchet Driver Assembly_002",
	"Rocker Ratchet Driver Assembly"]        # gauche, milieu, droite

## Ressorts de rappel : fixés en haut, accrochés au basculeur en bas (y, z).
const SPRING_TOP := Vector2(0.0876, 0.0631)
const SPRING_HOOK := Vector2(0.0282, 0.0631)
const SPRINGS := ["Keyboard Rocker Spring", "Keyboard Rocker Spring_001*"]
## Crantage : axe des bras, centre des galets, profondeur des creux de la molette, et ressorts
## (point fixe, longueur, bras de levier).
const DETENT_AXIS := Vector2(0.0415, -0.1305)
const DETENT_ROLLER := Vector2(0.0888, -0.1213)
const DETENT_DEPTH := 0.0031
const DETENT_SPRING := Vector2(0.0159, -0.1021)
const DETENT_SPRING_LENGTH := 0.0189
const DETENT_ARMS := ["Frame Detent Arm Assembly_003", "Frame Detent Arm Assembly_002",
	"Frame Detent Arm Assembly"]
const DETENT_SPRINGS := ["Frame Rotor Detent Spring", "Frame Rotor Detent Spring_002",
	"Frame Rotor Detent Spring_003"]

var controller: Node
var stroke := 0.0                            # course : 0 au repos, 1 en haut
var engaged := [false, false, true]          # cliquets qui ne sont pas tenus par une bague
var _axis := Vector2.ZERO                    # axe des rotors
var _length := 0.0                           # du cliquet, de son axe à sa pointe
var _rest_angle := 0.0
var _pivot: Node3D
var _pawls: Array[Node3D] = []
var _radius := [TIP_RADIUS, TIP_RADIUS, TIP_RADIUS]
var _angle := [TIP_ANGLE, TIP_ANGLE, TIP_ANGLE]
var _rising := false
var _springs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _arm_springs: Array[Node3D] = []
var _tween: Tween


func setup(machine_root: Node3D) -> void:
	var assembly := machine_root.find_child("Rocker Assembly", true, false) as Node3D
	if assembly == null:
		return
	for n in PAWLS:
		if assembly.find_child(n, true, false) == null:
			return   # modèle construit sans le basculeur détaillé
	_axis = Vector2(controller.ROTOR_AXIS_Y, controller.ROTOR_AXIS_Z)
	var parts := assembly.get_children()
	_pivot = _add_pivot(assembly, "Rocker Pivot", PIVOT)
	for n in parts:
		n.reparent(_pivot)
	for n in PAWLS:
		var p := _add_pivot(_pivot, n + " Pivot", SHAFT)
		_pivot.find_child(n, true, false).reparent(p)
		_pawls.append(p)
	var arm := _tip(TIP_RADIUS, TIP_ANGLE) - SHAFT
	_length = arm.length()
	_rest_angle = arm.angle()
	_setup_followers(machine_root)
	controller.rocker = self
	controller.positions_changed.connect(func(_p): _update_engaged())
	controller.settings_changed.connect(_update_engaged)
	_update_engaged()
	for i in 3:
		_radius[i] = _target_radius(i)
	_place()


## Ressorts et bras de crantage, chacun sous un pivot à son point fixe.
func _setup_followers(machine_root: Node3D) -> void:
	for pattern in SPRINGS:
		var found := machine_root.find_children(pattern, "MeshInstance3D", true, false)
		if not found.is_empty():
			_springs.append(_wrap(found[0], SPRING_TOP))
	for i in 3:
		var arm := machine_root.find_child(DETENT_ARMS[i], true, false) as Node3D
		var spring := machine_root.find_child(DETENT_SPRINGS[i], true, false) as Node3D
		if arm and spring:
			_arms.append(_wrap(arm, DETENT_AXIS))
			_arm_springs.append(_wrap(spring, DETENT_SPRING))


func _wrap(part: Node3D, at: Vector2) -> Node3D:
	var p := _add_pivot(part.get_parent(), String(part.name) + " Pivot", at)
	part.reparent(p)
	return p


func pawl_meshes(i: int) -> Array[Node]:
	return _pawls[i].find_children("*", "MeshInstance3D", true, false)


func _add_pivot(parent: Node3D, name: String, at: Vector2) -> Node3D:
	var p := Node3D.new()
	p.name = name
	parent.add_child(p)
	p.global_position = Vector3(0, at.x, at.y)
	return p


## Touche enfoncée (appelé avant que les rotors avancent : les encoches comptent à ce moment-là).
func press() -> void:
	_update_engaged()
	_rising = true
	stroke = 0.0
	_animate(1.0, controller.step_time(), controller.step_curve())   # comme les rotors


func release() -> void:
	_rising = false
	_update_engaged()
	_animate(0.0, maxf(RETURN_TIME, controller.step_time() * 0.6), Tween.TRANS_QUAD)


func _animate(to: float, time: float, curve: Tween.TransitionType) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(curve).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "stroke", to, time)


## L'encoche d'une bague laisse tomber le cliquet du rotor à sa gauche. Pendant la montée, un
## cliquet garde l'état qu'il avait au départ.
func _update_engaged() -> void:
	if _rising:
		return
	var e: EnigmaMachine = controller.enigma
	engaged = [e.at_notch(1), e.at_notch(2), true]


func _process(delta: float) -> void:
	if _pawls.is_empty():
		return
	for i in 3:
		_radius[i] = move_toward(_radius[i], _target_radius(i), FALL_SPEED * delta)
	_place()


## Distance de la pointe à l'axe des rotors : au creux de la dent qu'elle pousse, sur le dos de
## la dent qu'elle redescend, ou sur la bague du voisin.
func _target_radius(i: int) -> float:
	if not engaged[i]:
		return HELD_RADIUS
	if _rising or stroke < 0.02:
		return TIP_RADIUS
	var along := clampf((_angle[i] - (TIP_ANGLE - STEP)) / STEP, 0.0, 1.0)
	return lerpf(TIP_RADIUS, CREST_RADIUS, along)


func _place() -> void:
	var tilt := _tilt(clampf(stroke, 0.0, 1.0))
	_pivot.rotation.x = tilt
	var shaft := _shaft(tilt)
	for i in 3:
		var tip := _tip_on_circle(shaft, _radius[i])
		var from_axis := tip - _axis
		_angle[i] = atan2(-from_axis.y, from_axis.x)
		_pawls[i].rotation.x = (tip - shaft).angle() - _rest_angle - tilt
	var hook := PIVOT + (SPRING_HOOK - PIVOT).rotated(tilt)
	for s in _springs:
		s.scale.y = (SPRING_TOP.x - hook.x) / (SPRING_TOP.x - SPRING_HOOK.x)
	for i in _arms.size():
		var a := _detent_angle(controller._rotor_pivots[i].rotation.x)
		_arms[i].rotation.x = a
		_arm_springs[i].scale.z = 1.0 - (DETENT_SPRING.x - DETENT_AXIS.x) * a / DETENT_SPRING_LENGTH


## Angle d'un bras de crantage : son galet suit les 26 creux de la molette.
func _detent_angle(rotor_angle: float) -> float:
	var rise := DETENT_DEPTH * (1.0 - cos(rotor_angle * 26.0)) / 2.0
	var outward := (DETENT_ROLLER - _axis).normalized()
	var arm := DETENT_ROLLER - DETENT_AXIS
	return rise / Vector2(-arm.y, arm.x).dot(outward)


## Position (y, z) de la pointe d'un cliquet, par son rayon et son angle.
func _tip(radius: float, angle: float) -> Vector2:
	return _axis + Vector2(cos(angle), -sin(angle)) * radius


func _shaft(tilt: float) -> Vector2:
	return PIVOT + (SHAFT - PIVOT).rotated(tilt)


## Inclinaison du basculeur pour laquelle un cliquet engagé a poussé sa dent de `part` cran.
func _tilt(part: float) -> float:
	var tip := _tip(TIP_RADIUS, TIP_ANGLE - STEP * part)
	var low := 0.0
	var high := deg_to_rad(10.0)
	for k in 24:   # la distance pointe-axe du cliquet diminue quand le basculeur monte
		var mid := (low + high) / 2.0
		if _shaft(mid).distance_to(tip) > _length:
			low = mid
		else:
			high = mid
	return low


## Pointe d'un cliquet dont l'axe est en `shaft`, à la distance `radius` de l'axe des rotors.
func _tip_on_circle(shaft: Vector2, radius: float) -> Vector2:
	var d := shaft.distance_to(_axis)
	var u := (_axis - shaft) / d
	var along := (_length * _length - radius * radius + d * d) / (2.0 * d)
	var h := sqrt(maxf(_length * _length - along * along, 0.0))
	var a := shaft + u * along + Vector2(-u.y, u.x) * h
	var b := shaft + u * along - Vector2(-u.y, u.x) * h
	return a if a.y < b.y else b   # le côté arrière
