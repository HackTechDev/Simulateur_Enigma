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

	print("Accessoires et variantes (panneau F1)")
	var panel: Node = hud.settings
	panel.toggle(true)
	check("section repliée, aucun accessoire", [panel._extras.visible, panel._extras_button.text], [false, "+ Accessoires et variantes (aucun)"])
	panel._extras_button.pressed.emit()
	check("section dépliée, position de l'Uhr masquée", [panel._extras.visible, panel._uhr_row.visible], [true, false])
	panel._uhr_check.button_pressed = true
	panel._uhr_spin.value = 7
	panel._apply()
	check("Uhr activée avec dix câbles", [ctrl.enigma.uhr_enabled, ctrl.enigma.uhr_position, panel._uhr_row.visible], [true, 7, true])
	panel._extras_button.pressed.emit()
	check("section repliée : l'Uhr active est signalée", panel._extras_button.text, "+ Accessoires et variantes (actif : Uhr)")
	panel._plug_edit.text = "AV BS"
	panel._plug_edit.text_changed.emit("AV BS")
	check("Uhr : rappel des dix câbles", panel._uhr_note.text.contains("2 actuellement"), true)
	panel._uhr_check.button_pressed = false
	panel._apply()
	check("Uhr désactivée", ctrl.enigma.uhr_enabled, false)
	panel._greek_opt.select(1)
	panel._on_greek_selected(1)
	panel._apply()
	check("4e rotor : le réflecteur mince suit", [ctrl.enigma.greek_name, ctrl.enigma.reflector_name], ["Beta", "B mince"])
	panel._greek_opt.select(0)
	panel._on_greek_selected(0)
	panel._apply()
	check("sans 4e rotor : réflecteur B", [ctrl.enigma.greek_name, ctrl.enigma.reflector_name], ["", "B"])
	panel._reflector_opt.select(3)
	panel._on_reflector_selected(3)
	check("réflecteur D : la section s'ouvre sur son câblage", [panel._extras.visible, panel._ukw_box.visible], [true, true])
	panel._show_extras(false)
	panel.toggle(false)

	print("Messages historiques et carnet de clés (panneau F1)")
	panel.toggle(true)
	panel._msg_opt.select(1)   # manuel de 1930 : réflecteur A
	panel._show_message()
	panel._load_message(true)
	check("message : machine réglée (réflecteur A, II I III)", [ctrl.enigma.reflector_name, " ".join(ctrl.enigma.rotor_names)], ["A", "II I III"])
	check("message : le panneau se ferme pour la frappe", panel.visible, false)
	var plug_board: Node = ctrl.plugboard
	check("message : les câbles se branchent avant la frappe", [plug_board.is_plugging(), ctrl.auto_typing], [true, false])
	await _key("h", true)
	await _key("h", false)
	await _frames(3)
	check("message : une touche termine le branchement sans taper", [plug_board.is_plugging(), ctrl.auto_typing, hud._input_text.contains("H")], [false, true, false])
	await _seconds(1.5)
	ctrl.stop_auto_type()
	await _seconds(0.4)
	check("message : frappe arrêtée", ctrl.auto_typing, false)
	check("message : le ruban montre le texte clair", hud._output_text.begins_with("FEIN"), true)
	panel.toggle(true)
	panel._sheet_list.select(0)
	panel._apply_day()
	var day0: Dictionary = panel._sheet[0]
	check("carnet : rotors du jour appliqués", ctrl.enigma.rotor_names, day0.rotors)
	check("carnet : fiches du jour appliquées", ctrl.enigma.get_plugboard(), day0.plugboard)
	check("carnet : panneau caché pendant le branchement", [panel.visible, plug_board.is_plugging()], [false, true])
	await _seconds(6.8)
	check("carnet : tous les câbles branchés, panneau revenu", [plug_board.is_plugging(), plug_board._leaving.size(),
		plug_board._cables.values().filter(func(c): return c.visible and c.position == Vector3.ZERO).size(), panel.visible],
		[false, 0, day0.plugboard.split(" ").size(), true])
	# Un seul câble change : les autres restent en place.
	plug_board.animate_changes = true
	var kept_pairs: PackedStringArray = day0.plugboard.split(" ")
	kept_pairs.remove_at(0)
	ctrl.set_plugboard(" ".join(kept_pairs))
	plug_board.animate_changes = false
	check("un câble retiré : les autres ne bougent pas", [plug_board.is_plugging(), plug_board._leaving.size(),
		plug_board._cables.values().all(func(c): return c.visible)], [true, 1, true])
	plug_board.finish_plugging()
	panel.toggle(false)
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA", "positions": "AAA",
		"reflector": "B", "plugboard": "", "greek": "", "uhr": false})
	hud.clear_tape()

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
	var rotor_root: Node3D = ctrl.rotor_carriers[ctrl.slot_model[1]]
	var rest := rotor_root.position
	await _key_code(KEY_F6)
	await _seconds(1.6)
	check("F6 : vue éclatée", ex.exploded, true)
	var inner: Array = DetailLevels._inner
	check("vue éclatée : pièces internes visibles de loin", inner.size() > 0 and inner.all(func(mi): return mi.visibility_range_end == 0.0 or mi.visibility_range_end > DetailLevels.INNER_RANGE), true)
	check("le rotor du milieu s'est élevé", rotor_root.position.y > rest.y + 0.15, true)
	var pos_ex: String = ctrl.enigma.get_positions()
	await _key("h", true)
	await _key("h", false)
	check("vue éclatée : la frappe est suspendue", ctrl.enigma.get_positions(), pos_ex)
	var rotor_screen := cam.unproject_position(ctrl.model_center(ctrl.slot_model[1]) + Vector3(0, 0.03, 0))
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
	check("clic : pièces du rotor écartées", ex.focused_label(), "Rotor du milieu")
	await _seconds(0.8)
	var wheel: Node3D = main.find_child("Black Letter Wheel Number %d" % (ctrl.slot_model[1] + 1), true, false)
	check("second niveau : la bague s'est écartée", wheel.position.distance_to(ex._part_rest[wheel]) > 0.01, true)
	await _key_code(KEY_F7)
	check("F7 ferme la fiche", hud2.info.visible, false)
	await _key_code(KEY_F6)
	await _seconds(1.6)
	check("F6 : retour à la machine", ex.exploded, false)
	check("retour : pièces internes de nouveau limitées", inner.all(func(mi): return mi.visibility_range_end <= DetailLevels.INNER_RANGE and mi.visibility_range_end > 0.0), true)
	check("le rotor est revenu en place", rotor_root.position.is_equal_approx(rest), true)
	check("second niveau refermé", wheel.position.is_equal_approx(ex._part_rest[wheel]), true)
	await _key("h", true)
	await _key("h", false)
	check("frappe rétablie", ctrl.enigma.get_positions() != pos_ex, true)
	await _hands_on()
	await _session()
	await _text()
	await _rocker()
	await _notches()
	await _cutaway()
	await _trace()
	await _help()
	await _tutorial()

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



## Manipulations dans la 3D (améliorations 8 à 14) : câbles et rotors à la souris, bague,
## réflecteur D, alimentation, lampes d'essai, coffret.
func _hands_on() -> void:
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA",
		"positions": "AAA", "reflector": "B", "plugboard": "", "greek": "", "uhr": false})
	var pb: Node = main.get_node("Plugboard")
	var rh: Node = main.get_node("RotorHandling")
	var rw: Node = main.get_node("ReflectorWiring")
	var box: Node = main.get_node("Box")

	print("Câble par glisser-déposer (10)")
	cam.target = Vector3(0, 0.05, 0.12)
	cam.yaw_deg = 0
	cam.pitch_deg = -10
	cam.distance = 0.45
	cam._apply()
	await _seconds(0.6)   # laisse finir les animations de l'étape précédente
	var sa := cam.unproject_position(pb._sockets["A"] + Vector3(0, 0, 0.009))
	var sl := cam.unproject_position(pb._sockets["L"] + Vector3(0, 0, 0.009))
	await _click(sa, true)
	await _drag((sl - sa) * 0.5)
	check("un câble suit la souris", pb._drag_node != null and pb._drag_node.get_child_count() > 0, true)
	await _drag((sl - sa) * 0.5)
	await _click(sl, false)
	check("glisser A -> L : câble AL", ctrl.enigma.get_plugboard(), "AL")
	var sp := cam.unproject_position(pb._sockets["P"] + Vector3(0, 0, 0.009))
	await _click(sl, true)
	await _drag((sp - sl) * 0.5)
	await _drag((sp - sl) * 0.5)
	await _click(sp, false)
	check("fiche L déplacée sur P : câble AP", ctrl.enigma.get_plugboard(), "AP")
	await _click(sp, true)
	await _drag(Vector2(0, 260))
	await _click(_mouse, false)
	check("fiche lâchée dans le vide : câble retiré", ctrl.enigma.get_plugboard(), "")

	print("Échange des rotors par glisser-déposer (9)")
	cam.target = Vector3(-0.02, 0.08, -0.07)
	cam.yaw_deg = 0
	cam.pitch_deg = -35
	cam.distance = 0.45
	cam._apply()
	await _frames(4)
	ctrl.apply_settings({"rings": "ABC", "positions": "DEF"})
	var p0 := cam.unproject_position(Vector3(ctrl.slot_x[0], 0.12, -0.07))
	var p2 := cam.unproject_position(Vector3(ctrl.slot_x[2], 0.12, -0.07))
	await _click(p0, true)
	await _drag((p2 - p0) * 0.5)
	check("le rotor glissé suit la souris", rh._dragging, true)
	await _drag((p2 - p0) * 0.5)
	await _click(p2, false)
	check("gauche et droite échangés : III II I", " ".join(ctrl.enigma.rotor_names), "III II I")
	check("chaque rotor garde sa bague", ctrl.enigma.get_rings(), "CBA")
	check("et sa lettre de fenêtre", ctrl.enigma.get_positions(), "FED")
	check("modèles 3D échangés", ctrl.slot_model, PackedInt32Array([2, 1, 0]))
	await _seconds(0.9)
	check("le rotor de gauche est à sa place",
		ctrl.model_center(ctrl.slot_model[0]).distance_to(Vector3(ctrl.slot_x[0], ctrl.ROTOR_AXIS_Y, ctrl.ROTOR_AXIS_Z)) < 0.001, true)
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA", "positions": "AAA"})

	print("Bague réglée sur le rotor sorti (8)")
	var pm := cam.unproject_position(Vector3(ctrl.slot_x[1], 0.12, -0.07))
	await _double_click(pm)
	await _seconds(1.2)
	check("double-clic : le rotor du milieu est sorti", rh.inspected_slot(), 1)
	var before: String = ctrl.enigma.get_positions()
	await _key("h", true)
	await _key("h", false)
	check("rotor sorti : pas de frappe", ctrl.enigma.get_positions(), before)
	var ring_screen := cam.unproject_position(ctrl.model_center(ctrl.slot_model[1]) + Vector3(0, 0.03, 0.02))
	await _wheel(ring_screen, MOUSE_BUTTON_WHEEL_UP)
	await _wheel(ring_screen, MOUSE_BUTTON_WHEEL_UP)
	check("molette : bague 03 (C)", ctrl.enigma.get_rings(), "ACA")
	check("la fenêtre tourne avec la bague", ctrl.enigma.get_positions(), "ACA")
	await _key_code(KEY_ESCAPE)
	await _seconds(1.2)
	check("Échap : rotor remis en place", rh.busy(), false)

	print("Câblage du réflecteur D (11)")
	var refl_screen := cam.unproject_position(Vector3(-0.09, 0.115, -0.07))
	# Réflecteur B : fermé, marqué de sa lettre ; on peut le sortir, pas le câbler (piste 49).
	var jumpers_shown := func(): return rw._jumpers.values().any(func(j): return j.visible)
	check("réflecteur B : couvercle, lettre B, pas de cavalier",
		[rw._cover.visible, rw._letter.visible, rw._letter.mesh.text, rw._letter_d.visible, jumpers_shown.call()], [true, true, "B", false, false])
	await _double_click(refl_screen)
	await _seconds(1.3)
	var fixed_wiring: String = ctrl.enigma.get_ukw_d_wiring()
	await _ukw_socket(rw, "A")
	check("réflecteur B sorti : pas de douille cliquable", [rw.is_out(), rw._pairs.size(), ctrl.enigma.get_ukw_d_wiring()], [true, 12, fixed_wiring])
	await _key_code(KEY_ESCAPE)
	await _seconds(1.3)
	ctrl.apply_settings({"reflector": "D"})
	check("réflecteur D : douilles et cavaliers montrés", [rw._cover.visible, rw._letter.visible, rw._letter_d.visible, jumpers_shown.call()], [false, false, true, true])
	await _double_click(refl_screen)
	await _seconds(1.3)
	check("double-clic : réflecteur sorti", rw.is_out(), true)
	await _ukw_socket(rw, "A")   # A est relié à C dans le câblage par défaut
	check("clic sur A câblée : cavalier retiré", rw._pairs.size(), 11)
	await _ukw_socket(rw, "A")
	await _ukw_socket(rw, "C")
	check("A puis C : 12 paires, câblage appliqué", ctrl.enigma.get_ukw_d_wiring().split(" ").size(), 12)
	var wired: String = ctrl.enigma.get_ukw_d_wiring()
	await _ukw_socket(rw, "A")
	await _ukw_socket(rw, "B")   # B est déjà câblée : son cavalier BZ est retiré
	await _key_code(KEY_ESCAPE)
	await _seconds(1.3)
	check("câblage incomplet abandonné, réflecteur remis", [rw.is_out(), ctrl.enigma.get_ukw_d_wiring()], [false, wired])
	ctrl.apply_settings({"reflector": "B"})

	print("Alimentation et lampes d'essai (12, 14)")
	await _key_code(KEY_F11)
	check("F11 : Batterie dunkel", ctrl.power_label(), "Batterie dunkel")
	await _key("h", true)
	await _seconds(0.3)
	var lamp: MeshInstance3D = ctrl._lamps[ctrl._lit_letter][0]
	check("lampe atténuée", ctrl._lamp_levels.get(lamp, 0.0) > 0.2 and ctrl._lamp_levels.get(lamp, 0.0) < 0.4, true)
	await _key("h", false)
	ctrl.press_key("H")
	await process_frame
	var rising: float = ctrl._lamp_levels.get(ctrl._lamps[ctrl._lit_letter][0], 0.0)
	check("allumage progressif", rising > 0.0 and rising < 0.3, true)
	ctrl.release_key()
	await _key_code(KEY_F11)
	check("F11 : aus", ctrl.power_level(), 0.0)
	var pos_off: String = ctrl.enigma.get_positions()
	await _key("h", true)
	await _seconds(0.2)
	check("sans courant : les rotors avancent", ctrl.enigma.get_positions() != pos_off, true)
	check("sans courant : aucune lampe", ctrl._lamp_levels.values().all(func(v): return v == 0.0), true)
	await _key("h", false)
	await _key_code(KEY_F11)
	await _key_code(KEY_F11)
	check("F11 deux fois : retour à Batterie hell", ctrl.power_position, 0)
	cam.target = Vector3(0, 0.1, 0.02)
	cam.yaw_deg = 0
	cam.pitch_deg = -60
	cam.distance = 0.4
	cam._apply()
	await _frames(4)
	var test_lamp: MeshInstance3D = ctrl._test_lamps["lamp"]
	var tl := cam.unproject_position(test_lamp.global_transform * test_lamp.get_aabb().get_center())
	await _click(tl, true)
	await _seconds(0.3)
	var lit := 0
	for letter in ctrl._lamps:
		if ctrl._lamp_levels.get(ctrl._lamps[letter][0], 0.0) > 0.5:
			lit += 1
	check("test des lampes : les 26 lampes allumées", lit, 26)
	await _click(tl, false)
	check("bouton relâché : test terminé", ctrl._test_hold, false)
	ctrl.set_plugboard("AB CD")
	var cable_lamp: MeshInstance3D = ctrl._test_lamps["cable"]
	await _click(cam.unproject_position(cable_lamp.global_transform * cable_lamp.get_aabb().get_center()), true)
	await _click(_mouse, false)
	# Le test alterne 0,45 s allumé et 0,15 s éteint : on guette l'allumage, la cadence
	# d'images variant d'une machine à l'autre.
	var seen := false
	var t0 := Time.get_ticks_msec()
	while not seen and Time.get_ticks_msec() - t0 < 1000:
		await process_frame
		seen = ctrl._lamp_levels.get(cable_lamp, 0.0) > 0.5
	check("test des câbles : lampe d'essai allumée", seen, true)
	await _seconds(1.4)
	check("test des câbles terminé", ctrl._cable_test_running, false)

	print("Coffret (13)")
	ctrl.set_rotor_cover_closed(false, false)
	var plugs_before: String = ctrl.enigma.get_plugboard()
	ctrl.apply_settings({"uhr": false, "plugboard": "AV BS CG DL"})
	var board3d: Node = ctrl.plugboard
	var shown := func(): return board3d._cables.values().filter(func(c): return c.visible and c.position == Vector3.ZERO).size()
	check("coffret ouvert : quatre câbles branchés", shown.call(), 4)
	await _key_code(KEY_F10)
	await _seconds(4.8)
	check("coffret fermé : aucun câble visible, fiches gardées",
		[board3d._cables.values().any(func(c): return c.visible), ctrl.enigma.get_plugboard()], [false, "AV BS CG DL"])
	check("F10 : coffret fermé", [box.is_open, ctrl.box_closed, ctrl.is_lid_closed()], [false, true, true])
	check("F10 : volet des rotors fermé avec le coffret", [ctrl.is_rotor_cover_closed(), is_equal_approx(ctrl._cover_pivot.rotation.x, ctrl.COVER_CLOSED_ANGLE)], [true, true])
	await _key_code(KEY_F9)
	check("F9 refusé coffret fermé", ctrl.is_rotor_cover_closed(), true)
	var pos_box: String = ctrl.enigma.get_positions()
	await _key("h", true)
	await _key("h", false)
	check("coffret fermé : pas de frappe", ctrl.enigma.get_positions(), pos_box)
	await _key_code(KEY_F10)
	await _seconds(2.4)
	check("F10 : coffret rouvert, porte rabattue", [box.is_open, ctrl.box_closed, ctrl.door_closed], [true, false, false])
	check("la porte est à plat", is_zero_approx(box._door_pivot.rotation.x), true)
	check("branchement en cours, liste affichée", [board3d.is_plugging(), shown.call() < 4, main.hud.plug_list.visible, main.hud._plug_text.text.contains("A - V")], [true, true, true, true])
	await _seconds(1.8)
	check("branchement terminé : quatre câbles", [board3d.is_plugging(), shown.call()], [false, 4])
	await _seconds(2.2)
	check("liste des fiches effacée", main.hud.plug_list.visible, false)
	# Une touche termine le branchement, et tape sa lettre.
	box.set_open(false, false)
	check("fermeture immédiate : câbles rangés", shown.call(), 0)
	box.set_open(true, false)
	board3d.stow(false)
	board3d.deploy()
	await _frames(2)
	check("nouveau branchement lancé", [board3d.is_plugging(), shown.call() < 4], [true, true])
	var pos_plug: String = ctrl.enigma.get_positions()
	await _key("h", true)
	await _key("h", false)
	check("une touche termine le branchement et tape", [board3d.is_plugging(), shown.call(), ctrl.enigma.get_positions() != pos_plug], [false, 4, true])
	ctrl.apply_settings({"plugboard": plugs_before})


func _double_click(pos: Vector2) -> void:
	await _click(pos, true)
	await _click(pos, false)
	_mouse = pos
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.double_click = true
	e.position = pos
	e.global_position = pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e)
	await _frames(4)
	await _click(pos, false)


func _ukw_socket(rw: Node, letter: String) -> void:
	var p := cam.unproject_position(rw._carrier.global_transform * rw._sockets[letter])
	await _click(p, true)
	await _click(p, false)


## Session conservée : enregistrée dans un fichier de test, puis relue après un changement.
func _session() -> void:
	print("Session conservée")
	var ctrl: Node = main.controller
	SessionStore.path = "user://test_session.cfg"
	ctrl.apply_settings({"rotors": PackedStringArray(["III", "I", "V"]), "rings": "DEF", "positions": "QRS", "plugboard": "AZ BY"})
	main.hud.set_tape("BONJOUR", "XYZABCD")
	ctrl.set_power_position(1, false)
	main._persist = true
	main._save_session()
	var saved := SessionStore.load_from(SessionStore.path)
	check("session : réglages enregistrés", saved.get("settings", ""), "rotors=III-I-V&rings=DEF&positions=QRS&reflector=B&plugs=AZ-BY")
	check("session : ruban enregistré", [saved.get("tape_in"), saved.get("tape_out")], ["BONJOUR", "XYZABCD"])
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA", "positions": "AAA", "plugboard": ""})
	main.hud.clear_tape()
	ctrl.set_power_position(0, false)
	main._load_session()
	check("session relue : rotors et fiches", [" ".join(ctrl.enigma.rotor_names), ctrl.enigma.get_plugboard()], ["III I V", "AZ BY"])
	check("session relue : bagues et fenêtres", [ctrl.enigma.get_rings(), ctrl.enigma.get_positions()], ["DEF", "QRS"])
	check("session relue : ruban", main.hud.get_tape(), ["BONJOUR", "XYZABCD"])
	check("session relue : manette", ctrl.power_position, 1)
	main._persist = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SessionStore.path))
	SessionStore.path = "user://session.cfg"


## Texte chiffré d'un coup, puis déchiffré en revenant aux mêmes réglages.
func _text() -> void:
	print("Texte chiffré d'un coup (25)")
	var ctrl: Node = main.controller
	ctrl.apply_settings({"rotors": PackedStringArray(["II", "IV", "V"]), "rings": "BUL", "positions": "BLA", "plugboard": "AV BS CG"})
	main.hud.clear_tape()
	var start: String = main.hud.tape_start
	check("départ du ruban : réglages courants", start.contains("positions=BLA"), true)
	check("texte chiffré", main.type_text("Rendez-vous à l'aube, près du pont."), "")
	var tape: Array = main.hud.get_tape()
	check("ruban : lettres seules", tape[0], "RENDEZVOUSALAUBEPRESDUPONT")
	check("départ du ruban inchangé après la frappe", main.hud.tape_start, start)
	check("fenêtres avancées de 26 lettres", ctrl.enigma.get_positions() != "BLA", true)
	ctrl.apply_settings(SettingsCode.parse(start))
	main.hud.clear_tape()
	main.type_text(tape[1])
	check("déchiffrement avec les réglages de départ", main.hud.get_tape()[1], tape[0])
	check("texte exporté : réglages et groupes", main.hud.tape_text().contains("Réglages de départ : " + start) and main.hud.tape_text().contains("RENDE ZVOUS"), true)


## Mode pédagogique : trajet du courant étage par étage (F12).
func _trace() -> void:
	print("Trajet du courant (28)")
	var ctrl: Node = main.controller
	ctrl.apply_settings({"rotors": PackedStringArray(["II", "IV", "V"]), "rings": "BUL", "positions": "BLA", "reflector": "B", "plugboard": "AV BS CG"})
	await _key_code(KEY_F12)
	check("F12 : panneau du trajet affiché", main.hud.trace_panel.visible, true)
	await _key("h", true)
	var out: String = main.hud._lit.text
	await _key("h", false)
	var t: Array = ctrl.enigma.last_trace
	check("9 étages (tableau, 3 rotors, réflecteur, 3 rotors, tableau)", t.size(), 9)
	check("le trajet part de la touche et finit à la lampe", [t[0].in, t[-1].out], ["H", out])
	var chained := true
	for i in range(1, t.size()):
		chained = chained and t[i].in == t[i - 1].out
	check("chaque étage reprend la sortie du précédent", chained, true)
	check("le tableau affiche le trajet", main.hud._trace.text.contains("renvoi  Réflecteur B"), true)
	# Fil lumineux en 3D (piste 44).
	var path: CurrentPath3D = main.current_path
	await _frames(2)
	path.finish()
	var segs: Array = path._segments
	check("fil 3D affiché avec le panneau", path.visible, true)
	check("fil 3D : part de la touche, finit à la lampe", [
		(segs[0][0] as Vector3).distance_to(path._key_top("H")) < 0.001,
		(segs[-1][1] as Vector3).distance_to(path._lamp(out)) < 0.001], [true, true])
	var colors := {}
	for sg in segs:
		colors[sg[2]] = true
	check("fil 3D : aller et retour en deux couleurs", colors.size(), 2)
	var joined := true
	for i in range(1, segs.size()):
		joined = joined and (segs[i][0] as Vector3).distance_to(segs[i - 1][1]) < 0.0001
	check("fil 3D continu", joined, true)
	# Le fil passe par les vraies pièces (piste 46) : douilles, contacts des rotors, réflecteur.
	var through := func(p: Vector3) -> bool:
		return path._segments.any(func(sg): return (sg[0] as Vector3).distance_to(p) < 0.0005 or (sg[1] as Vector3).distance_to(p) < 0.0005)
	var sockets: Dictionary = ctrl.plugboard._sockets
	check("fil 3D par les douilles du tableau", [through.call(sockets[t[0].in]), through.call(sockets[t[0].out]), through.call(sockets[t[-1].in])], [true, true, true])
	var pins := []
	for k in 3:
		pins.append(through.call(path._contact(ctrl.slot_x[2 - k] + CurrentPath3D.PIN_TIP, CurrentPath3D._index(t[1 + k].in))))
	check("fil 3D par les broches des trois rotors", pins, [true, true, true])
	check("broches des rotors alignées sur les contacts fixes (piste 50)", [_pin_offset(0), _pin_offset(1), _pin_offset(2)], [0.0, 0.0, 0.0])
	check("fil 3D : B et O tombent sur les positions sans douille du réflecteur", [
		absf(path._contact(0, 1).z - ctrl.ROTOR_AXIS_Z) < 0.0001, absf(path._contact(0, 14).z - ctrl.ROTOR_AXIS_Z) < 0.0001], [true, true])
	# Réflecteur D : le courant suit le cavalier entre les deux douilles.
	ctrl.apply_settings({"reflector": "D", "ukw_d": "AV EZ GX PW LU CT IS KR HQ BO FN DM"})
	var jumper := false
	for ch in "abcdefgh":
		await _key(ch, true)
		await _key(ch, false)
		var r: Dictionary = ctrl.enigma.last_trace[4]
		if r.in in ["B", "O"]:
			continue
		path.finish()
		var rw: Node = ctrl.reflector_wiring
		jumper = (through.call(rw._sockets[EnigmaMachine.bletchley_to_german(r.in)])
			and through.call(rw._sockets[EnigmaMachine.bletchley_to_german(r.out)]))
		break
	check("fil 3D par le cavalier du réflecteur D", jumper, true)
	ctrl.apply_settings({"reflector": "B"})
	await _key_code(KEY_F12)
	check("F12 : panneau masqué", main.hud.trace_panel.visible, false)
	await _frames(2)
	check("fil 3D masqué avec le panneau", path.visible, false)


## Écart moyen, en crans arrondis au dixième, entre les broches d'un rotor (sommets du maillage
## les plus à droite) et les contacts fixes.
func _pin_offset(model: int) -> float:
	var ctrl: Node = main.controller
	var part := ctrl.rotor_carriers[model].find_children("Ratchet Base Assembly*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var c: Vector3 = ctrl.model_center(model)
	var sum := Vector2.ZERO
	for s in part.mesh.get_surface_count():
		for v: Vector3 in part.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var p: Vector3 = part.global_transform * v - c
			if p.x > CurrentPath3D.PIN_TIP - 0.0005 and Vector2(p.y, p.z).length() > 0.015:
				sum += Vector2.from_angle(atan2(-p.z, p.y) * 26.0)   # moyenne circulaire modulo un cran
	return absf(snappedf(sum.angle() / TAU, 0.1)) if sum.length() > 1.0 else 99.0


## Basculeur et cliquets (piste 54).
func _rocker() -> void:
	print("Basculeur et cliquets (54)")
	var ctrl: Node = main.controller
	var rk: Rocker3D = ctrl.rocker
	check("basculeur et trois cliquets trouvés", rk != null and rk._pawls.size() == 3, true)
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA", "positions": "ADU", "greek": "", "reflector": "B", "uhr": false})
	await _seconds(0.3)
	check("ADU : seul le cliquet de droite est engagé", rk.engaged, [false, false, true])
	check("les cliquets tenus reposent sur la bague voisine", [rk._radius[0], rk._radius[1], rk._radius[2]], [Rocker3D.HELD_RADIUS, Rocker3D.HELD_RADIUS, Rocker3D.TIP_RADIUS])
	var tooth := func(): return Vector2(rk._angle[2], ctrl._rotor_pivots[2].rotation.x)
	var before: Vector2 = tooth.call()
	await _key("h", true)
	await _seconds(0.3)
	var up: Vector2 = tooth.call()
	check("touche enfoncée : le cliquet monte d'un cran avec la roue",
		[is_equal_approx(rk.stroke, 1.0), absf((before.x - up.x) - Rocker3D.STEP) < 0.002, absf((up.y - before.y) - Rocker3D.STEP) < 0.002], [true, true, true])
	check("le basculeur a pivoté", rk._pivot.rotation.x > deg_to_rad(4.0), true)
	await _key("h", false)
	await _seconds(0.4)
	check("touche relâchée : retour au repos sous la dent suivante", [is_zero_approx(rk._pivot.rotation.x), absf(rk._angle[2] - Rocker3D.TIP_ANGLE) < 0.001], [true, true])
	check("ADV : l'encoche du rotor de droite engage le cliquet du milieu", [ctrl.enigma.get_positions(), rk.engaged], ["ADV", [false, true, true]])
	await _key("h", true)
	await _key("h", false)
	await _seconds(0.4)
	check("AEW : double pas, le cliquet de gauche est dans l'encoche du milieu", [ctrl.enigma.get_positions(), rk.engaged], ["AEW", [true, false, true]])


## Encoches des bagues (piste 41) : sondées sur le maillage, là où tombe la pointe du cliquet.
func _notches() -> void:
	print("Encoches des bagues (41)")
	var ctrl: Node = main.controller
	var probe := func(slot: int, names: Array) -> String:
		# Lettres en fenêtre pour lesquelles le flanc de la bague est creusé devant le cliquet.
		ctrl.apply_settings({"rotors": PackedStringArray(names), "rings": "AAA", "positions": "AAA", "greek": "", "reflector": "B"})
		await _seconds(0.3)
		var model: int = ctrl.slot_model[slot]
		var ring := ctrl._model_pivots[model].find_child("Black Letter Wheel*", true, false) as MeshInstance3D
		var tris := ring.mesh.generate_triangle_mesh()
		var to_ring := ring.global_transform.affine_inverse()
		var center: Vector3 = ctrl.model_center(model) + Vector3(-0.0125, 0, 0)
		var letters := ""
		for k in 26:
			var a := Rocker3D.TIP_ANGLE + k * Rocker3D.STEP   # A en fenêtre : la lettre k est k crans plus loin
			var out := Vector3(0, cos(a), -sin(a))
			var hit := tris.intersect_ray(to_ring * (center + out * 0.05), to_ring.basis * -out)
			if not hit.is_empty() and (ring.global_transform * hit.position - center).length() < Rocker3D.TIP_RADIUS + 0.0008:
				letters += String.chr(65 + k)
		return letters
	var found := []
	for names in [["I", "II", "III"], ["IV", "V", "VI"], ["VII", "VIII", "I"], ["III", "I", "II"]]:
		for slot in 3:
			found.append(await probe.call(slot, names))
	check("encoche de chaque bague à la lettre de son rotor, dans les trois modèles", found,
		["Q", "E", "V", "J", "Z", "MZ", "MZ", "MZ", "Q", "V", "Q", "E"])
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "VI", "IV"]), "rings": "AAA", "positions": "AAA"})
	var ring_vi: int = ctrl.slot_model[1]
	var ring_iv: int = ctrl.slot_model[2]
	ctrl.swap_slots(1, 2)
	await _seconds(0.3)
	check("rotors échangés : chaque bague part avec ses encoches",
		[ctrl.slot_model[2] == ring_vi, ctrl._ring_notches[ring_vi]._shown, ctrl._ring_notches[ring_iv]._shown, ctrl.enigma.rotor_names[1]],
		[true, "ZM", "J", "IV"])
	ctrl.swap_slots(1, 2)
	await _seconds(0.3)


## Vue en coupe (piste 55), Ctrl+M.
func _cutaway() -> void:
	print("Vue en coupe (55)")
	var ctrl: Node = main.controller
	var cut: CutawayView = main.cutaway
	var shown := func(): return main.machine.get_children().filter(func(n): return n is Node3D and n.visible).size()
	var before: int = shown.call()
	var view: Array = main.camera.view()
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA", "positions": "ADU"})
	await _ctrl_key(KEY_M)
	await _seconds(1.1)
	check("Ctrl+M : clavier et carter cachés, rotors visibles", [cut.on, main.machine.get_node("Case Assembly").visible,
		main.machine.get_node("Lamp Board Assembly").visible, ctrl.rotor_carriers[0].is_visible_in_tree()], [true, false, false, true])
	var arm: Node3D = ctrl.rocker._arms[2]
	await _key("a", true)
	var widest := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 900:
		await process_frame
		widest = maxf(widest, absf(arm.rotation.x))
	check("on tape dans la vue en coupe", ctrl.enigma.get_positions(), "ADV")
	check("le galet de crantage passe la bosse et retombe", [widest > deg_to_rad(1.5), absf(arm.rotation.x) < 0.001], [true, true])
	check("ressorts du basculeur tendus", ctrl.rocker._springs.size() == 2 and ctrl.rocker._springs[0].scale.y > 1.05, true)
	await _key("a", false)
	await _key_code(KEY_ESCAPE)
	await _seconds(1.1)
	check("Échap : machine entière, vue et vitesse rendues", [cut.on, shown.call(), main.camera.view()[0].is_equal_approx(view[0]), is_equal_approx(main.camera.view()[3], view[3]), ctrl.slow_step],
		[false, before, true, true, 0.0])
	check("pièces repeintes comme avant", ctrl.rocker.pawl_meshes(2).all(func(mi): return mi.material_override == null), true)


## Aide des commandes : masquée au départ, Ctrl+A l'affiche puis la masque.
func _help() -> void:
	print("Aide (Ctrl+A)")
	check("aide masquée au départ, rappel affiché", [main.hud.help.visible, main.hud._help_tip.visible], [false, true])
	var e := InputEventKey.new()
	e.keycode = KEY_A
	e.physical_keycode = KEY_A
	e.ctrl_pressed = true
	e.pressed = true
	var pos: String = ctrl.enigma.get_positions()
	root.push_input(e)
	var up := e.duplicate()
	up.pressed = false
	root.push_input(up)
	await _frames(4)
	check("Ctrl+A : aide affichée, sans taper de A", [main.hud.help.visible, main.hud._help_tip.visible, ctrl.enigma.get_positions()], [true, false, pos])
	root.push_input(e)
	root.push_input(up)
	await _frames(4)
	check("Ctrl+A : aide masquée", main.hud.help.visible, false)
	var q := InputEventKey.new()
	q.keycode = KEY_Q
	q.physical_keycode = KEY_Q
	q.ctrl_pressed = true
	q.pressed = true
	root.push_input(q)
	await _frames(4)
	check("Ctrl+Q : confirmation demandée", main.quit_dialog.visible, true)
	main.quit_dialog.hide()
	await _frames(2)


func _ctrl_key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.ctrl_pressed = true
	e.pressed = true
	root.push_input(e)
	var up := e.duplicate()
	up.pressed = false
	root.push_input(up)
	await _frames(4)


## Didacticiel (Ctrl+D) : réglages pas à pas, frappe guidée de GUTEN TAG, déchiffrement.
func _tutorial() -> void:
	print("Didacticiel (Ctrl+D)")
	var tu: Tutorial = main.tutorial
	ctrl.apply_settings({"rotors": PackedStringArray(["III", "I", "II"]), "rings": "CDE", "positions": "XYZ", "reflector": "C", "plugboard": "AB CD", "greek": "", "uhr": false})
	main.hud.clear_tape()
	main.hud.set_tape("ABC", "XYZ")
	var user_line := SettingsCode.encode(ctrl.enigma)
	await _ctrl_key(KEY_D)
	await _seconds(0.3)
	check("Ctrl+D : menu des chapitres", [tu.visible, tu.chapter, tu._menu.visible, tu._menu_buttons.size()], [true, -1, true, 6])
	tu._menu_buttons[0].pressed.emit()
	await _seconds(0.3)
	check("chapitre 1 ouvert à la 1re étape", [tu.chapter, tu.step, tu._menu.visible], [0, 0, false])
	for i in 7:
		tu._next.pressed.emit()
		await _frames(2)
	check("clé de message : rotors sur la position de base", [" ".join(ctrl.enigma.rotor_names), ctrl.enigma.get_rings(), ctrl.enigma.get_positions(), ctrl.enigma.get_plugboard()], ["II IV V", "BUL", Tutorial.GRUND, Tutorial.PLUGS])
	check("« Suivant » bloqué tant que la clé n'est pas tapée", tu._next.disabled, true)
	for ch in "bla":
		await _key(ch, true)
		await _key(ch, false)
	check("BLA chiffré depuis WXC donne KCH (en-tête du message de 1941)", main.hud.get_tape(), ["BLA", "KCH"])
	tu._next.pressed.emit()
	await _frames(2)
	tu._next.pressed.emit()
	await _frames(2)
	check("phrase : rotors sur la clé de message", ctrl.enigma.get_positions(), Tutorial.START)
	await _key("g", true)
	await _key("g", false)
	await _key("q", true)
	await _key("q", false)
	await _frames(4)
	check("mauvaise lettre annulée (fenêtres et ruban)", [tu._typed, main.hud.get_tape()[0], ctrl.enigma.get_positions()], [1, "G", tu._target_pos[1]])
	for ch in "utentag":
		await _key(ch, true)
		await _key(ch, false)
	check("GUTEN TAG chiffré comme la machine témoin", main.hud.get_tape(), ["GUTENTAG", tu._expected_out])
	check("« Suivant » débloqué", tu._next.disabled, false)
	tu._next.pressed.emit()
	await _frames(2)
	check("message transmis : en-tête WXC KCH et Kenngruppe", tu._transmitted().contains("WXC KCH") and tu._transmitted().contains(tu._kenngruppe.substr(0, 5)), true)
	tu._action.pressed.emit()
	await _seconds(0.45 * 11 + 2.2)
	check("déchiffrement : KCH redonne BLA, puis la phrase", main.hud.get_tape()[1], "BLAGUTENTAG")
	await _tutorial_chapters(tu)
	await _ctrl_key(KEY_D)
	check("Ctrl+D : didacticiel fermé", tu.visible, false)
	check("réglages et ruban de l'utilisateur rendus", [SettingsCode.encode(ctrl.enigma), main.hud.get_tape()], [user_line, ["ABC", "XYZ"]])
	# Fermé en plein chapitre Uhr : elle ne reste pas active.
	await _ctrl_key(KEY_D)
	tu.open_chapter(4)
	await _seconds(0.3)
	check("chapitre Uhr : Uhr active", ctrl.enigma.uhr_enabled, true)
	await _ctrl_key(KEY_D)
	check("chapitre Uhr fermé : Uhr désactivée, réglages rendus", [ctrl.enigma.uhr_enabled, SettingsCode.encode(ctrl.enigma)], [false, user_line])
	# Fermé pendant que le réflecteur est sorti : il rentre avec le câblage de l'utilisateur.
	var ukw: String = ctrl.enigma.get_ukw_d_wiring()
	await _ctrl_key(KEY_D)
	tu.open_chapter(3)
	await _seconds(0.3)
	tu.go(1)
	await _seconds(1.3)
	tu._action.pressed.emit()
	await _ctrl_key(KEY_D)
	await _seconds(1.5)
	check("réflecteur rentré avec son câblage d'origine", [main.reflector_wiring.is_out(), ctrl.enigma.get_ukw_d_wiring(), " ".join(main.reflector_wiring._pairs)], [false, ukw, ukw])


func _open(tu: Tutorial, i: int, steps: int) -> void:
	tu.show_menu()
	tu.open_chapter(i, true)
	await _seconds(0.3)
	for k in steps:
		tu._next.pressed.emit()
		await _frames(2)


func _type_all(text: String) -> void:
	for ch in text.to_lower():
		await _key(ch, true)
		await _key(ch, false)


## Chapitres 2 à 6 du didacticiel (piste 43).
func _tutorial_chapters(tu: Tutorial) -> void:
	await _open(tu, 1, 3)
	await _type_all(tu._target)
	check("ch. 2 : l'en-tête redonne la clé de message", main.hud.get_tape()[1], TutorialChapters.RECEIVED_KEY)
	tu._next.pressed.emit()
	await _frames(2)
	await _type_all(tu._target)
	check("ch. 2 : message déchiffré", main.hud.get_tape()[1], TutorialChapters.RECEIVED_TEXT)

	await _open(tu, 2, 1)
	var seen := [ctrl.enigma.get_positions()]
	for i in 4:
		await _type_all("a")
		seen.append(ctrl.enigma.get_positions())
	check("ch. 3 : double pas du rotor du milieu", seen, ["ADU", "ADV", "AEW", "BFX", "BFY"])
	check("ch. 3 : frappe terminée", tu._next.disabled, false)
	tu._next.pressed.emit()
	await _frames(2)
	var cut: CutawayView = main.cutaway
	check("ch. 3 : vue en coupe pour les cliquets", [cut.on, ctrl.enigma.get_positions()], [true, "ADU"])
	var pawl_states := []
	for i in 4:
		pawl_states.append(ctrl.rocker.engaged.duplicate())
		await _type_all("a")
		await _seconds(0.6)
	check("ch. 3 : cliquets engagés avant chaque appui", pawl_states,
		[[false, false, true], [false, true, true], [true, false, true], [false, false, true]])
	tu._next.pressed.emit()
	await _frames(2)
	check("ch. 3 : la machine est de nouveau entière", [cut.on, main.machine.get_node("Case Assembly").visible], [false, true])

	await _open(tu, 3, 1)
	await _seconds(1.6)
	var rw: Node = main.reflector_wiring
	check("ch. 4 : réflecteur sorti, sans cavalier", [rw.is_out(), rw._pairs.size(), tu._next.disabled], [true, 0, true])
	for l in ["A", "V"]:
		var at: Vector2 = main.camera.unproject_position(rw._carrier.global_transform * rw._sockets[l])
		await _click(at, true)
		await _click(at, false)
	check("ch. 4 : cavalier AV posé à la souris", Array(rw._pairs), ["AV"])
	rw.socket_clicked("B")
	rw.socket_clicked("C")
	check("ch. 4 : mauvaise paire retirée", [Array(rw._pairs), tu._remark != ""], [["AV"], true])
	tu._action.pressed.emit()
	check("ch. 4 : câblage complet", [rw._pairs.size(), tu._next.disabled], [12, false])
	tu._next.pressed.emit()
	await _seconds(1.6)
	check("ch. 4 : réflecteur remis en place", rw.busy(), false)
	await _type_all(tu._target)
	check("ch. 4 : début du message de 1945", main.hud.get_tape()[1], "ZWEITENSJA")
	# Quitter l'étape pendant que le réflecteur sort : il doit rentrer tout seul.
	tu._prev.pressed.emit()
	await _frames(3)
	tu.show_menu()
	tu.open_chapter(4)
	await _seconds(3.5)
	check("réflecteur rentré après un départ en cours de route", [rw.is_out(), tu.chapter, tu.step], [false, 4, 0])

	tu._next.pressed.emit()
	await _frames(2)
	for i in 5:
		tu._action.pressed.emit()
	check("ch. 5 : Uhr tournée de 5 crans", [ctrl.enigma.uhr_enabled, ctrl.enigma.uhr_position], [true, 5])
	tu._next.pressed.emit()
	await _frames(2)
	await _type_all(TutorialChapters.UHR_TEXT)
	tu._next.pressed.emit()
	await _frames(2)
	tu._action.pressed.emit()
	await _seconds(0.45 * 6 + 0.8)
	check("ch. 5 : même position de l'Uhr, texte retrouvé", main.hud.get_tape()[1], TutorialChapters.UHR_TEXT)

	await _open(tu, 5, 1)
	check("ch. 6 : l'Uhr est retirée", ctrl.enigma.uhr_enabled, false)
	await _type_all("ablabl")
	check("ch. 6 : indicateur du manuel de 1930", main.hud.get_tape()[1], "PKPJXI")
	var with := TutorialChapters.indicator_cycles(true)
	var without := TutorialChapters.indicator_cycles(false)
	check("ch. 6 : les câbles ne changent pas les longueurs des cycles", [with != without, TutorialChapters.cycle_lengths(with)], [true, TutorialChapters.cycle_lengths(without)])
	for i in 4:
		tu._next.pressed.emit()
		await _frames(2)
	check("dernier chapitre : pas de suite", [tu.chapter, tu._next.disabled], [5, true])
	await _tutorial_progress(tu)


## Progression (piste 51) : chapitre terminé marqué, reprise à l'étape quittée, réglages compris.
func _tutorial_progress(tu: Tutorial) -> void:
	tu.show_menu()
	check("menu : chapitre 6 terminé", [tu.done.has(5), tu._menu_buttons[5].text.contains("terminé"), tu._restart_buttons[5].visible], [true, true, false])
	await _open(tu, 0, 5)
	tu.stop()
	var saved := tu.get_progress()
	tu.set_progress({})
	check("progression vidée", [tu.done.size(), tu.resume.size()], [0, 0])
	tu.set_progress(str_to_var(var_to_str(saved)))   # comme après un passage par session.cfg
	tu.start()
	check("menu : reprendre le chapitre 1 à l'étape 6", [tu._menu_buttons[0].text.contains("reprendre à l'étape 6"), tu._restart_buttons[0].visible], [true, true])
	tu._menu_buttons[0].pressed.emit()
	await _seconds(0.3)
	var e: EnigmaMachine = main.controller.enigma
	check("chapitre 1 repris, machine réglée par les étapes passées", [tu.step, " ".join(e.rotor_names), e.get_rings(), e.get_plugboard()],
		[5, "II IV V", "BUL", Tutorial.PLUGS])
	tu.uhr_position = 7
	tu.resume[4] = 3
	tu.open_chapter(4)
	await _seconds(0.3)
	check("chapitre 5 repris avec la position de l'Uhr", [tu.step, tu.uhr_position, e.uhr_position], [3, 7, 7])
	check("dernière étape atteinte : chapitre 5 terminé", [tu.done.has(4), tu.resume.has(4)], [true, false])
	tu.show_menu()
	tu._restart_buttons[0].pressed.emit()
	await _seconds(0.3)
	check("Depuis le début : première étape", [tu.chapter, tu.step, tu.resume.has(0)], [0, 0, false])

