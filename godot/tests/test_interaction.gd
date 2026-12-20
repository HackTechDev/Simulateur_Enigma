# Test d'interaction (étapes 4 à 6) : simule de vrais événements souris et clavier dans la scène.
# Nécessite un affichage (pas --headless) car on projette des points 3D à l'écran.
# Lancer : Godot --path godot --script res://tests/test_interaction.gd
extends SceneTree

var _passed := 0
var _failed := 0
var main: Node3D
var ctrl: Node
var cam: Camera3D


func _init() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	ctrl = main.get_node("MachineController")
	cam = main.get_node("OrbitCamera")
	_run.call_deferred()


func _run() -> void:
	await _frames(10)
	var outputs := []
	ctrl.key_pressed.connect(func(i, o): outputs.append(i + o))

	print("Clavier physique")
	await _key("h", true)
	check("touche H enfoncée", ctrl._held_letter, "H")
	check("lampe allumée", ctrl._lit_letter, "I")      # I-II-III, B, AAA : H -> I
	check("fenêtres AAB", ctrl.enigma.get_positions(), "AAB")
	await _key("e", true)
	check("deuxième touche ignorée tant que H est tenue", ctrl._held_letter, "H")
	await _key("e", false)
	await _key("h", false)
	check("touche relâchée", ctrl._held_letter, "")
	check("lampe éteinte", ctrl._lit_letter, "")
	check("la touche remonte", ctrl._keys["H"].position.is_equal_approx(ctrl._key_rest["H"]), true)

	print("Souris")
	var yaw_before: float = cam.yaw_deg
	var q_pos := cam.unproject_position(_key_cap("Q"))
	await _click(q_pos, true)
	check("clic sur Q : touche enfoncée", ctrl._held_letter, "Q")
	await _drag(Vector2(80, 0))
	check("glisser depuis une touche ne tourne pas la caméra", cam.yaw_deg, yaw_before)
	await _click(q_pos, false)
	check("relâcher : touche remonte", ctrl._held_letter, "")
	await _click(Vector2(60, 300), true)       # dans le vide (bord gauche de l'écran)
	check("clic dans le vide : aucune touche", ctrl._held_letter, "")
	await _drag(Vector2(80, 0))
	await _click(Vector2(140, 300), false)
	check("glisser dans le vide tourne la caméra", cam.yaw_deg != yaw_before, true)

	print("Fermeture de la fenêtre")
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await _frames(2)
	check("la croix ouvre la confirmation", main.quit_dialog.visible, true)
	check("frappe bloquée pendant la confirmation", ctrl.typing_enabled, false)
	main.quit_dialog.get_cancel_button().pressed.emit()
	await _frames(2)
	check("Annuler ferme la boîte", main.quit_dialog.visible, false)
	check("frappe rétablie", ctrl.typing_enabled, true)
	check("le simulateur tourne toujours", is_instance_valid(main) and main.is_inside_tree(), true)

	print("Remise à zéro (F4)")
	await _key_code(KEY_F4)
	check("fenêtres revenues à AAA", ctrl.enigma.get_positions(), "AAA")
	check("lettres reçues : H->I puis Q", outputs.size() == 2 and outputs[0] == "HI" and outputs[1][0] == "Q", true)

	print("Molette sur un rotor (étape 5)")
	var dist_before: float = cam.distance
	var mid: Vector3 = ctrl._rotor_pivots[1].global_position + Vector3(0, 0.03, 0)
	await _wheel(cam.unproject_position(mid), MOUSE_BUTTON_WHEEL_UP)
	check("molette sur le rotor du milieu : AAA -> ABA", ctrl.enigma.get_positions(), "ABA")
	check("la caméra n'a pas zoomé", cam.distance, dist_before)
	await _wheel(cam.unproject_position(mid), MOUSE_BUTTON_WHEEL_DOWN)
	await _wheel(cam.unproject_position(mid), MOUSE_BUTTON_WHEEL_DOWN)
	check("deux crans en arrière : AZA", ctrl.enigma.get_positions(), "AZA")
	await _wheel(Vector2(60, 300), MOUSE_BUTTON_WHEEL_UP)
	check("molette dans le vide : zoom", cam.distance != dist_before, true)

	print("Câbles du tableau de connexions (étape 5)")
	cam.target = Vector3(0, 0.05, 0.12)
	cam.yaw_deg = 0
	cam.pitch_deg = -10
	cam.distance = 0.45
	cam._apply()
	await _frames(4)
	var pb: Node = main.get_node("Plugboard")
	await _socket("A")
	check("1er clic sur A : douille sélectionnée", pb._selected, "A")
	await _socket("V")
	check("2e clic sur V : câble AV", ctrl.enigma.get_plugboard(), "AV")
	check("un câble 3D", pb._cables.size(), 1)
	await _socket("Q")
	await _socket("P")
	check("câble PQ ajouté", ctrl.enigma.get_plugboard(), "AV PQ")
	await _socket("V")
	check("clic sur V câblée : câble AV retiré", ctrl.enigma.get_plugboard(), "PQ")
	check("un câble 3D restant", pb._cables.size(), 1)
	check("le câble suit les réglages", ctrl.apply_settings({"plugboard": "AB CD EF"}), "")
	check("trois câbles 3D", pb._cables.size(), 3)

	print("Réglages (étape 5)")
	check("rotor en double refusé", ctrl.apply_settings({"rotors": PackedStringArray(["I", "I", "III"])}) != "", true)
	check("fiche en double refusée", ctrl.apply_settings({"plugboard": "AB AC"}) != "", true)
	check("réglages inchangés après refus", ctrl.enigma.get_plugboard(), "AB CD EF")
	check("Barbarossa appliqué", ctrl.apply_settings({"rotors": PackedStringArray(["II", "IV", "V"]),
		"rings": "BUL", "positions": "BLA", "reflector": "B",
		"plugboard": "AV BS CG DL FU HZ IN KM OW RX"}), "")
	check("déchiffrement EDPUD -> AUFKL", ctrl.enigma.encode("EDPUD"), "AUFKL")
	await _key_code(KEY_F1)
	var hud: Node = main.get_node("Hud")
	check("F1 ouvre le panneau", hud.settings.visible, true)
	var pos_before: String = ctrl.enigma.get_positions()
	await _key("h", true)
	await _key("h", false)
	check("panneau ouvert : les lettres ne tapent pas", ctrl.enigma.get_positions(), pos_before)
	hud.settings.toggle(false)
	check("panneau fermé : frappe réactivée", ctrl.typing_enabled, true)

	print("Couvercle (F5)")
	await _key_code(KEY_F5)
	check("couvercle fermé", ctrl.is_lid_closed(), true)
	await _seconds(0.9)
	check("couvercle tourné de 45°", is_equal_approx(ctrl._lid_pivot.rotation.x, deg_to_rad(45.0)), true)
	await _key_code(KEY_F5)
	check("couvercle rouvert", ctrl.is_lid_closed(), false)

	print("Volet des rotors (F9)")
	check("volet séparé du couvercle", ctrl._cover_pivot != null and ctrl._cover_pivot.get_child_count() == 4, true)
	await _seconds(0.9)   # le couvercle finit de se rouvrir
	var cover_part: Node3D = ctrl._cover_pivot.get_child(0)
	var cover_before := cover_part.global_position
	await _key_code(KEY_F9)
	check("volet fermé", ctrl.is_rotor_cover_closed(), true)
	await _seconds(0.7)
	check("volet tourné de 32°", is_equal_approx(ctrl._cover_pivot.rotation.x, deg_to_rad(32.0)), true)
	await _key_code(KEY_F5)
	await _seconds(0.9)
	check("le volet suit le couvercle", cover_part.global_position.distance_to(cover_before) > 0.02, true)
	await _key_code(KEY_F5)
	await _key_code(KEY_F9)
	await _seconds(0.7)
	check("volet rouvert", ctrl.is_rotor_cover_closed() == false and is_zero_approx(ctrl._cover_pivot.rotation.x), true)
	check("volet revenu en place", cover_part.global_position.is_equal_approx(cover_before), true)

	print("Finitions (étape 6)")
	var keyshaft: MeshInstance3D = ctrl._keys["A"]
	check("matériaux de finition appliqués", keyshaft.get_surface_override_material(0) != null, true)
	var sfx: Node = main.get_node("Sfx")
	check("7 bruitages synthétisés", sfx._streams.size(), 7)
	await _key_code(KEY_F8)
	check("F8 coupe le son", sfx.enabled, false)
	await _key_code(KEY_F8)
	check("F8 rétablit le son", sfx.enabled, true)

	print("Vue éclatée (F6) et fiches")
	var ex: Node = main.get_node("Exploded")
	var rotor_root: Node3D = ctrl._rotor_pivots[1]
	var rest := rotor_root.position
	await _key_code(KEY_F6)
	await _seconds(1.6)
	check("F6 : vue éclatée", ex.exploded, true)
	check("le rotor du milieu s'est élevé", rotor_root.position.y > rest.y + 0.15, true)
	var pos_ex: String = ctrl.enigma.get_positions()
	await _key("h", true)
	await _key("h", false)
	check("vue éclatée : la frappe est suspendue", ctrl.enigma.get_positions(), pos_ex)
	var rotor_screen := cam.unproject_position(rotor_root.global_position + Vector3(0, 0.03, 0))
	var mv := InputEventMouseMotion.new()
	mv.position = rotor_screen
	mv.global_position = rotor_screen
	root.push_input(mv)
	await _frames(4)
	check("survol : rotor du milieu", ex.hovered_label(), "Rotor du milieu")
	check("survol : surbrillance", ex._entries[ex._hover].meshes[0].material_overlay != null, true)
	await _click(rotor_screen, true)
	await _click(rotor_screen, false)
	var hud2: Node = main.get_node("Hud")
	check("clic : fiche ouverte", hud2.info.visible, true)
	check("clic : fiche des rotors", hud2.info.current_sheet(), "rotors")
	await _key_code(KEY_F7)
	check("F7 ferme la fiche", hud2.info.visible, false)
	await _key_code(KEY_F6)
	await _seconds(1.6)
	check("F6 : retour à la machine", ex.exploded, false)
	check("le rotor est revenu en place", rotor_root.position.is_equal_approx(rest), true)
	await _key("h", true)
	await _key("h", false)
	check("frappe rétablie", ctrl.enigma.get_positions() != pos_ex, true)

	print("\n%d réussis, %d échoués" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(name: String, got, expected) -> void:
	if got == expected:
		_passed += 1
		print("  OK    ", name)
	else:
		_failed += 1
		print("  ÉCHEC ", name, "\n        obtenu  : ", got, "\n        attendu : ", expected)


## Point le plus haut de la tige (le capuchon), en coordonnées monde.
func _key_cap(letter: String) -> Vector3:
	var k: MeshInstance3D = ctrl._keys[letter]
	var b := k.global_transform * k.get_aabb()
	return Vector3(b.get_center().x, b.end.y - 0.004, b.get_center().z)


func _seconds(t: float) -> void:
	await create_timer(t).timeout


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(ch: String, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.pressed = pressed
	e.unicode = ch.unicode_at(0) if pressed else 0
	e.keycode = OS.find_keycode_from_string(ch.to_upper())
	e.physical_keycode = e.keycode
	root.push_input(e)
	await _frames(8)


func _key_code(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.pressed = pressed
		e.keycode = code
		e.physical_keycode = code
		root.push_input(e)
	await _frames(4)


var _mouse := Vector2.ZERO

func _click(pos: Vector2, pressed: bool) -> void:
	_mouse = pos
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(e)
	await _frames(8)


func _wheel(pos: Vector2, button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = pos
	e.global_position = pos
	root.push_input(e)
	await _frames(4)


## Clique (appui + relâchement) sur la face avant d'une douille.
func _socket(letter: String) -> void:
	var pb: Node = main.get_node("Plugboard")
	var c: Vector3 = pb.machine_root.global_transform * pb._sockets[letter]
	var p := cam.unproject_position(c + Vector3(0, 0, 0.009))
	await _click(p, true)
	await _click(p, false)


func _drag(delta: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	_mouse += delta
	e.position = _mouse
	e.global_position = _mouse
	e.relative = delta
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e)
	await _frames(4)
