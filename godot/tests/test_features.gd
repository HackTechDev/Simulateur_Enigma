# Tests des fonctions de l'application (préférences, messages…), dans une scène à part : cette
# suite est indépendante de test_interaction.gd, dont elle reprend les outils (souris, clavier).
# Lancer : Godot --path godot --script res://tests/test_features.gd   (affichage requis)
extends "res://tests/test_interaction.gd"

const TESTS := ["_preferences"]


func _run() -> void:
	await _frames(10)
	for t in TESTS:
		await call(t)
	print("\n%d réussis, %d échoués" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _set_choice(key: String, value) -> void:
	var o: OptionButton = main.preferences_panel._options[key]
	for i in Preferences.CHOICES[key].size():
		if Preferences.CHOICES[key][i][0] == value:
			o.select(i)
			o.item_selected.emit(i)


func _preferences() -> void:
	print("Préférences (48)")
	var p: Preferences = main.preferences
	var panel: PreferencesPanel = main.preferences_panel
	check("rien n'est lu ni écrit pendant un test", p.persist, false)
	Preferences.path = "user://test_preferences.cfg"
	p.persist = true
	await _ctrl_key(KEY_P)
	check("Ctrl+P ouvre la page", panel.visible, true)
	panel._volume.value = 50
	check("volume à 50 %", absf(db_to_linear(AudioServer.get_bus_volume_db(0)) - 0.5) < 0.01, true)
	panel._checks["rotor_sounds"].button_pressed = false
	check("sons des rotors coupés, pas ceux des touches", ["rotor_step" in main.sfx.muted, "key_down" in main.sfx.muted], [true, false])
	_set_choice("quality", "legere")
	check("qualité légère : sans ombres", main.get_node("Sun").shadow_enabled, false)
	_set_choice("wire_time", "immediat")
	_set_choice("intro", "rapide")
	panel._checks["tape_contrast"].button_pressed = true
	check("ruban sur fond noir", main.hud._tape_style.bg_color, Color.BLACK)
	await _key("h", true)
	await _key("h", false)
	check("on tape page ouverte", main.hud.get_tape()[0], "H")
	_set_choice("text_scale", 130)
	await _frames(4)
	check("texte agrandi", is_equal_approx(root.content_scale_factor, 1.3), true)
	var screen := root.get_visible_rect()
	check("la page tient dans l'écran", screen.encloses(panel.get_global_rect()), true)
	await _ctrl_key(KEY_P)
	check("Ctrl+P ferme la page", panel.visible, false)
	# La souris vise toujours juste : clic sur la touche Q, à la nouvelle échelle.
	var at := root.get_final_transform() * cam.unproject_position(_key_cap("Q"))
	await _click(at, true)
	check("texte agrandi : la souris vise toujours les touches", ctrl._held_letter, "Q")
	await _click(at, false)
	await _key_code(KEY_F12)
	await _frames(4)
	check("fil du courant immédiat", main.current_path._shown >= main.current_path._total and main.current_path._total > 0.0, true)
	await _key_code(KEY_F12)

	var again := Preferences.new(main)
	again.load_file()
	check("préférences relues", again.values, p.values)
	var cfg := ConfigFile.new()
	cfg.set_value("preferences", "quality", "inconnue")
	cfg.set_value("preferences", "volume", 900)
	cfg.set_value("preferences", "text_scale", "grand")
	cfg.save(Preferences.path)
	var odd := Preferences.new(main)
	odd.load_file()
	check("fichier abîmé : valeurs par défaut", [odd.values.quality, odd.values.volume, odd.values.text_scale], ["normale", 100, 100])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Preferences.path))
	p.persist = false
	p.values.volume = 0
	p.reset()
	check("valeurs par défaut rétablies", [root.content_scale_factor, main.get_node("Sun").shadow_enabled, main.sfx.muted.size(), panel._volume.value], [1.0, true, 0, 100.0])
	Preferences.path = "user://preferences.cfg"
	await _key_code(KEY_F4)

	var pb: Node = main.controller.plugboard
	ctrl.apply_settings({"plugboard": "AB CD EF GH"})
	main._intro(true)
	await _seconds(0.5)
	while main.box.busy():
		await process_frame
	await _frames(3)
	check("ouverture rapide : câbles déjà branchés", [main.box.is_open, pb.is_plugging(), pb._cables.values().all(func(c): return c.visible)], [true, false, true])
	ctrl.apply_settings({"plugboard": ""})
