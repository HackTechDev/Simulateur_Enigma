# Caméra orbitale autour d'un point cible.
#  - clic gauche + glisser : tourner autour de la machine
#    (sauf si le clic commence sur une touche : le contrôleur de la machine le consomme)
#  - clic droit ou molette enfoncée + glisser : déplacer la cible
#  - molette : zoom
#  - F3 : recentrer la vue par défaut
extends Camera3D

@export var target := Vector3(0.0, 0.13, 0.0)
@export var distance := 1.1
@export var yaw_deg := 25.0       # rotation autour de l'axe vertical
@export var pitch_deg := -32.0    # inclinaison (négatif = vue plongeante)
@export var min_distance := 0.08
@export var max_distance := 2.5
@export var rotate_speed := 0.3   # degrés par pixel
@export var zoom_step := 1.12

var _defaults := {}
var _rotating := false   # vrai seulement si le clic gauche a commencé « dans le vide »
var _panning := false
var _flight: Tween

func _ready() -> void:
	_defaults = {"target": target, "distance": distance, "yaw": yaw_deg, "pitch": pitch_deg}
	_apply()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_rotating = event.pressed
		elif event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_panning = event.pressed
	if event is InputEventMouseMotion:
		if _rotating and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			yaw_deg -= event.relative.x * rotate_speed
			pitch_deg = clampf(pitch_deg - event.relative.y * rotate_speed, -89.0, 10.0)
			_apply()
		elif _panning and event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			# Déplacement dans le plan de l'écran, proportionnel à la distance.
			var k := distance * 0.0015
			target += (-global_basis.x * event.relative.x + global_basis.y * event.relative.y) * k
			_apply()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(min_distance, distance / zoom_step)
			_apply()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(max_distance, distance * zoom_step)
			_apply()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		target = _defaults.target
		distance = _defaults.distance
		yaw_deg = _defaults.yaw
		pitch_deg = _defaults.pitch
		_apply()

## Vue courante : [cible, lacet, tangage, distance].
func view() -> Array:
	return [target, yaw_deg, pitch_deg, distance]


## Va en douceur à une vue ; un second appel remplace le premier.
func fly_to(v: Array, time: float) -> void:
	if _flight:
		_flight.kill()
	var from := view()
	_flight = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flight.tween_method(func(t: float):
		target = (from[0] as Vector3).lerp(v[0], t)
		yaw_deg = lerpf(from[1], v[1], t)
		pitch_deg = lerpf(from[2], v[2], t)
		distance = lerpf(from[3], v[3], t)
		_apply(), 0.0, 1.0, time)


func _apply() -> void:
	var rot := Basis.from_euler(Vector3(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg), 0.0))
	global_position = target + rot * Vector3(0, 0, distance)
	look_at(target, Vector3.UP)
