# Relie la logique Enigma (EnigmaMachine) au modèle 3D : touches, lampes, rotors, couvercle,
# interrupteur d'alimentation et lampes d'essai.
#
#  - Clavier physique : A–Z (selon la disposition du clavier, AZERTY compris).
#  - Souris : clic gauche sur une touche 3D ; molette sur un rotor pour changer sa position ;
#    les douilles, rotors et réflecteur se manipulent aussi à la souris (clic, glisser) :
#    ces gestes sont délégués aux nœuds `plugboard`, `rotor_handling` et `reflector_wiring`.
#  Tant que la touche est enfoncée, la lampe de la lettre chiffrée reste allumée,
#  comme sur la vraie machine. Une seule touche à la fois (blocage mécanique).
extends Node

signal key_pressed(input: String, output: String)
signal key_released()
signal positions_changed(positions: String)
## Émis après tout changement de réglage (rotors, bagues, réflecteur, fiches).
signal settings_changed()
## Consigne ou message à afficher en bas de l'écran ("" pour l'effacer).
signal hint_changed(text: String)
## Émis quand la manette d'alimentation change de position.
signal power_changed(position: int)

@export var machine_root: Node3D
@export var camera: Camera3D
## Gère les douilles et câbles 3D du tableau de connexions (plugboard_3d.gd).
@export var plugboard: Node
## Bruitages (sound_fx.gd), facultatif.
@export var sfx: Node
## Sortie et échange des rotors (rotor_handling.gd), câblage du réflecteur D
## (reflector_wiring.gd) : facultatifs, fournis par la scène principale.
var rotor_handling: Node
var reflector_wiring: Node
## Faux pendant la saisie dans le panneau de réglages : les lettres ne tapent pas.
var typing_enabled := true:
	set(v):
		typing_enabled = v
		# Le relâchement ira peut-être au panneau ou à la boîte qui s'ouvre : la touche tenue
		# à la main remonte tout de suite.
		if not v and (_held_keycode != KEY_NONE or _held_by_mouse):
			release_key()
## Vrai pendant la vue éclatée : ni frappe, ni clic sur les touches, douilles ou rotors.
var locked := false
var slow_motion: SlowMotion
var slow_step := 0.0   # durée d'un cran dans la vue en coupe ; 0 : normale
## Vrai quand le coffret est fermé : la machine est hors d'atteinte.
var box_closed := false
## Vrai quand la porte avant du coffret est relevée : le tableau de connexions est caché.
var door_closed := false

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
## Ce calibrage suit le rotor (sa molette n° 1, 2 ou 3), pas l'emplacement.
const ROTOR_ZERO_LETTER: Array[int] = [-1, -1, 12]
## Pièces du rotor qui portent les broches, les fils et les plots. La CAO les monte un demi-cran
## à côté des contacts du disque d'entrée et du réflecteur : `_setup_rotors` les aligne.
const ROTOR_WIRING_PARTS := ["Ratchet Base Assembly", "Output Plate Assembly", "Wire Cover"]
## Sens de rotation pour que la fenêtre passe de A à B (B est vers l'arrière de la machine).
const ROTOR_DIRECTION := 1.0
## Couvercle : charnière (repère glTF, m) et angle d'ouverture du modèle CAO.
const LID_HINGE := Vector3(0.0, 0.1049, -0.1423)
const LID_OPEN_ANGLE := 0.0                 # le modèle est enregistré ouvert (45°)
const LID_CLOSED_ANGLE := deg_to_rad(45.0)  # rotation qui le referme
const LID_TIME := 0.6
## Couvercle relevé plus loin (rotation négative) pour sortir un rotor ou le réflecteur.
const LID_RAISED_ANGLE := deg_to_rad(-30.0)
## Volet des rotors (« Lid Rotor Cover », sur le couvercle) : sa charnière est parallèle à celle
## du couvercle, côté arrière (repère glTF, couvercle ouvert, m). Le modèle CAO l'enregistre
## relevé ; une rotation de 32° le rabat sur la coque, son bord avant sous les deux loquets.
const COVER_HINGE := Vector3(0.0, 0.1317, -0.1409)
const COVER_CLOSED_ANGLE := deg_to_rad(32.0)
const COVER_TIME := 0.45
## Hauteur de la surface du couvercle fermé au-dessus des lampes (mesurée sur le modèle).
const LID_WINDOW_Y := 0.1212
## Couleur d'une ampoule allumée, et d'une ampoule éteinte (verre dépoli).
const LAMP_COLOR := Color(1.0, 0.86, 0.55)
const LAMP_OFF_COLOR := Color(0.78, 0.76, 0.70)
## Inertie des ampoules (s) : montée et extinction progressives.
const LAMP_RISE := 0.035
const LAMP_FALL := 0.09

## Manette d'alimentation (sur le couvercle) : positions gravées sur sa plaque, de gauche à
## droite, avec la luminosité des lampes. L'angle (degrés, autour de l'axe de la manette) est
## compté depuis le modèle CAO, où elle pointe sur « Sammler 4V » ; les repères de la plaque
## sont à ±25,6° et ±70° de son axe de symétrie (mesurés sur une vue de dessus).
const POWER_POSITIONS := [
	{"label": "Batterie hell", "angle": 140.0, "level": 1.0},
	{"label": "Batterie dunkel", "angle": 95.6, "level": 0.3},
	{"label": "aus", "angle": 44.4, "level": 0.0},
	{"label": "Sammler 4 V", "angle": 0.0, "level": 1.0},
]
const POWER_KNOB_PARTS := ["Lid Power Switch Knob", "Lid Power Switch Shaft",
	"Lid Power Switch Actuator", "Lid Power Switch Pin", "M3 x 12 Grub Screw",
	"M3 Threaded Thermal Insert_004"]
const POWER_TIME := 0.18
## Test des câbles : durée d'allumage par câble (s).
const CABLE_TEST_ON := 0.45
const CABLE_TEST_OFF := 0.15

var enigma := EnigmaMachine.new()

var _keys := {}          # lettre -> Node3D (tige de touche)
var _key_rest := {}      # lettre -> position au repos
var _lamps := {}         # lettre -> Array[MeshInstance3D]
var _test_lamps := {}    # "lamp" / "cable" -> MeshInstance3D (ampoules d'essai)
## Rotors : trois modèles (molettes n° 1, 2, 3), chacun dans un support (déplacé pour l'échange
## ou la sortie), un pivot (position, lue dans la fenêtre) et un corps (décalé de la bague :
## seule la bague à lettres reste sur le pivot).
var rocker: Rocker3D                     # basculeur et cliquets, s'ils sont dans le modèle
var rotor_carriers: Array[Node3D] = []   # par modèle
var _model_pivots: Array[Node3D] = []    # par modèle
var _model_cores: Array[Node3D] = []     # par modèle
var _model_home := PackedFloat32Array()  # x de l'axe de chaque modèle à sa place d'origine
var _ring_notches: Array[RingNotches] = []       # par modèle
var slot_model := PackedInt32Array([0, 1, 2])   # modèle présent dans chaque emplacement
var slot_x := PackedFloat32Array()       # x de l'axe de chaque emplacement
var _rotor_pivots: Array[Node3D] = []    # par emplacement (gauche, milieu, droite)
var _rotor_steps := PackedInt32Array([0, 0, 0])  # pas cumulés (pour tourner toujours en avant)
var _held_letter := ""
var _held_keycode := KEY_NONE
var _held_by_mouse := false
var _lit_letter := ""
var _lamp_light: OmniLight3D
var _lamp_targets := {}     # MeshInstance3D -> 0 ou 1
var _lamp_levels := {}      # MeshInstance3D -> 0..1 (inertie)
var _lamp_materials := {}   # MeshInstance3D -> StandardMaterial3D
var _test_hold := false     # test des lampes en cours (bouton tenu)
var _cable_test_running := false
var _key_tweens := {}
var _rotor_tweens: Array = [null, null, null]
var _core_tweens: Array = [null, null, null]
var _lid_pivot: Node3D
var _lid_closed := false
var _cover_pivot: Node3D
var _cover_closed := false
var _window_glow: MeshInstance3D   # halo sur la fenêtre à lettre quand le couvercle est fermé
var _glow_material: StandardMaterial3D
var _power_pivot: Node3D
var _power_axis := Vector3.UP
var power_position := 0
var _drag_owner: Object = null     # nœud qui suit un glisser en cours (douille, rotor…)


func _ready() -> void:
	_setup_keys()
	_setup_lamps()
	_setup_rotors()
	_setup_lid()
	_setup_rotor_cover()
	_setup_power_switch()
	set_power_position(0, false)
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
		var body := _box_body(aabb, "key")
		body.set_meta("letter", letter)
		n.add_child(body)
	assert(_keys.size() == 26, "26 touches attendues, %d trouvées" % _keys.size())


## Les ampoules suivent la disposition du clavier : on donne à chacune la lettre de la
## touche la plus proche dans la même rangée. Les 2 ampoules en trop sont les lampes
## d'essai de la réplique : à droite le test des lampes, à gauche celui des câbles.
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
	var used := {}
	for r in 3:
		for letter in _keys:
			if not String(_keys[letter].name).contains(key_rows[r]):
				continue
			# L'ampoule la plus proche seulement : la lampe d'essai voisine de K est à moins de 6 mm.
			var kx: float = _keys[letter].get_aabb().get_center().x
			var best: MeshInstance3D = null
			for b in rows[r]:
				var dx := absf(b.get_aabb().get_center().x - kx)
				if dx < 0.006 and (best == null or dx < absf(best.get_aabb().get_center().x - kx)):
					best = b
			if best:
				_lamps[letter] = [best]
				used[best] = true
	assert(_lamps.size() == 26, "26 lampes attendues, %d trouvées" % _lamps.size())
	for b in bulbs:
		if not used.has(b):
			_test_lamps["lamp" if b.get_aabb().get_center().x > 0 else "cable"] = b
	# Les lampes d'essai et leurs plaquettes se cliquent.
	for kind in _test_lamps:
		var bulb: MeshInstance3D = _test_lamps[kind]
		bulb.add_child(_box_body(bulb.get_aabb().grow(0.002), kind + "_test"))
	for plate in machine_root.find_children("Lamp Board * Test Label Plate", "MeshInstance3D", true, false):
		var kind := "lamp" if String(plate.name).contains("Lamp Test") else "cable"
		plate.add_child(_box_body(plate.get_aabb().grow(0.002), kind + "_test"))

	_lamp_light = OmniLight3D.new()
	_lamp_light.light_color = LAMP_COLOR
	_lamp_light.light_energy = 0.0
	_lamp_light.omni_range = 0.04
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
	_glow_material = StandardMaterial3D.new()
	_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_material.albedo_texture = tex
	_glow_material.albedo_color = LAMP_COLOR * 1.6
	var quad := QuadMesh.new()
	quad.size = Vector2(0.016, 0.016)
	_window_glow = MeshInstance3D.new()
	_window_glow.mesh = quad
	_window_glow.material_override = _glow_material
	_window_glow.rotation.x = -PI / 2   # à plat, face vers le haut
	_window_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_window_glow.visible = false
	machine_root.add_child(_window_glow)


## Chaque rotor passe sous un support (pour l'échanger ou le sortir), puis sous un pivot
## situé sur l'axe (position), puis sous un corps décalé de la bague. La bague à lettres
## (« Black Letter Wheel ») reste directement sous le pivot : c'est elle qu'on lit à la fenêtre.
func _setup_rotors() -> void:
	for m in 3:
		var rotor := machine_root.find_child("Rotor %d Assembly" % (m + 1), true, false) as Node3D
		assert(rotor != null, "Rotor %d introuvable" % (m + 1))
		var center := Vector3(subtree_aabb(rotor).get_center().x, ROTOR_AXIS_Y, ROTOR_AXIS_Z)
		_model_home.append(center.x)
		slot_x.append(center.x)
		var carrier := Node3D.new()
		carrier.name = "Rotor %d Carrier" % (m + 1)
		rotor.get_parent().add_child(carrier)
		var pivot := Node3D.new()
		pivot.name = "Rotor %d Pivot" % (m + 1)
		carrier.add_child(pivot)
		pivot.global_position = center
		var core := Node3D.new()
		core.name = "Rotor %d Core" % (m + 1)
		pivot.add_child(core)
		rotor.reparent(core)
		var ring := rotor.find_child("Black Letter Wheel Number %d" % (m + 1), true, false) as Node3D
		if ring:
			ring.reparent(pivot)
			_ring_notches.append(RingNotches.new(ring, pivot, ROTOR_ZERO_LETTER[m]))
		var half := Transform3D(Basis(Vector3.RIGHT, -PI / 26.0), center) * Transform3D(Basis(), -center)
		for part in ROTOR_WIRING_PARTS:
			var found := rotor.find_children(part + "*", "Node3D", true, false)
			assert(found.size() == 1, "Pièce du rotor introuvable : " + part)
			for node: Node3D in found:
				node.global_transform = half * node.global_transform
		rotor_carriers.append(carrier)
		_model_pivots.append(pivot)
		_model_cores.append(core)
	for s in 3:
		_rotor_pivots.append(_model_pivots[s])
		# Zone de la molette : un cylindre autour de l'axe, fixe (il reste à l'emplacement).
		var body := StaticBody3D.new()
		body.set_meta("kind", "rotor")
		body.set_meta("index", s)
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.05
		cyl.height = 0.026
		shape.shape = cyl
		shape.rotation.z = PI / 2   # axe du cylindre le long de X
		body.add_child(shape)
		machine_root.add_child(body)
		body.global_position = Vector3(slot_x[s], ROTOR_AXIS_Y, ROTOR_AXIS_Z)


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


## La manette d'alimentation tourne sur son axe, perpendiculaire au couvercle. Appelé
## couvercle ouvert (repère du modèle), avant toute rotation du couvercle.
func _setup_power_switch() -> void:
	var group := machine_root.find_child("Lid Power Switch Actuator Assembly", true, false) as Node3D
	if group == null:
		return   # modèle construit sans la manette détaillée
	var shaft := group.find_child("Lid Power Switch Shaft", false, false) as MeshInstance3D
	var knob := group.find_child("Lid Power Switch Knob", false, false) as MeshInstance3D
	var center := shaft.global_transform * shaft.get_aabb().get_center()
	# L'axe est la normale de la coque : le couvercle, ouvert, est incliné de 45° vers l'arrière.
	_power_axis = (knob.global_transform * knob.get_aabb().get_center() - center).normalized()
	_power_axis = Vector3(0, 1, -1).normalized() if _power_axis.dot(Vector3(0, 1, -1)) > 0 \
		else Vector3(0, -1, 1).normalized()
	_power_pivot = Node3D.new()
	_power_pivot.name = "Power Knob Pivot"
	group.add_child(_power_pivot)
	_power_pivot.global_position = center
	for name in POWER_KNOB_PARTS:
		var n := group.find_child(name, false, false) as Node3D
		if n:
			n.reparent(_power_pivot)
	var aabb := knob.get_aabb()
	var body := _box_body(aabb.grow(0.003), "power")
	knob.add_child(body)


func _box_body(aabb: AABB, kind: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("kind", kind)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = aabb.size
	shape.shape = box
	shape.position = aabb.get_center()
	body.add_child(shape)
	return body


## Boîte englobante (repère global) de toutes les surfaces sous un nœud.
static func subtree_aabb(node: Node) -> AABB:
	var box := AABB()
	var first := true
	var list: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		list.append(node)
	for mi: MeshInstance3D in list:
		var a: AABB = mi.global_transform * mi.get_aabb()
		box = a if first else box.merge(a)
		first = false
	return box


# --- Actions -----------------------------------------------------------------

## Remet les rotors sur AAA (réglages conservés) et éteint tout.
func reset(positions := "AAA") -> void:
	release_key()
	enigma.set_positions(positions)
	for i in 3:
		_rotor_steps[i] = enigma.get_positions().unicode_at(i) - 65
		_set_rotor_angle(i, _rotor_steps[i], false)
	_update_ring_angles(false)
	positions_changed.emit(enigma.get_positions())


## Applique un ensemble de réglages ; rien n'est modifié si l'un d'eux est invalide.
## Clés : rotors (PackedStringArray), reflector, rings ("AAA"), positions ("AAA"),
## ukw_d ("AC BZ …"), plugboard ("AV BS …"), greek, greek_ring, greek_position, uhr,
## uhr_position. Renvoie un message d'erreur ou "".
func apply_settings(st: Dictionary) -> String:
	return _configure(st, true)


func validate_settings(st: Dictionary) -> String:
	return _configure(st, false)


func _configure(st: Dictionary, apply: bool) -> String:
	var rotors: PackedStringArray = st.get("rotors", enigma.rotor_names)
	if rotors.size() != 3 or rotors[0] == rotors[1] or rotors[0] == rotors[2] or rotors[1] == rotors[2]:
		return "Chaque rotor ne peut être utilisé qu'une fois."
	for r in rotors:
		if not EnigmaMachine.ROTORS.has(r):
			return "Rotor inconnu : %s" % r
	for key in ["rings", "positions"]:   # un lien peut être mal recopié
		var three: String = st.get(key, "AAA")
		if three.length() != 3 or EnigmaMachine.letters_only(three) != three:
			return "Bagues et positions : trois lettres de A à Z."
	for key in ["greek_ring", "greek_position"]:
		var one: String = st.get(key, "A")
		if one.length() != 1 or EnigmaMachine.letters_only(one) != one:
			return "4e rotor : bague et position d'une lettre de A à Z."
	var greek: String = st.get("greek", enigma.greek_name)
	var reflector: String = st.get("reflector", enigma.reflector_name)
	var err := EnigmaMachine.validate_configuration(greek, reflector)
	if err != "":
		return err
	var ukw: String = st.get("ukw_d", enigma.get_ukw_d_wiring())
	err = EnigmaMachine.validate_ukw_d_wiring(ukw)
	if err != "":
		return "Réflecteur D : " + err
	var plugs: String = st.get("plugboard", enigma.get_plugboard())
	err = EnigmaMachine.validate_pairs(plugs, 13)
	if err != "":
		return "Tableau de connexions : " + err
	var uhr_value = st.get("uhr", enigma.uhr_enabled)   # booléen, ou texte depuis --settings
	var uhr: bool = uhr_value in ["1", "true", "oui"] if uhr_value is String else bool(uhr_value)
	var uhr_pos := int(st.get("uhr_position", enigma.uhr_position))
	if uhr and plugs.split(" ", false).size() != 10:
		return "L'Uhr demande exactement 10 paires de fiches."
	if uhr_pos < 0 or uhr_pos > 39:
		return "Position de l'Uhr : de 00 à 39."
	if not apply:
		return ""
	release_key()
	enigma.set_rotors(rotors)
	enigma.set_rings(st.get("rings", enigma.get_rings()))
	enigma.set_greek(greek)
	enigma.set_greek_ring(st.get("greek_ring", enigma.get_greek_ring()))
	enigma.set_greek_position(st.get("greek_position", enigma.get_greek_position()))
	enigma.set_ukw_d_wiring(ukw)
	enigma.set_reflector(reflector)
	enigma.set_plugboard(plugs)
	enigma.set_uhr(uhr, uhr_pos)
	_update_ring_angles(true)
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


## Échange les rotors de deux emplacements : chacun garde sa bague et la lettre de sa
## fenêtre. Les modèles 3D changent de place (animation laissée à rotor_handling.gd).
func swap_slots(a: int, b: int) -> void:
	if a == b:
		return
	var names := enigma.rotor_names.duplicate()
	var rings := enigma.get_rings()
	var pos := enigma.get_positions()
	var tmp := names[a]
	names[a] = names[b]
	names[b] = tmp
	rings = _swap_chars(rings, a, b)
	pos = _swap_chars(pos, a, b)
	var m := slot_model[a]
	slot_model[a] = slot_model[b]
	slot_model[b] = m
	var st := _rotor_steps[a]
	_rotor_steps[a] = _rotor_steps[b]
	_rotor_steps[b] = st
	for s in 3:
		_rotor_pivots[s] = _model_pivots[slot_model[s]]
	apply_settings({"rotors": names, "rings": rings, "positions": pos})


## Position de repos (dans le repère de la machine) du support d'un modèle à son emplacement.
func carrier_rest(model: int) -> Vector3:
	return Vector3(slot_x[slot_model.find(model)] - _model_home[model], 0, 0)


## Centre (repère global) du rotor d'un modèle, où qu'il soit.
func model_center(model: int) -> Vector3:
	return _model_pivots[model].global_position


static func _swap_chars(s: String, a: int, b: int) -> String:
	var chars := []
	for ch in s:
		chars.append(ch)
	var t = chars[a]
	chars[a] = chars[b]
	chars[b] = t
	return "".join(chars)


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


## Relève davantage le couvercle ouvert (pour sortir un rotor ou le réflecteur), ou le ramène.
func set_lid_raised(raised: bool) -> void:
	if _lid_pivot == null or _lid_closed:
		return
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_lid_pivot, "rotation:x", LID_RAISED_ANGLE if raised else LID_OPEN_ANGLE, LID_TIME * 0.7)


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


## Tourne la manette d'alimentation (0 : hell, 1 : dunkel, 2 : aus, 3 : Sammler).
func set_power_position(p: int, animate := true) -> void:
	p = clampi(p, 0, POWER_POSITIONS.size() - 1)
	power_position = p
	if _power_pivot:
		var target := Basis(_power_axis, deg_to_rad(POWER_POSITIONS[p].angle))
		if animate:
			var from := _power_pivot.basis.get_rotation_quaternion()
			var to := target.get_rotation_quaternion()
			var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(t: float): _power_pivot.basis = Basis(from.slerp(to, t)), 0.0, 1.0, POWER_TIME)
			_sound("detent")
		else:
			_power_pivot.basis = target
	power_changed.emit(p)
	if animate:
		show_hint("Alimentation : %s" % POWER_POSITIONS[p].label, 2.0)


## Luminosité des lampes selon la manette (0 : éteintes).
func power_level() -> float:
	return POWER_POSITIONS[power_position].level


func power_label() -> String:
	return POWER_POSITIONS[power_position].label


## Affiche une consigne en bas de l'écran ; `seconds` > 0 l'efface ensuite.
var _hint_serial := 0

func show_hint(text: String, seconds := 0.0) -> void:
	_hint_serial += 1
	hint_changed.emit(text)
	if seconds > 0.0:
		var serial := _hint_serial
		await get_tree().create_timer(seconds).timeout
		if serial == _hint_serial:
			hint_changed.emit("")


func _show_positions(positions: String) -> void:
	enigma.set_positions(positions)
	for i in 3:
		var target := positions.unicode_at(i) - 65
		var delta := posmod(target - posmod(_rotor_steps[i], 26), 26)
		_rotor_steps[i] += delta
		_set_rotor_angle(i, _rotor_steps[i], true)
	positions_changed.emit(enigma.get_positions())


## Vrai si la frappe est possible : machine accessible, rotors et réflecteur en place.
func can_type() -> bool:
	if locked or box_closed:
		return false
	if rotor_handling and rotor_handling.busy():
		return false
	if reflector_wiring and reflector_wiring.busy():
		return false
	return true


## Enfonce une touche : les rotors avancent, puis la lampe s'allume.
func press_key(letter: String) -> String:
	letter = letter.to_upper()
	if _held_letter != "" or not _keys.has(letter):
		return ""
	_held_letter = letter
	_move_key(letter, true)
	_sound("key_down")
	var out := _advance(letter)
	_light_lamp(out)
	key_pressed.emit(letter, out)
	positions_changed.emit(enigma.get_positions())
	return out


# Les trois temps d'une frappe, séparés pour le ralenti (slow_motion.gd).

func slow_press(letter: String, time: float) -> void:
	_held_letter = letter
	_move_key(letter, true, time)
	_sound("key_down")


func slow_advance() -> String:
	return _advance(_held_letter)


func slow_light(out: String) -> void:
	_light_lamp(out)
	key_pressed.emit(_held_letter, out)
	positions_changed.emit(enigma.get_positions())


func key_center(letter: String) -> Vector3:
	return _keys[letter].global_transform * _keys[letter].get_aabb().get_center()


func lamp_center(letter: String) -> Vector3:
	var lamp: MeshInstance3D = _lamps[letter][0]
	return lamp.global_transform * lamp.get_aabb().get_center()


## Fait avancer le basculeur et les rotors, et chiffre la lettre.
func _advance(letter: String) -> String:
	var before := enigma.get_positions()
	if rocker:
		rocker.press()
	var out := enigma.press_key(letter)
	var after := enigma.get_positions()
	var moved := 0
	for i in 3:
		var delta := posmod(after.unicode_at(i) - before.unicode_at(i), 26)
		if delta > 0:
			_rotor_steps[i] += delta
			_set_rotor_angle(i, _rotor_steps[i], true)
			moved += 1
	if moved > 0:
		_sound("rotor_step", -4.0 + 2.0 * (moved - 1))   # double pas : plus fort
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
	if rocker:
		rocker.release()
	_sound("key_up")
	key_released.emit()


func _sound(name: String, volume_db := 0.0) -> void:
	if sfx:
		sfx.play(name, volume_db)


## Frappe automatique (démo, captures, messages historiques) : chaque lettre est tenue
## `hold` secondes. stop_auto_type() l'interrompt.
var auto_typing := false
var _typing_run := 0   # change à chaque départ ou arrêt : une frappe dépassée s'interrompt


func stop_auto_type() -> void:
	if not auto_typing:
		return
	_typing_run += 1
	auto_typing = false
	release_key()


func auto_type(text: String, interval := 0.6, hold := 0.35) -> void:
	stop_auto_type()   # une seule frappe à la fois
	release_key()
	_typing_run += 1
	var run := _typing_run
	auto_typing = true
	for ch in text.to_upper():
		if run != _typing_run:
			return
		if not _keys.has(ch):
			await get_tree().create_timer(interval).timeout
			continue
		press_key(ch)
		await get_tree().create_timer(hold).timeout
		if run != _typing_run:
			return
		release_key()
		await get_tree().create_timer(maxf(interval - hold, 0.05)).timeout
	if run == _typing_run:
		auto_typing = false


## Chiffre un texte d'un coup, sans animer chaque touche : le ruban reçoit chaque lettre,
## puis les rotors tournent jusqu'à leur nouvelle position. Renvoie le texte chiffré.
func type_text(text: String) -> String:
	stop_auto_type()
	release_key()
	var letters := EnigmaMachine.letters_only(text)
	if letters == "":
		return ""
	var before := enigma.get_positions()
	var out := ""
	for ch in letters:
		var o := enigma.press_key(ch)
		out += o
		key_pressed.emit(ch, o)
	var after := enigma.get_positions()
	# Chaque rotor va au plus court vers sa nouvelle lettre (les tours complets ne se
	# voient pas).
	for i in 3:
		_rotor_steps[i] += posmod(after.unicode_at(i) - before.unicode_at(i), 26)
		_set_rotor_angle(i, _rotor_steps[i], true)
	_sound("rotor_step")
	positions_changed.emit(after)
	return out


# --- Lampes d'essai ---------------------------------------------------------

## Test des lampes : tant qu'il est tenu, toutes les lampes et la lampe d'essai s'allument.
func set_lamp_test(on: bool) -> void:
	_test_hold = on
	_refresh_lamp_targets()
	if on and power_level() == 0.0:
		show_hint("Alimentation coupée : tournez la manette du couvercle (clic ou F11).", 3.0)


## Test des câbles : chaque câble branché allume à son tour la lampe d'essai et les lampes
## de ses deux lettres, comme un testeur de continuité.
func run_cable_test() -> void:
	if _cable_test_running:
		return
	var pairs := enigma.get_plugboard().split(" ", false)
	if power_level() == 0.0:
		show_hint("Alimentation coupée : tournez la manette du couvercle (clic ou F11).", 3.0)
		return
	if pairs.is_empty():
		show_hint("Test des câbles : aucun câble branché.", 2.5)
		return
	_cable_test_running = true
	for p in pairs:
		show_hint("Test des câbles : %s–%s" % [p[0], p[1]])
		for b in [_test_lamps.get("cable")] + _lamps[p[0]] + _lamps[p[1]]:
			if b:
				_lamp_targets[b] = 1.0
		await get_tree().create_timer(CABLE_TEST_ON).timeout
		_refresh_lamp_targets()
		await get_tree().create_timer(CABLE_TEST_OFF).timeout
	_cable_test_running = false
	show_hint("Test des câbles : %d câble(s) en bon état." % pairs.size(), 2.5)


# --- Entrées -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# Avant tout filtre : une touche tenue remonte toujours, même avec Ctrl enfoncé.
	if event is InputEventKey and not event.pressed and _held_keycode != KEY_NONE \
			and event.physical_keycode == _held_keycode:
		release_key()
		get_viewport().set_input_as_handled()
		return
	if locked or box_closed:
		return
	if event is InputEventKey and (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
		return   # raccourcis (Ctrl+V, Ctrl+C : main.gd)
	if event is InputEventKey and event.pressed and not event.echo and typing_enabled:
		var ch := String.chr(event.unicode).to_upper() if event.unicode > 0 else ""
		if ch.length() == 1 and _keys.has(ch) and _held_letter == "":
			if can_type():
				if not (slow_motion and slow_motion.take(ch)):
					press_key(ch)
					_held_keycode = event.physical_keycode
			else:
				show_hint("Remettez d'abord le rotor ou le réflecteur en place (double-clic ou Échap).", 2.5)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _drag_owner:
		_drag_owner.drag_motion(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_on_left_press(event)
		elif _drag_owner:
			var owner := _drag_owner
			_drag_owner = null
			owner.drag_release(event.position)
			get_viewport().set_input_as_handled()
		elif _test_hold:
			set_lamp_test(false)
			get_viewport().set_input_as_handled()
		elif _held_by_mouse:
			release_key()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var hit := _pick(event.position)
		if hit == null:
			return
		var d := 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
		match hit.get_meta("kind"):
			"rotor":
				if rotor_handling == null or not rotor_handling.busy():
					turn_rotor(hit.get_meta("index"), d)
				get_viewport().set_input_as_handled()
			"rotor_ring":
				rotor_handling.turn_ring(d)
				get_viewport().set_input_as_handled()
			"power":
				set_power_position(power_position - d)
				get_viewport().set_input_as_handled()


func _on_left_press(event: InputEventMouseButton) -> void:
	var hit := _pick(event.position)
	if hit == null:
		return
	var handled := true
	match hit.get_meta("kind"):
		"key":
			if _held_letter == "":
				if can_type():
					if not (slow_motion and slow_motion.take(hit.get_meta("letter"))):
						press_key(hit.get_meta("letter"))
						_held_by_mouse = true
				else:
					show_hint("Remettez d'abord le rotor ou le réflecteur en place (double-clic ou Échap).", 2.5)
		"socket":
			if plugboard and not door_closed:
				if plugboard.press(hit.get_meta("letter"), event.position):
					_drag_owner = plugboard
		"rotor", "rotor_ring":
			if rotor_handling:
				var slot: int = hit.get_meta("index") if hit.get_meta("kind") == "rotor" \
					else slot_model.find(hit.get_meta("model"))
				if rotor_handling.press(slot, event.position, event.double_click):
					_drag_owner = rotor_handling
		"reflector":
			if reflector_wiring and event.double_click:
				reflector_wiring.toggle()
		"ukw_socket":
			if reflector_wiring:
				reflector_wiring.socket_clicked(hit.get_meta("letter"))
		"power":
			set_power_position((power_position + 1) % POWER_POSITIONS.size())
		"lamp_test":
			set_lamp_test(true)
		"cable_test":
			run_cable_test()
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


## Objet 3D cliquable sous la souris (touche, rotor, douille…), ou null.
func _pick(screen_pos: Vector2) -> Object:
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 5.0
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	if hit and hit.collider.has_meta("kind") and hit.collider.is_visible_in_tree():
		return hit.collider
	return null


## Lettre de la douille du tableau de connexions sous la souris, ou "".
func socket_at(screen_pos: Vector2) -> String:
	var hit := _pick(screen_pos)
	if hit and hit.get_meta("kind") == "socket":
		return hit.get_meta("letter")
	return ""


# --- Animation ---------------------------------------------------------------

func _move_key(letter: String, down: bool, time := KEY_TIME) -> void:
	var key: Node3D = _keys[letter]
	if _key_tweens.has(letter) and _key_tweens[letter].is_valid():
		_key_tweens[letter].kill()
	var target: Vector3 = _key_rest[letter] + (Vector3.DOWN * KEY_TRAVEL if down else Vector3.ZERO)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(key, "position", target, time)
	_key_tweens[letter] = tw


func _set_rotor_angle(i: int, steps: int, animate: bool) -> void:
	var model := slot_model[i]
	var angle: float = ROTOR_DIRECTION * (steps - ROTOR_ZERO_LETTER[model]) * TAU / 26.0
	var pivot := _model_pivots[model]
	if _rotor_tweens[model] and _rotor_tweens[model].is_valid():
		_rotor_tweens[model].kill()
	if animate:
		var tw := create_tween().set_trans(step_curve()).set_ease(Tween.EASE_OUT)
		tw.tween_property(pivot, "rotation:x", angle, step_time())
		_rotor_tweens[model] = tw
	else:
		pivot.rotation.x = angle


## Durée et courbe d'un cran : ralenties dans la vue en coupe, sauf en frappe automatique.
func step_time() -> float:
	return slow_step if slow_step > 0.0 and not auto_typing else ROTOR_STEP_TIME


func step_curve() -> Tween.TransitionType:
	return Tween.TRANS_BACK if step_time() == ROTOR_STEP_TIME else Tween.TRANS_SINE


## Chaque bague porte les encoches du rotor qu'elle équipe.
func _update_notches() -> void:
	for s in _ring_notches.size():
		_ring_notches[slot_model[s]].show_letters(EnigmaMachine.ROTORS[enigma.rotor_names[s]].notches)


## Le corps de chaque rotor est décalé de sa bague par rapport à la bague à lettres.
func _update_ring_angles(animate: bool) -> void:
	_update_notches()
	var rings := enigma.get_rings()
	for s in 3:
		var model := slot_model[s]
		var core := _model_cores[model]
		var ring := rings.unicode_at(s) - 65
		# Bague dans [-12, 13] : le corps tourne par le chemin le plus court.
		var target := -ROTOR_DIRECTION * ring * TAU / 26.0
		target = core.rotation.x + wrapf(target - core.rotation.x, -PI, PI)
		if _core_tweens[model] and _core_tweens[model].is_valid():
			_core_tweens[model].kill()
		if animate and not is_equal_approx(target, core.rotation.x):
			var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(core, "rotation:x", target, ROTOR_STEP_TIME)
			_core_tweens[model] = tw
		else:
			core.rotation.x = target


func _light_lamp(letter: String) -> void:
	_lit_letter = letter
	_refresh_lamp_targets()
	if letter == "":
		return
	if power_level() == 0.0:
		return
	var c: Vector3 = _lamps[letter][0].get_aabb().get_center()
	_lamp_light.position = c + Vector3(0, 0.015, 0)
	_window_glow.position = Vector3(c.x, LID_WINDOW_Y, c.z)


## Lampes à allumer : la lettre chiffrée, ou toutes pendant le test des lampes.
func _refresh_lamp_targets() -> void:
	for b in _lamp_targets:
		_lamp_targets[b] = 0.0
	if _test_hold:
		for letter in _lamps:
			for b in _lamps[letter]:
				_lamp_targets[b] = 1.0
		_lamp_targets[_test_lamps.get("lamp")] = 1.0
	elif _lit_letter != "":
		for b in _lamps[_lit_letter]:
			_lamp_targets[b] = 1.0


## Inertie des ampoules : elles montent et descendent en quelques centièmes de seconde.
## La lumière suit la lampe de la lettre ; le halo de la fenêtre n'existe que couvercle fermé.
func _process(delta: float) -> void:
	var level_power := power_level()
	var brightest := 0.0
	for b: MeshInstance3D in _lamp_targets.keys():
		if b == null:
			_lamp_targets.erase(b)
			continue
		var target: float = _lamp_targets[b] * level_power
		var level: float = _lamp_levels.get(b, 0.0)
		var tau := LAMP_RISE if target > level else LAMP_FALL
		level = lerpf(level, target, 1.0 - exp(-delta / tau))
		if target == 0.0 and level < 0.01:
			level = 0.0
		_lamp_levels[b] = level
		if level == 0.0:
			b.material_override = null
			if _lamp_targets[b] == 0.0:
				_lamp_targets.erase(b)
				_lamp_levels.erase(b)
			continue
		var mat: StandardMaterial3D = _lamp_materials.get(b)
		if mat == null:
			mat = StandardMaterial3D.new()
			mat.emission_enabled = true
			mat.emission = LAMP_COLOR
			_lamp_materials[b] = mat
		mat.albedo_color = LAMP_OFF_COLOR.lerp(LAMP_COLOR, minf(level * 1.5, 1.0))
		mat.emission_energy_multiplier = 6.0 * level
		b.material_override = mat
		brightest = maxf(brightest, level)
	var letter_level := 0.0
	if _lit_letter != "":
		letter_level = _lamp_levels.get(_lamps[_lit_letter][0], 0.0)
	if _test_hold:
		_lamp_light.position = Vector3(0, 0.12, 0.02)
		_lamp_light.omni_range = 0.16
	else:
		_lamp_light.omni_range = 0.05 if _lid_closed else 0.04
	_lamp_light.light_energy = (0.5 if _lid_closed else 0.35) * (brightest if _test_hold else letter_level)
	_lamp_light.visible = _lamp_light.light_energy > 0.001
	_window_glow.visible = letter_level > 0.001 and _lid_closed and not _test_hold
	_glow_material.albedo_color = Color(LAMP_COLOR * 1.6, letter_level)
