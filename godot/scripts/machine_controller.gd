# Relie la logique Enigma (EnigmaMachine) au modèle 3D : touches, lampes, rotors, couvercle.
#
#  - Clavier physique : A–Z (selon la disposition du clavier, AZERTY compris).
#  - Souris : clic gauche sur une touche 3D ; molette sur un rotor pour changer sa position ;
#    clic gauche sur une douille du tableau de connexions (délégué à `plugboard`).
#  Tant que la touche est enfoncée, la lampe de la lettre chiffrée reste allumée,
#  comme sur la vraie machine. Une seule touche à la fois (blocage mécanique).
extends Node

signal key_pressed(input: String, output: String)
signal key_released()
signal positions_changed(positions: String)
## Émis après tout changement de réglage (rotors, bagues, réflecteur, fiches).
signal settings_changed()

@export var machine_root: Node3D
@export var camera: Camera3D
## Gère les douilles et câbles 3D du tableau de connexions (plugboard_3d.gd).
@export var plugboard: Node
## Bruitages (sound_fx.gd), facultatif.
@export var sfx: Node
## Faux pendant la saisie dans le panneau de réglages : les lettres ne tapent pas.
var typing_enabled := true
## Vrai pendant la vue éclatée : ni frappe, ni clic sur les touches, douilles ou rotors.
var locked := false

## Course d'une touche (m).
const KEY_TRAVEL := 0.008
const KEY_TIME := 0.06
## Axe commun des rotors (repère glTF, m) : y = 76 mm, z = -69,5 mm dans la CAO.
const ROTOR_AXIS_Y := 0.076
const ROTOR_AXIS_Z := -0.0695
const ROTOR_STEP_TIME := 0.09
## Calibrage du modèle : à l'angle 0, le sommet de chaque rotor porte A, A et N (le rotor 3
## est monté retourné dans la CAO). Les fenêtres du couvercle sont un cran en avant du sommet :
## elles montrent la lettre précédente, d'où le décalage de -1 (vérifié couvercle fermé).
const ROTOR_ZERO_LETTER: Array[int] = [-1, -1, 12]
## Sens de rotation pour que la fenêtre passe de A à B (B est vers l'arrière de la machine).
const ROTOR_DIRECTION := 1.0
## Couvercle : charnière (repère glTF, m) et angle d'ouverture du modèle CAO.
const LID_HINGE := Vector3(0.0, 0.1049, -0.1423)
const LID_OPEN_ANGLE := 0.0                 # le modèle est enregistré ouvert (45°)
const LID_CLOSED_ANGLE := deg_to_rad(45.0)  # rotation qui le referme
const LID_TIME := 0.6
## Volet des rotors (« Lid Rotor Cover », sur le couvercle) : sa charnière est parallèle à celle
## du couvercle, côté arrière (repère glTF, couvercle ouvert, m). Le modèle CAO l'enregistre
## relevé ; une rotation de 32° le rabat sur la coque, son bord avant sous les deux loquets.
const COVER_HINGE := Vector3(0.0, 0.1317, -0.1409)
const COVER_CLOSED_ANGLE := deg_to_rad(32.0)
const COVER_TIME := 0.45
## Hauteur de la surface du couvercle fermé au-dessus des lampes (mesurée sur le modèle).
const LID_WINDOW_Y := 0.1212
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
var _lid_pivot: Node3D
var _lid_closed := false
var _cover_pivot: Node3D
var _cover_closed := false
var _window_glow: MeshInstance3D   # halo sur la fenêtre à lettre quand le couvercle est fermé


func _ready() -> void:
	_setup_keys()
	_setup_lamps()
	_setup_rotors()
	_setup_lid()
	_setup_rotor_cover()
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
		body.set_meta("kind", "key")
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

	# Halo additif posé sur la fenêtre à lettre du couvercle fermé.
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.albedo_texture = tex
	glow_mat.albedo_color = LAMP_COLOR * 1.6
	var quad := QuadMesh.new()
	quad.size = Vector2(0.016, 0.016)
	_window_glow = MeshInstance3D.new()
	_window_glow.mesh = quad
	_window_glow.material_override = glow_mat
	_window_glow.rotation.x = -PI / 2   # à plat, face vers le haut
	_window_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_window_glow.visible = false
	machine_root.add_child(_window_glow)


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
		# Zone de la molette : un cylindre autour de l'axe (fixe, ne tourne pas avec le rotor).
		var body := StaticBody3D.new()
		body.set_meta("kind", "rotor")
		body.set_meta("index", i)
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.05
		cyl.height = 0.026
		shape.shape = cyl
		shape.rotation.z = PI / 2   # axe du cylindre le long de X
		body.add_child(shape)
		rotor.get_parent().add_child(body)
		body.global_position = pivot.global_position


## Le couvercle intérieur (« Lid Assembly ») pivote autour de sa charnière.
func _setup_lid() -> void:
	var lid := machine_root.find_child("Lid Assembly", true, false) as Node3D
	if lid == null:
		return
	_lid_pivot = Node3D.new()
	_lid_pivot.name = "Lid Pivot"
	lid.get_parent().add_child(_lid_pivot)
	_lid_pivot.global_position = LID_HINGE
	lid.reparent(_lid_pivot)


## Le volet des rotors pivote sur le couvercle, autour de sa propre charnière : ses pièces
## (le volet et les trois cadres des fenêtres) passent sous un pivot enfant du couvercle,
## qu'elles suivent donc quand il se ferme.
func _setup_rotor_cover() -> void:
	var lid := machine_root.find_child("Lid Assembly", true, false) as Node3D
	if lid == null:
		return
	var parts: Array[Node] = []
	for n in lid.find_children("Lid Rotor Cover*", "Node3D", true, false):
		if n.name == "Lid Rotor Cover" or String(n.name).begins_with("Lid Rotor Cover Lens Frame"):
			parts.append(n)
	if parts.is_empty():
		return   # modèle construit sans le volet séparé (voir tools/build_models.sh)
	_cover_pivot = Node3D.new()
	_cover_pivot.name = "Rotor Cover Pivot"
	lid.add_child(_cover_pivot)
	_cover_pivot.global_position = COVER_HINGE   # appelé couvercle ouvert : repère du modèle
	for n in parts:
		n.reparent(_cover_pivot)


# --- Actions -----------------------------------------------------------------

## Remet les rotors sur AAA (réglages conservés) et éteint tout.
func reset(positions := "AAA") -> void:
	release_key()
	enigma.set_positions(positions)
	for i in 3:
		_rotor_steps[i] = enigma.get_positions().unicode_at(i) - 65
		_set_rotor_angle(i, _rotor_steps[i], false)
	positions_changed.emit(enigma.get_positions())


## Applique un ensemble de réglages ; rien n'est modifié si l'un d'eux est invalide.
## Clés : rotors (PackedStringArray), reflector, rings ("AAA"), positions ("AAA"),
## ukw_d ("AC BZ …"), plugboard ("AV BS …"). Renvoie un message d'erreur ou "".
func apply_settings(st: Dictionary) -> String:
	var rotors: PackedStringArray = st.get("rotors", enigma.rotor_names)
	if rotors.size() != 3 or rotors[0] == rotors[1] or rotors[0] == rotors[2] or rotors[1] == rotors[2]:
		return "Chaque rotor ne peut être utilisé qu'une fois."
	var ukw: String = st.get("ukw_d", enigma.get_ukw_d_wiring())
	var err := EnigmaMachine.validate_ukw_d_wiring(ukw)
	if err != "":
		return "Réflecteur D : " + err
	var plugs: String = st.get("plugboard", enigma.get_plugboard())
	err = EnigmaMachine.validate_pairs(plugs, 13)
	if err != "":
		return "Tableau de connexions : " + err
	release_key()
	enigma.set_rotors(rotors)
	enigma.set_rings(st.get("rings", enigma.get_rings()))
	enigma.set_ukw_d_wiring(ukw)
	enigma.set_reflector(st.get("reflector", enigma.reflector_name))
	enigma.set_plugboard(plugs)
	if st.has("positions"):
		_show_positions(st.positions)
	settings_changed.emit()
	return ""


## Change le tableau de connexions seul (utilisé par les câbles 3D).
func set_plugboard(pairs: String) -> String:
	return apply_settings({"plugboard": pairs})


## Tourne un rotor d'un cran à la main (molette), sans faire avancer les autres.
func turn_rotor(i: int, delta: int) -> void:
	var pos := enigma.get_positions()
	var letter := String.chr(65 + posmod(pos.unicode_at(i) - 65 + delta, 26))
	enigma.set_positions(pos.left(i) + letter + pos.substr(i + 1))
	_rotor_steps[i] += delta
	_set_rotor_angle(i, _rotor_steps[i], true)
	_sound("detent")
	positions_changed.emit(enigma.get_positions())


func is_lid_closed() -> bool:
	return _lid_closed


## Ouvre ou ferme le couvercle intérieur.
func set_lid_closed(closed: bool, animate := true) -> void:
	if _lid_pivot == null:
		return
	_lid_closed = closed
	var angle := LID_CLOSED_ANGLE if closed else LID_OPEN_ANGLE
	if animate:
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_lid_pivot, "rotation:x", angle, LID_TIME)
		if closed:
			tw.tween_callback(_sound.bind("lid"))
		else:
			_sound("key_up")
	else:
		_lid_pivot.rotation.x = angle


func is_rotor_cover_closed() -> bool:
	return _cover_closed


## Ouvre ou ferme le volet des rotors.
func set_rotor_cover_closed(closed: bool, animate := true) -> void:
	if _cover_pivot == null:
		return
	_cover_closed = closed
	var angle := COVER_CLOSED_ANGLE if closed else 0.0
	if animate:
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_cover_pivot, "rotation:x", angle, COVER_TIME)
		if closed:
			tw.tween_callback(_sound.bind("lid"))
		else:
			_sound("key_up")
	else:
		_cover_pivot.rotation.x = angle


func _show_positions(positions: String) -> void:
	enigma.set_positions(positions)
	for i in 3:
		var target := positions.unicode_at(i) - 65
		var delta := posmod(target - posmod(_rotor_steps[i], 26), 26)
		_rotor_steps[i] += delta
		_set_rotor_angle(i, _rotor_steps[i], true)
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
	_sound("key_down")
	var moved := 0
	for i in 3:
		var delta := posmod(after.unicode_at(i) - before.unicode_at(i), 26)
		if delta > 0:
			_rotor_steps[i] += delta
			_set_rotor_angle(i, _rotor_steps[i], true)
			moved += 1
	if moved > 0:
		_sound("rotor_step", -4.0 + 2.0 * (moved - 1))   # double pas : plus fort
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
	_sound("key_up")
	key_released.emit()


func _sound(name: String, volume_db := 0.0) -> void:
	if sfx:
		sfx.play(name, volume_db)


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
	if locked:
		return
	if event is InputEventKey and not event.echo and typing_enabled:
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
			var hit := _pick(event.position)
			if hit == null:
				return
			match hit.get_meta("kind"):
				"key":
					if _held_letter == "":
						press_key(hit.get_meta("letter"))
						_held_by_mouse = true
					get_viewport().set_input_as_handled()
				"socket":
					if plugboard:
						plugboard.socket_clicked(hit.get_meta("letter"))
					get_viewport().set_input_as_handled()
		elif _held_by_mouse:
			release_key()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var hit := _pick(event.position)
		if hit and hit.get_meta("kind") == "rotor":
			turn_rotor(hit.get_meta("index"), 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			get_viewport().set_input_as_handled()


## Objet 3D cliquable sous la souris (touche, rotor, douille), ou null.
func _pick(screen_pos: Vector2) -> Object:
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 5.0
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	if hit and hit.collider.has_meta("kind"):
		return hit.collider
	return null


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
	_window_glow.visible = letter != "" and _lid_closed
	if letter == "":
		return
	for b in _lamps[letter]:
		b.material_override = _lamp_material
	var c: Vector3 = _lamps[letter][0].get_aabb().get_center()
	_lamp_light.position = c + Vector3(0, 0.015, 0)
	_window_glow.position = Vector3(c.x, LID_WINDOW_Y, c.z)
