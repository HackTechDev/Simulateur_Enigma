# Vue en coupe du mécanisme d'avance (piste 55, Ctrl+M) : seuls restent les rotors, le
# réflecteur, le basculeur, ses cliquets et le crantage, vus de l'arrière. Les molettes et les
# bras de crantage deviennent translucides ; les roues à rochet sont éclaircies et les cliquets
# engagés colorés en jaune. On tape normalement, et l'avance des rotors est ralentie.
class_name CutawayView
extends Node

const KEEP := ["Rotor ", "Reflector Carrier", "Rocker Assembly", "Frame Rotor Detent Hold Off Assembly",
	"Frame Rolor Shaft", "CurrentPath"]
const GLASS := ["Thumb Wheel Number*", "Thumb Wheel Latch*", "Frame Detent Arm Assembly*"]
const VIEW := [Vector3(-0.015, 0.068, -0.092), 142.0, -14.0, 0.27]
const VIEW_TIME := 0.9
const STEP_TIME := 0.7                       # au lieu de 0,09 s
const ENGAGED := Color(0.90, 0.55, 0.05)
const HELD := Color(0.20, 0.26, 0.34)
const RATCHET := Color(0.30, 0.31, 0.34)

var main: Node
var on := false
var _hidden: Array[Node3D] = []
var _saved_view: Array = []
var _moved_camera := false
var _light: OmniLight3D
var _pawl_paint: Array[StandardMaterial3D] = []
var _painted := {}                          # pièce -> son material_override d'origine
var _legend: Label


func _ready() -> void:
	_light = OmniLight3D.new()
	_light.position = Vector3(0.12, 0.24, -0.36)
	_light.omni_range = 0.9
	_light.light_energy = 0.45
	_light.visible = false
	main.add_child.call_deferred(_light)
	for i in 3:
		_pawl_paint.append(_paint(HELD))
	_legend = Label.new()
	_legend.text = "Vue en coupe : cliquets engagés en jaune · tapez une lettre · Ctrl+M ou Échap pour revenir"
	_legend.add_theme_font_size_override("font_size", 18)
	_legend.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	_legend.add_theme_color_override("font_outline_color", Color.BLACK)
	_legend.add_theme_constant_override("outline_size", 6)
	_legend.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_legend.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_legend.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_legend.offset_bottom = -136
	_legend.visible = false
	main.hud.add_child(_legend)


static func _paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.55
	m.metallic = 0.1
	return m


## `move_camera` à false : l'appelant (le didacticiel) place lui-même la caméra.
func set_on(value: bool, move_camera := true) -> void:
	if value == on:
		return
	var rocker: Rocker3D = main.controller.rocker
	if rocker == null:
		return
	on = value
	if not main.slow_motion.running:   # au ralenti, la touche reste enfoncée
		main.controller.release_key()
	main.controller.slow_step = STEP_TIME if on else 0.0
	DetailLevels.reveal_inner(on)
	_light.visible = on
	_legend.visible = on
	if on:
		_hide_around()
		_paint_parts(rocker)
		_moved_camera = move_camera
		if move_camera:
			_saved_view = main.camera.view()
			main.camera.fly_to(VIEW, VIEW_TIME)
	else:
		for n in _hidden:
			n.visible = true
		_hidden.clear()
		for mi in _painted:
			mi.material_override = _painted[mi]
		_painted.clear()
		if _moved_camera and move_camera:
			main.camera.fly_to(_saved_view, VIEW_TIME)


func hide_legend() -> void:
	_legend.visible = false


func toggle() -> void:
	set_on(not on)


func _hide_around() -> void:
	for n in main.machine.get_children():
		if not (n is Node3D) or n is Light3D or n is CollisionObject3D or not n.visible:
			continue
		if KEEP.any(func(k): return String(n.name).begins_with(k)):
			continue
		if n.find_children("*", "MeshInstance3D", true, false).is_empty() and not n is MeshInstance3D:
			continue
		n.visible = false
		_hidden.append(n)


func _paint_parts(rocker: Rocker3D) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.65, 0.75, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.4
	for pattern in GLASS:
		for mi: MeshInstance3D in main.machine.find_children(pattern, "MeshInstance3D", true, false):
			_set_paint(mi, glass)
	var ratchet := _paint(RATCHET)
	for mi: MeshInstance3D in main.machine.find_children("Ratchet Base Assembly*", "MeshInstance3D", true, false):
		_set_paint(mi, ratchet)
	for i in 3:
		for mi: MeshInstance3D in rocker.pawl_meshes(i):
			_set_paint(mi, _pawl_paint[i])


func _set_paint(mi: MeshInstance3D, m: Material) -> void:
	if not _painted.has(mi):
		_painted[mi] = mi.material_override
	mi.material_override = m


func _process(_delta: float) -> void:
	if not on:
		return
	for i in 3:
		_pawl_paint[i].albedo_color = ENGAGED if main.controller.rocker.engaged[i] else HELD
