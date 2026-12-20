# Test d'interaction (étape 4) : simule de vrais événements souris et clavier dans la scène.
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

	print("Remise à zéro (F4)")
	await _key_code(KEY_F4)
	check("fenêtres revenues à AAA", ctrl.enigma.get_positions(), "AAA")
	check("lettres reçues : H->I puis Q", outputs.size() == 2 and outputs[0] == "HI" and outputs[1][0] == "Q", true)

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


func _drag(delta: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	_mouse += delta
	e.position = _mouse
	e.global_position = _mouse
	e.relative = delta
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e)
	await _frames(4)
