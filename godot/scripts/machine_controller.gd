# Relie la logique Enigma (EnigmaMachine) au modèle 3D : touches, lampes, rotors.
#
#  - Clavier physique : A–Z (selon la disposition du clavier, AZERTY compris).
#  - Souris : clic gauche sur une touche 3D.
#  Tant que la touche est enfoncée, la lampe de la lettre chiffrée reste allumée,
#  comme sur la vraie machine. Une seule touche à la fois (blocage mécanique).
extends Node

signal key_pressed(input: String, output: String)
signal key_released()
signal positions_changed(positions: String)

@export var machine_root: Node3D
@export var camera: Camera3D

## Course d'une touche (m).
const KEY_TRAVEL := 0.008
const KEY_TIME := 0.06
## Axe commun des rotors (repère glTF, m) : y = 76 mm, z = -69,5 mm dans la CAO.
const ROTOR_AXIS_Y := 0.076
const ROTOR_AXIS_Z := -0.0695
const ROTOR_STEP_TIME := 0.09
## Calibrage du modèle (vue de dessus, couvercle masqué) : lettre visible en haut de chaque
## rotor quand il est à l'angle 0. Le rotor 3 est monté retourné dans la CAO : il montre N.
const ROTOR_ZERO_LETTER: Array[int] = [0, 0, 13]   # A, A, N
## Sens de rotation pour que la fenêtre passe de A à B (B est vers l'arrière de la machine).
const ROTOR_DIRECTION := 1.0
## Couleur d'une ampoule allumée.
const LAMP_COLOR := Color(1.0, 0.86, 0.55)

var enigma := EnigmaMachine.new()

var _keys := {}          # lettre -> Node3D (tige de touche)
var _key_rest := {}      # lettre -> position au repos
var _lamps := {}         # lettre -> Array[MeshInstance3D]
var _rotor_pivots: Array[Node3D] = []   # gauche, milieu, droite
var _rotor_steps := PackedInt32Array([0, 0, 0])  # pas cumulés (pour tourner toujours en avant)
var _held_letter := ""
var _held_keycode := KEY_NONE
var _held_by_mouse := false
var _lit_letter := ""
var _lamp_light: OmniLight3D
var _lamp_material: StandardMaterial3D
var _key_tweens := {}
var _rotor_tweens: Array = [null, null, null]


func _ready() -> void:
	_setup_keys()
	_setup_lamps()
	_setup_rotors()
	reset()


# --- Mise en place -----------------------------------------------------------

func _setup_keys() -> void:
	var re := RegEx.create_from_string("Key Shaft ([A-Z]) Assembly")
	for n in machine_root.find_children("*Key Shaft*", "MeshInstance3D", true, false):
		var m := re.search(n.name)
		if m == null:
			continue
		var letter := m.get_string(1)
		_keys[letter] = n
		_key_rest[letter] = n.position
		# Zone cliquable : la boîte englobante de la tige et du capuchon.
		var aabb: AABB = n.get_aabb()
		var body := StaticBody3D.new()
		body.set_meta("letter", letter)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = aabb.size
		shape.shape = box
		shape.position = aabb.get_center()
		body.add_child(shape)
		n.add_child(body)
	assert(_keys.size() == 26, "26 touches attendues, %d trouvées" % _keys.size())


## Les ampoules suivent la disposition du clavier : on donne à chacune la lettre de la
## touche la plus proche dans la même rangée. Les 2 ampoules en trop (voyants de test)
## ne reçoivent pas de lettre.
func _setup_lamps() -> void:
	var bulbs: Array = machine_root.find_children("E10 LED Bulb*", "MeshInstance3D", true, false)
	# Rangées d'ampoules par profondeur (z) : arrière, milieu, avant.
	bulbs.sort_custom(func(a, b): return a.get_aabb().get_center().z < b.get_aabb().get_center().z)
	var rows := [[], [], []]
	var z0: float = bulbs[0].get_aabb().get_center().z
	for b in bulbs:
		var r := clampi(roundi((b.get_aabb().get_center().z - z0) / 0.02), 0, 2)
		rows[r].append(b)
	var key_rows := ["Back", "Middle", "Front"]
	for r in 3:
		for letter in _keys:
			if not String(_keys[letter].name).contains(key_rows[r]):
				continue
			var kx: float = _keys[letter].get_aabb().get_center().x
			for b in rows[r]:
				if absf(b.get_aabb().get_center().x - kx) < 0.006:
					_lamps.get_or_add(letter, []).append(b)
	assert(_lamps.size() == 26, "26 lampes attendues, %d trouvées" % _lamps.size())

	_lamp_material = StandardMaterial3D.new()
	_lamp_material.albedo_color = LAMP_COLOR
	_lamp_material.emission_enabled = true
	_lamp_material.emission = LAMP_COLOR
	_lamp_material.emission_energy_multiplier = 6.0
	_lamp_light = OmniLight3D.new()
	_lamp_light.light_color = LAMP_COLOR
	_lamp_light.light_energy = 0.35
	_lamp_light.omni_range = 0.035
	_lamp_light.visible = false
	machine_root.add_child(_lamp_light)


## Chaque rotor est placé sous un pivot situé sur l'axe, pour pouvoir le faire tourner.
func _setup_rotors() -> void:
	for i in 3:
		var rotor := machine_root.find_child("Rotor %d Assembly" % (i + 1), true, false) as MeshInstance3D
		assert(rotor != null, "Rotor %d introuvable" % (i + 1))
		var pivot := Node3D.new()
		pivot.name = "Rotor %d Pivot" % (i + 1)
		rotor.get_parent().add_child(pivot)
		pivot.global_position = Vector3(rotor.get_aabb().get_center().x, ROTOR_AXIS_Y, ROTOR_AXIS_Z)
		rotor.reparent(pivot)
		_rotor_pivots.append(pivot)


# --- Actions -----------------------------------------------------------------

## Remet les rotors sur AAA (réglages conservés) et éteint tout.
func reset(positions := "AAA") -> void:
	release_key()
	enigma.set_positions(positions)
	for i in 3:
		_rotor_steps[i] = enigma.get_positions().unicode_at(i) - 65
		_set_rotor_angle(i, _rotor_steps[i], false)
	positions_changed.emit(enigma.get_positions())


## Enfonce une touche : les rotors avancent, puis la lampe s'allume.
func press_key(letter: String) -> String:
	letter = letter.to_upper()
	if _held_letter != "" or not _keys.has(letter):
		return ""
	_held_letter = letter
	_move_key(letter, true)
	var before := enigma.get_positions()
	var out := enigma.press_key(letter)
	var after := enigma.get_positions()
	for i in 3:
		var delta := posmod(after.unicode_at(i) - before.unicode_at(i), 26)
		if delta > 0:
			_rotor_steps[i] += delta
			_set_rotor_angle(i, _rotor_steps[i], true)
	_light_lamp(out)
	key_pressed.emit(letter, out)
	positions_changed.emit(after)
	return out


## Relâche la touche enfoncée : elle remonte et la lampe s'éteint.
func release_key() -> void:
	if _held_letter == "":
		return
	_move_key(_held_letter, false)
	_held_letter = ""
	_held_keycode = KEY_NONE
	_held_by_mouse = false
	_light_lamp("")
	key_released.emit()


## Frappe automatique (démo, captures) : chaque lettre est tenue `hold` secondes.
func auto_type(text: String, interval := 0.6, hold := 0.35) -> void:
	for ch in text.to_upper():
		if not _keys.has(ch):
			await get_tree().create_timer(interval).timeout
			continue
		press_key(ch)
		await get_tree().create_timer(hold).timeout
		release_key()
		await get_tree().create_timer(maxf(interval - hold, 0.05)).timeout


# --- Entrées -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.pressed:
			var ch := String.chr(event.unicode).to_upper() if event.unicode > 0 else ""
			if ch.length() == 1 and _keys.has(ch) and _held_letter == "":
				press_key(ch)
				_held_keycode = event.physical_keycode
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == _held_keycode and not _held_by_mouse:
			release_key()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var letter := _key_under_mouse(event.position)
			if letter != "" and _held_letter == "":
				press_key(letter)
				_held_by_mouse = true
				get_viewport().set_input_as_handled()
		elif _held_by_mouse:
			release_key()
			get_viewport().set_input_as_handled()


func _key_under_mouse(screen_pos: Vector2) -> String:
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 5.0
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	if hit and hit.collider.has_meta("letter"):
		return hit.collider.get_meta("letter")
	return ""


# --- Animation ---------------------------------------------------------------

func _move_key(letter: String, down: bool) -> void:
	var key: Node3D = _keys[letter]
	if _key_tweens.has(letter) and _key_tweens[letter].is_valid():
		_key_tweens[letter].kill()
	var target: Vector3 = _key_rest[letter] + (Vector3.DOWN * KEY_TRAVEL if down else Vector3.ZERO)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(key, "position", target, KEY_TIME)
	_key_tweens[letter] = tw


func _set_rotor_angle(i: int, steps: int, animate: bool) -> void:
	var angle: float = ROTOR_DIRECTION * (steps - ROTOR_ZERO_LETTER[i]) * TAU / 26.0
	var pivot := _rotor_pivots[i]
	if _rotor_tweens[i] and _rotor_tweens[i].is_valid():
		_rotor_tweens[i].kill()
	if animate:
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(pivot, "rotation:x", angle, ROTOR_STEP_TIME)
		_rotor_tweens[i] = tw
	else:
		pivot.rotation.x = angle


func _light_lamp(letter: String) -> void:
	if _lit_letter != "":
		for b in _lamps[_lit_letter]:
			b.material_override = null
	_lit_letter = letter
	_lamp_light.visible = letter != ""
	if letter == "":
		return
	for b in _lamps[letter]:
		b.material_override = _lamp_material
	var c: Vector3 = _lamps[letter][0].get_aabb().get_center()
	_lamp_light.position = c + Vector3(0, 0.015, 0)
