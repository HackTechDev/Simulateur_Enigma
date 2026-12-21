# Ralenti d'une touche (piste 64, Ctrl+E) : la prochaine lettre tapée est suivie au ralenti, en
# quatre temps : la touche s'enfonce ; les cliquets font avancer les rotors (vue en coupe) ; le
# courant parcourt la machine, la caméra suivant la pointe du fil ; la lampe s'allume. Puis la
# vue revient. Échap ou Ctrl+E passe directement à la fin.
#
# Le chiffrement est celui d'une frappe ordinaire : seuls les moments où la touche, les rotors
# et la lampe bougent sont écartés (machine_controller.gd : slow_press, slow_advance, slow_light).
class_name SlowMotion
extends Node

const KEY_TIME := 0.9
const FLY := 0.8
const KEY_VIEW := [0.0, -42.0, 0.26]          # lacet, tangage, distance autour de la touche
const WIRE_VIEW := [28.0, -34.0, 0.36]
const LAMP_VIEW := [0.0, -52.0, 0.28]
const SLOW := 0.045                           # m/s de fil dans les rotors et le réflecteur
const FAST := 0.32                            # ailleurs
const STEP := 0.003                           # m : plus court que le plus petit étage
const ROTOR_RADIUS := 0.045
const HALF_SLOT := 0.0135
const FOLLOW := 5.0                           # vivacité de la caméra derrière la pointe

var main: Node
var armed := false
var running := false
var phase := 0
var seen := PackedStringArray()               # légendes du dernier ralenti, dans l'ordre
var _skip := false
var _caption: Label


func _ready() -> void:
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 20)
	_caption.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	_caption.add_theme_constant_override("outline_size", 7)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.06, 0.05, 0.045, 0.8)
	back.set_corner_radius_all(6)
	back.set_content_margin_all(8)
	_caption.add_theme_stylebox_override("normal", back)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.offset_bottom = -112
	_caption.visible = false
	main.hud.add_child(_caption)
	main.controller.slow_motion = self


## Ctrl+E : attend une lettre, y renonce, ou abrège le ralenti en cours.
func toggle() -> void:
	if running:
		skip()
		return
	armed = not armed
	main.controller.show_hint("Ralenti : tapez une lettre (Ctrl+E pour y renoncer)." if armed else "")


func skip() -> void:
	_skip = running


## Appelé par le contrôleur à la place d'une frappe ; faux si le ralenti n'est pas demandé.
func take(letter: String) -> bool:
	if not armed or running:
		return running
	armed = false
	main.controller.show_hint("")
	_run(letter)
	return true


func _run(letter: String) -> void:
	var ctrl: Node = main.controller
	var cam: Node = main.camera
	var path: CurrentPath3D = main.current_path
	running = true
	_skip = false
	seen.clear()
	if main.cutaway.on:
		main.cutaway.set_on(false, false)
	var view: Array = cam.view()
	var trace_was: bool = main.hud.trace_panel.visible
	ctrl.locked = true
	_caption.visible = true

	phase = 1
	_say("1/4 · La touche %s s'enfonce et pousse le basculeur, sous le clavier." % letter)
	cam.fly_to([ctrl.key_center(letter)] + KEY_VIEW, FLY)
	await _wait(FLY)
	ctrl.slow_press(letter, KEY_TIME)
	await _wait(KEY_TIME + 0.7)

	phase = 2
	var before: String = ctrl.enigma.get_positions()
	main.cutaway.set_on(true, false)
	main.cutaway.hide_legend()
	_say("2/4 · Le basculeur monte : les cliquets engagés, en jaune, poussent leur rotor.")
	cam.fly_to(CutawayView.VIEW, FLY)
	await _wait(FLY + 0.5)
	var out: String = ctrl.slow_advance()
	_say("2/4 · " + moved_text(before, ctrl.enigma.get_positions()))
	await _wait(CutawayView.STEP_TIME + 1.6)
	main.cutaway.set_on(false, false)

	phase = 3
	path.held = true
	path.rebuild()
	if not trace_was:
		main.hud.toggle_trace()
	main.hud._refresh_trace()
	cam.fly_to([path.tip()] + WIRE_VIEW, FLY)
	_say("3/4 · Le contact est fermé : le courant part de la touche.")
	await _wait(FLY)
	await _follow_wire(path, cam)
	path.finish()
	path.held = false

	phase = 4
	ctrl.slow_light(out)
	cam.fly_to([ctrl.lamp_center(out)] + LAMP_VIEW, FLY)
	_say(("4/4 · La lampe %s s'allume : %s est chiffré en %s." % [out, letter, out]) if ctrl.power_level() > 0.0 \
			else "4/4 · Le courant arrive à la lampe %s, mais la manette est sur « aus » : elle reste éteinte." % out)
	await _wait(FLY + 2.2)

	phase = 0
	ctrl.release_key()
	if not trace_was:
		main.hud.toggle_trace()
	_caption.visible = false
	cam.fly_to(view, 0.05 if _skip else FLY)
	ctrl.locked = false
	running = false


func _say(text: String) -> void:
	_caption.text = text
	if seen.is_empty() or seen[-1] != text:
		seen.append(text)


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not _skip:
		await get_tree().process_frame
		t += get_process_delta_time()


## Fait avancer le fil et la caméra ; la légende nomme l'étage traversé.
func _follow_wire(path: CurrentPath3D, cam: Node) -> void:
	var was_back := false
	var after_board := false
	while path._shown < path._total and not _skip:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		# Par petits pas : sur une machine lente, aucun étage n'est sauté entre deux images.
		var left := dt
		while left > 0.0 and path._shown < path._total:
			var back := path.going_back()
			if back != was_back:
				was_back = back
				after_board = false
			var stage := stage_at(path.tip(), back, after_board)
			after_board = after_board or String(stage.text).begins_with("Tableau")
			_say("3/4 · " + stage.text)
			var speed: float = SLOW if stage.slow else FAST
			var step := minf(left, STEP / speed)
			path._set_shown(minf(path._shown + speed * step, path._total))
			left -= step
		cam.target = cam.target.lerp(path.tip(), 1.0 - exp(-FOLLOW * dt))
		cam._apply()
	await _wait(0.5)


## Étage où se trouve la pointe du fil, avec les lettres du trajet.
func stage_at(p: Vector3, back: bool, after_board := false) -> Dictionary:
	var ctrl: Node = main.controller
	var trace: Array[Dictionary] = ctrl.enigma.last_trace
	var rotors: Array = trace.filter(func(s): return String(s.stage).begins_with("Rotor "))
	var from_axis := Vector2(p.y - ctrl.ROTOR_AXIS_Y, p.z - ctrl.ROTOR_AXIS_Z).length()
	if from_axis < ROTOR_RADIUS:
		if p.x < ctrl.slot_x[0] - HALF_SLOT:
			var r: Dictionary = trace.filter(func(s): return String(s.stage).begins_with("Réflecteur"))[0]
			return {"slow": true, "text": "Réflecteur : %s -> %s, et le courant repart vers les rotors" % [r.in, r.out]}
		for slot in 3:
			if absf(p.x - ctrl.slot_x[slot]) <= HALF_SLOT:
				var r: Dictionary = rotors[3 + slot] if back else rotors[2 - slot]
				return {"slow": true, "text": "Rotor %s, %s : %s -> %s" % [ctrl.enigma.rotor_names[slot],
					"retour" if back else "aller", r.in, r.out]}
		return {"slow": false, "text": "Disque d'entrée, à droite des rotors"}
	var board: Dictionary = trace[-1] if back else trace[0]
	if p.z > 0.13:
		return {"slow": false, "text": "Tableau de connexions : %s -> %s%s" % [board.in, board.out,
			" (pas de câble)" if board.in == board.out else ""]}
	var goal := "le tableau de connexions"
	if after_board:
		goal = "la lampe " + board.out if back else "les rotors"
	return {"slow": false, "text": "Faisceau de fils, vers " + goal}


## « Le rotor de droite avance (U -> V) », ou les rotors entraînés, avec le double pas.
static func moved_text(before: String, after: String) -> String:
	var moved := PackedStringArray()
	for i in [2, 1, 0]:
		if before[i] != after[i]:
			moved.append("%s (%s -> %s)" % [["gauche", "milieu", "droite"][i], before[i], after[i]])
	if moved.size() == 1:
		return "Le rotor de droite avance : %s -> %s." % [before[2], after[2]]
	return "Rotors qui avancent : " + ", ".join(moved) + (". C'est le double pas." if moved.size() == 3 else ".")
