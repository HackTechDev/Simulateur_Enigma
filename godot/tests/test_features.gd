# Tests des fonctions de l'application (préférences, messages…), dans une scène à part : cette
# suite est indépendante de test_interaction.gd, dont elle reprend les outils (souris, clavier).
# Lancer : Godot --path godot --script res://tests/test_features.gd   (affichage requis)
#          … -- --only _link,_slow   pour quelques parties seulement
extends "res://tests/test_interaction.gd"

const TESTS := ["_preferences", "_operator", "_morse", "_form", "_link", "_shared", "_slow", "_follow", "_held_keys", "_one_typing", "_greek_letters", "_paste", "_long_tape", "_decrypt_dialog"]


func _run() -> void:
	await _frames(10)
	var args := OS.get_cmdline_user_args()
	var at := args.find("--only")
	var wanted: Array = Array(args[at + 1].split(",")) if at >= 0 and at + 1 < args.size() else TESTS
	for t in wanted:
		if t in TESTS:
			await call(t)
		else:
			check("partie connue : " + t, false, true)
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


## Une journée au poste : un message sans faute, un message avec des erreurs, un envoi.
func _operator() -> void:
	print("Mode opérateur (59)")
	var op: OperatorDay = main.operator_day
	ctrl.apply_settings({"rotors": PackedStringArray(["III", "I", "V"]), "rings": "DEF", "positions": "QRS", "plugboard": "AZ BY"})
	main.hud.set_tape("BONJOUR", "XYZABCD")
	await _ctrl_key(KEY_O)
	op.new_day(1941)
	await _seconds(0.5)
	check("journée ouverte, machine au repos", [op.visible, " ".join(ctrl.enigma.rotor_names), ctrl.enigma.get_plugboard(), main.hud.get_tape()[0]], [true, "I II III", "", ""])
	var again := []
	for m in op.messages:
		again.append(m.cipher)
	op.new_day(1941)
	check("même graine, même journée", op.messages.map(func(m): return m.cipher), again)
	var entry: Dictionary = op.sheet[op.sheet.size() - op.day]
	check("la feuille contient le jour et son Kenngruppe", [entry.day, op.messages[0].kenn.right(3) in entry.groups, op.messages[1].kenn.right(3) in entry.groups], [op.day, true, true])
	op._sheet_button.pressed.emit()
	await _frames(4)
	var screen := root.get_visible_rect()
	op._next.pressed.emit()
	await _frames(4)
	check("message et feuille tiennent dans l'écran, sans se recouvrir", [screen.encloses(op.get_global_rect()), screen.encloses(op._sheet_box.get_global_rect()),
		op.get_global_rect().intersects(op._sheet_box.get_global_rect())], [true, true, false])

	main.hud.settings.toggle(true)
	await _frames(4)
	check("la feuille se lit à côté du panneau F1", [op._sheet_box.get_global_rect().intersects(main.hud.settings.get_global_rect()),
		KeySheet.format_line(entry) in op._sheet_text.text], [false, true])
	main.hud.settings.toggle(false)

	# Premier message, comme le ferait un joueur : clé du jour, clé de message, texte.
	var m: Dictionary = op.messages[0]
	ctrl.apply_settings(op.key)
	ctrl.apply_settings({"positions": m.grund})
	await _key(m.key_out[0].to_lower(), true)
	await _key(m.key_out[0].to_lower(), false)
	ctrl.type_text(m.key_out.substr(1))
	check("clé de message retrouvée sur le ruban", main.hud.get_tape()[1], m.start)
	ctrl.apply_settings({"positions": m.start})
	ctrl.type_text(m.cipher)
	op._next.pressed.emit()
	check("message sans faute", [op.reports[0].errors.size(), op.reports[0].good], [0, m.plain.length()])
	check("compte rendu affiché", "sans faute" in op._body.text and m.sense in op._body.text, true)

	# Deuxième : deux rotors inversés, une bague fausse et un câble oublié.
	op._next.pressed.emit()
	check("ruban vidé au message suivant", main.hud.get_tape()[0], "")
	m = op.messages[1]
	var r: PackedStringArray = op.key.rotors
	var rings: String = op.key.rings
	var ring_bad := String.chr(65 + (rings.unicode_at(2) - 64) % 26)
	var plugs: PackedStringArray = op.key.plugboard.split(" ")
	ctrl.apply_settings({"rotors": PackedStringArray([r[1], r[0], r[2]]), "rings": rings.left(2) + ring_bad,
		"plugboard": " ".join(plugs.slice(1)), "positions": m.start})
	ctrl.type_text(m.cipher)
	op._next.pressed.emit()
	var errs: PackedStringArray = op.reports[1].errors
	var lost := plugs[0] if plugs[0][0] < plugs[0][1] else plugs[0][1] + plugs[0][0]
	check("erreurs relevées : deux rotors, une bague, un câble", [errs.size(), errs[0].begins_with("rotor de gauche"), errs[1].begins_with("rotor du milieu"), errs[2].begins_with("bague de droite"), errs[3]],
		[4, true, true, true, "câbles manquants : " + lost])

	# Troisième : à chiffrer, avec une faute de frappe.
	op._next.pressed.emit()
	m = op.messages[2]
	check("le dernier message est à envoyer", [m.sending, m.cipher in op._body.text], [true, false])
	ctrl.apply_settings(op.key)
	ctrl.apply_settings({"positions": m.start})
	ctrl.type_text(("B" if m.plain[0] != "B" else "C") + m.plain.substr(1))
	op._next.pressed.emit()
	check("une faute de frappe : une lettre fausse", [op.reports[2].good, op.reports[2].errors.size()], [m.plain.length() - 1, 1])
	op._next.pressed.emit()
	check("bilan de la journée", "1 message(s) sans faute sur 3" in op._body.text, true)
	await _ctrl_key(KEY_O)
	await _seconds(0.3)
	check("fermeture : réglages et ruban de l'utilisateur rendus", [op.visible, " ".join(ctrl.enigma.rotor_names), ctrl.enigma.get_positions(), ctrl.enigma.get_plugboard(), main.hud.get_tape()],
		[false, "III I V", "QRS", "AZ BY", ["BONJOUR", "XYZABCD"]])
	check("rien tapé", OperatorDay.review(ctrl.enigma, KeySheet.settings_for(entry), m, "").good, 0)
	await _ctrl_key(KEY_O)
	await _ctrl_key(KEY_D)
	check("le didacticiel remplace le mode opérateur", [op.visible, main.tutorial.visible], [false, true])
	await _ctrl_key(KEY_D)
	check("puis rend l'état de départ", ctrl.enigma.get_plugboard(), "AZ BY")
	ctrl.apply_settings({"plugboard": ""})
	main.hud.clear_tape()


func _morse() -> void:
	print("Morse (60)")
	check("signes", Morse.to_signs("SOS PARIS"), "... --- ... / .--. .- .-. .. ...")
	# Mot étalon : PARIS et l'espace qui suit font 50 unités, soit 5 s à 12 mots par minute.
	var r := Morse.render("PARIS E", 12.0)
	check("PARIS dure 50 unités", absf((r.starts[6] - r.starts[0]) - 5.0) < 0.01, true)
	check("un repère par caractère", r.starts.size(), 7)
	check("26 lettres, 10 chiffres et le signe =", Morse.CODE.size(), 37)
	var c := Morse.correct("ABCDE FGHIJ", "ABDDE.GHIJ")
	check("copie corrigée : une faute, un trou", [c.good, c.total, c.marks], [8, 10, "..x.._...."])
	c = Morse.correct("ABCDE FGHIJ", "abcdf ghij")
	check("une lettre oubliée ne décale pas la suite", [c.good, c.marks], [9, "...._....."])
	check("copie vide", Morse.correct("ABCDE", "").good, 0)

	var tab: VBoxContainer = main.hud.settings.morse
	main.hud.settings.toggle(true)
	main.hud.clear_tape()
	tab.listen_tape()
	check("ruban vide : rien à écouter", [tab.player.playing, tab._status.text != ""], [false, true])
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA", "positions": "AAA", "plugboard": ""})
	ctrl.type_text("AAAAAAAAAA")
	tab.listen_tape()
	await _seconds(1.0)
	check("le ruban chiffré passe en morse", [tab.player.playing, tab._text, "ffd24a" in tab._show.text], [true, "BDZGO WCXLT", true])
	tab.new_exercise(7)
	await _frames(3)
	check("exercice : le texte reste caché", [tab.player.playing, tab.exercise.length(), tab.exercise.left(3) in tab._show.text], [true, 11, false])
	tab._copy.text = tab.exercise.to_lower()
	tab.check_copy()
	check("copie parfaite", [tab.player.playing, tab._status.text], [false, "10 lettres justes sur 10."])
	tab.repeat()
	main.hud.settings.toggle(false)
	check("le son s'arrête avec le panneau", tab.player.playing, false)
	main.sfx.enabled = false
	tab.repeat()
	check("son coupé (F8) : c'est dit", [tab.player.playing, "F8" in tab._status.text], [false, true])
	main.sfx.enabled = true
	main.hud.clear_tape()


func _form() -> void:
	print("Formulaire de message (61)")
	var fp: FormPanel = main.form_panel
	main.hud.clear_tape()
	check("ruban vide : pas de formulaire", [fp.open() != "", fp.visible], [true, false])
	ctrl.apply_settings({"rotors": PackedStringArray(["II", "IV", "V"]), "rings": "BUL", "positions": "BLA", "reflector": "B",
		"plugboard": "AV BS CG DL FU HZ IN KM OW RX"})
	ctrl.type_text("AUFKLXABTEILUNG")
	var tape: Array = main.hud.get_tape()
	var head := MessageForm.header_for(main.hud.tape_start, tape[0], tape[1], "1725")
	check("en-tête comme en 1941 : heure et nombre de lettres", head.begins_with("(1725) - 15 - "), true)
	var parts := head.split(" ")
	check("la clé chiffrée de l'en-tête redonne la position de départ",
		Tutorial.witness(parts[4]).encode(parts[5]), "BLA")
	ctrl.apply_settings({"plugboard": "AV"})
	ctrl.type_text("SUITE")
	tape = main.hud.get_tape()
	check("réglages changés en route : pas de clé dans l'en-tête", MessageForm.header_for(main.hud.tape_start, tape[0], tape[1], "1725"), "(1725) - 20 -")
	ctrl.apply_settings({"plugboard": ""})
	main.hud.clear_tape()
	ctrl.type_text("A".repeat(MessageForm.PER_PAGE + 7))
	check("formulaire ouvert, sur deux pages", [fp.open(), fp.visible, fp.pages(), ctrl.typing_enabled], ["", true, 2, false])
	await _frames(3)
	check("il tient dans l'écran", root.get_visible_rect().encloses(fp.get_global_rect()), true)
	var images := await fp.render_pages()
	var img := Image.new()
	check("deux images A4", [images.size(), img.load_png_from_buffer(images[1]), img.get_size()], [2, OK, Vector2i(MessageForm.PAGE)])
	check("seconde page : les sept dernières lettres", main.hud.get_tape()[1].right(7), fp._cipher.substr(MessageForm.PER_PAGE))
	var path := ProjectSettings.globalize_path("user://test_formulaire.png")
	main.write_files(path, images, "Formulaire enregistré")
	var second: String = main.numbered(path, 1)
	check("deux fichiers, le second numéroté", [FileAccess.file_exists(path), second.ends_with("test_formulaire-2.png"), FileAccess.file_exists(second)], [true, true, true])
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(second)
	fp.close()
	check("fermé : la frappe reprend", ctrl.typing_enabled, true)
	main.hud.clear_tape()


func _link() -> void:
	print("Message par lien (62)")
	var rec: ReceivedMessage = main.received
	main.hud.clear_tape()
	check("ruban vide : pas de lien", main.copy_message_link() != "", true)
	ctrl.apply_settings({"rotors": PackedStringArray(["II", "IV", "V"]), "rings": "BUL", "positions": "BLA", "plugboard": ""})
	ctrl.type_text("TREFFEN UM ACHT")
	var cipher: String = main.hud.get_tape()[1]
	var code: String = main.hud.tape_start + "&text=" + cipher
	# Le destinataire a d'autres réglages, des câbles et l'Uhr : rien ne doit en rester.
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "positions": "QQQ", "plugboard": "AB CD EF GH IJ KL MN OP QR ST", "uhr": true, "uhr_position": 7})
	check("lien ouvert", main.open_link("https://exemple.org/enigma/#" + code), "")
	await _frames(3)
	check("machine réglée, sans les anciens câbles", [" ".join(ctrl.enigma.rotor_names), ctrl.enigma.get_positions(), ctrl.enigma.get_plugboard(), ctrl.enigma.uhr_enabled], ["II IV V", "BLA", "", false])
	check("message annoncé", [rec.visible, "13 lettres" in rec._body.text, main.hud.get_tape()[0]], [true, true, ""])
	check("l'annonce tient dans l'écran", root.get_visible_rect().encloses(rec.get_global_rect()), true)
	rec.decipher(true)
	check("déchiffré d'un coup", main.hud.get_tape()[1], "TREFFENUMACHT")
	rec.decipher(false)
	await _seconds(0.7)
	check("ou tapé lettre à lettre, depuis le début", [main.hud.get_tape()[1].length() >= 2, "TREFFENUMACHT".begins_with(main.hud.get_tape()[1])], [true, true])
	rec.close()
	await _seconds(0.4)
	check("fermer arrête la frappe", [rec.visible, ctrl.auto_typing], [false, false])
	main.hud.clear_tape()
	check("option --settings, avec des guillemets", [main.open_link('--settings "%s"' % code.replace("&", ";")), rec.cipher], ["", cipher])
	rec.close()
	var before: String = SettingsCode.encode(ctrl.enigma)
	check("lien abîmé refusé, sans rien changer", [main.open_link("rotors=I-II-III&rings=A1&positions=AAA&text=ABC") != "", rec.visible, SettingsCode.encode(ctrl.enigma)], [true, false, before])
	check("lien de réglages seul : pas de message", [main.open_link("#rotors=I-II-III&rings=AAA&positions=AAA"), rec.visible], ["", false])
	main.hud.clear_tape()
	ctrl.type_text("ABC")
	ctrl.apply_settings({"plugboard": "AB"})
	ctrl.type_text("ABC")
	check("réglages changés en route : pas de lien", main.copy_message_link().begins_with("Les réglages ont changé"), true)
	ctrl.apply_settings({"plugboard": ""})
	# M4 : le lien porte aussi le 4e rotor.
	ctrl.apply_settings({"greek": "Beta", "greek_position": "K", "reflector": "B mince"})
	main.hud.clear_tape()
	ctrl.type_text("UBOOT")
	code = main.hud.tape_start + "&text=" + main.hud.get_tape()[1]
	check("lien M4 copiable", main.copy_message_link(), "")
	ctrl.apply_settings({"greek": "", "reflector": "B"})
	main.open_link(code)
	rec.decipher(true)
	check("message M4 déchiffré", main.hud.get_tape()[1], "UBOOT")
	rec.close()
	ctrl.apply_settings({"greek": "", "reflector": "B"})
	main.hud.clear_tape()


func _shared() -> void:
	print("Carnet de clés commun (63)")
	var panel: Node = main.hud.settings
	panel.toggle(true)
	var usual: int = panel._sheet_seed
	panel._shared_sheet()
	check("sans mot de passe : refusé, carnet inchangé", [panel._sheet_seed, "mot de passe" in panel._sheet_status.text], [usual, true])
	panel._sheet_password.text = "Forêt noire"
	panel._sheet_password.text_submitted.emit(panel._sheet_password.text)
	var first: String = panel._sheet_list.get_item_text(0)
	check("carnet commun ouvert, numéro affiché", [panel._sheet_seed != usual, "%04d" % (panel._sheet_seed % 10000) in panel._sheet_title.text], [true, true])
	panel._new_sheet(usual)
	panel._sheet_password.text = "foret noire"
	panel._shared_sheet()
	check("le correspondant obtient le même", panel._sheet_list.get_item_text(0), first)
	panel._new_sheet(usual)
	panel.toggle(false)


func _slow() -> void:
	print("Ralenti d'une touche (64)")
	var sm: SlowMotion = main.slow_motion
	check("un rotor avance", SlowMotion.moved_text("AAA", "AAB"), "Le rotor de droite avance : A -> B.")
	check("double pas", SlowMotion.moved_text("AEW", "BFX"), "Rotors qui avancent : droite (W -> X), milieu (E -> F), gauche (A -> B). C'est le double pas.")
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA", "positions": "AAA", "reflector": "B", "plugboard": "", "greek": "", "uhr": false})
	main.hud.clear_tape()
	var view: Array = cam.view()
	await _ctrl_key(KEY_E)
	check("Ctrl+E : le ralenti attend une lettre", [sm.armed, sm.running], [true, false])
	await _ctrl_key(KEY_E)
	check("Ctrl+E encore : renoncé", sm.armed, false)
	await _ctrl_key(KEY_E)
	await _key("h", true)
	await _key("h", false)
	var limit := Time.get_ticks_msec() + 5000
	while ctrl._held_letter == "" and Time.get_ticks_msec() < limit:
		await process_frame
	check("la touche descend, rien n'est encore chiffré", [sm.running, sm.phase, ctrl._held_letter, ctrl.enigma.get_positions(), main.hud.get_tape()[0]], [true, 1, "H", "AAA", ""])
	await _key("k", true)
	await _key("k", false)
	var lamp_early := false
	var t0 := Time.get_ticks_msec()
	while sm.running and Time.get_ticks_msec() - t0 < 45000:
		await process_frame
		if sm.phase < 4 and ctrl._lit_letter != "":
			lamp_early = true
	print("  (durée : %.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var order := []
	for t in sm.seen:
		if order.is_empty() or order[-1] != t.left(3):
			order.append(t.left(3))
	check("quatre temps, dans l'ordre", order, ["1/4", "2/4", "3/4", "4/4"])
	check("la lampe ne s'allume qu'à la fin", lamp_early, false)
	var texts := "\n".join(sm.seen)
	check("chaque rotor est nommé, à l'aller et au retour", ["Rotor III, aller", "Rotor II, aller", "Rotor I, aller", "Faisceau de fils, vers le tableau", "Faisceau de fils, vers les rotors", "Réflecteur", "Rotor I, retour", "Rotor II, retour", "Rotor III, retour", "La lampe I"].all(func(t): return t in texts), true)
	check("même résultat qu'une frappe ordinaire", [main.hud.get_tape(), ctrl.enigma.get_positions(), ctrl._held_letter, ctrl.locked], [["H", "I"], "AAB", "", false])
	await _seconds(1.0)
	check("vue et pièces rendues", [cam.view()[0].is_equal_approx(view[0]), is_equal_approx(cam.view()[3], view[3]), main.cutaway.on, main.hud.trace_panel.visible, main.current_path.held], [true, true, false, false, false])
	check("le ruban se relit depuis AAA", "positions=AAA" in main.hud.tape_start, true)
	await _ctrl_key(KEY_E)
	await _key("a", true)
	await _key("a", false)
	await _key_code(KEY_ESCAPE)
	await _seconds(0.5)
	check("Échap abrège : la lettre est chiffrée quand même", [sm.running, main.hud.get_tape()[0], ctrl.enigma.get_positions(), ctrl._held_letter, main.cutaway.on], [false, "HA", "AAC", "", false])
	main.hud.clear_tape()


func _arrow(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	root.push_input(e)


## Appui bref, puis attente de l'arrivée à l'étage.
func _tap(code: Key) -> void:
	_arrow(code, true)
	_arrow(code, false)
	await _seconds(0.7)


func _follow() -> void:
	print("Suivre le signal aux flèches")
	var path: CurrentPath3D = main.current_path
	var marked := func(): return Array(main.hud._trace.text.split("\n")).filter(func(l): return "]>" in l)
	ctrl.apply_settings({"rotors": PackedStringArray(["I", "II", "III"]), "rings": "AAA", "positions": "AAA", "reflector": "B", "plugboard": "HB", "greek": "", "uhr": false})
	if not main.hud.trace_panel.visible:
		main.hud.toggle_trace()
	await _key("h", true)
	await _key("h", false)
	await _seconds(0.3)
	var stages: Array = path._stages
	check("neuf étages, sur les lignes du tableau", stages.map(func(s): return s.first), [0, 1, 2, 3, 4, 5, 6, 7, 8])
	var ordered := true
	for i in stages.size():
		ordered = ordered and stages[i].end > stages[i].start + 0.001 and (i == 0 or stages[i].start >= stages[i - 1].end - 0.001)
	check("étages dans l'ordre, sans se chevaucher", ordered, true)
	for i in 14:   # retour à la touche
		_arrow(KEY_LEFT, true)
		_arrow(KEY_LEFT, false)
	await _seconds(0.8)
	check("flèche gauche : retour à la touche", [is_zero_approx(path._shown), path.manual, marked.call().size()], [true, true, 0])
	await _tap(KEY_RIGHT)
	check("un appui à droite : tableau de connexions", [path.stage, marked.call().size(), "Tableau" in marked.call()[0], "H -> B" in marked.call()[0]], [0, 1, true, true])
	await _tap(KEY_RIGHT)
	check("puis le rotor de droite", [path.stage, "Rotor III" in marked.call()[0]], [1, true])
	await _seconds(1.0)
	check("le signal reste où on l'a laissé", path.stage, 1)
	await _tap(KEY_LEFT)
	check("un appui à gauche : étage précédent", path.stage, 0)
	var before := path._shown
	_arrow(KEY_RIGHT, true)
	await _seconds(1.5)
	_arrow(KEY_RIGHT, false)
	await _frames(2)
	var after := path._shown
	await _seconds(0.5)
	check("flèche maintenue : défilement, arrêté au relâchement", [after > before, after < path._total, is_equal_approx(path._shown, after)], [true, true, true])
	for i in 14:
		_arrow(KEY_RIGHT, true)
		_arrow(KEY_RIGHT, false)
	await _seconds(0.8)
	check("jusqu'à la lampe", is_equal_approx(path._shown, path._total), true)
	check("la machine n'a pas bougé", [ctrl.enigma.get_positions(), main.hud.get_tape()[0].right(1)], ["AAB", "H"])
	await _key("a", true)
	await _key("a", false)
	check("nouvelle lettre : le fil repart seul", path.manual, false)
	# Didacticiel : le fil est ralenti pendant les frappes guidées, et seulement là.
	main.tutorial.start()
	await main.tutorial.open_chapter(0, true)
	var i6: int = main.tutorial._steps.find_custom(func(s): return "Chiffrer la clé" in s.title)
	main.tutorial.go(i6)
	await _seconds(1.2)
	check("étape 6 : fil ralenti", [path.guided, main.hud.trace_panel.visible], [true, true])
	await _key("b", true)
	await _key("b", false)
	await _seconds(2.0)
	check("après 2 s, encore en chemin", [path._shown > 0.0, path._shown < path._total, main.tutorial._typed], [true, true, 1])
	check("les flèches sont expliquées", "Flèche droite" in main.tutorial._body.text, true)
	await _tap(KEY_RIGHT)
	check("les flèches marchent dans le didacticiel", path.manual, true)
	await _key("l", true)
	await _key("l", false)
	check("on peut taper la suite sans attendre", main.tutorial._typed, 2)
	main.tutorial.stop()
	await _frames(3)
	check("didacticiel fermé : vitesse ordinaire", path.guided, false)
	# M4 : la ligne du 4e rotor, sans modèle 3D, est marquée avec le réflecteur.
	ctrl.apply_settings({"greek": "Beta", "reflector": "B mince", "plugboard": ""})
	await _key("h", true)
	await _key("h", false)
	path.finish()
	path._set_shown(path._stages[4].end)
	check("M4 : 4e rotor et réflecteur ensemble", path.current_rows(), [4, 6])
	ctrl.apply_settings({"greek": "", "reflector": "B"})
	if main.hud.trace_panel.visible:
		main.hud.toggle_trace()
	main.hud.clear_tape()


## Une touche tenue remonte toujours, quoi qu'il arrive pendant l'appui.
func _held_keys() -> void:
	print("Touche tenue")
	ctrl.release_key()
	await _key("a", true)
	check("A enfoncée", ctrl._held_letter, "A")
	var up := InputEventKey.new()
	up.keycode = KEY_A
	up.physical_keycode = KEY_A
	up.ctrl_pressed = true
	root.push_input(up)
	await _frames(4)
	check("relâchée avec Ctrl enfoncé", ctrl._held_letter, "")
	await _key("a", true)
	await _key_code(KEY_F1)
	check("F1 pendant l'appui : la touche remonte", [main.hud.settings.visible, ctrl._held_letter], [true, ""])
	await _key("a", false)
	await _key_code(KEY_F1)
	ctrl.press_key("Q")
	ctrl._held_by_mouse = true
	main.hud.settings.toggle(true)
	check("touche tenue à la souris : elle remonte aussi", ctrl._held_letter, "")
	main.hud.settings.toggle(false)
	main.hud.clear_tape()
	await _key("b", true)
	await _key("b", false)
	check("la lettre suivante est tapée", [main.hud.get_tape()[0], ctrl._held_letter], ["B", ""])


## Une nouvelle frappe automatique remplace la précédente, sans s'y mêler.
func _one_typing() -> void:
	print("Une seule frappe automatique")
	ctrl.apply_settings(SettingsCode.complete({}))
	var line := SettingsCode.encode(ctrl.enigma)
	var plain := "WETTERBERICHT"
	main.open_link(line + "&text=" + SettingsCode.machine(SettingsCode.parse(line)).encode(plain))
	main.received.decipher(false)
	await _seconds(0.9)
	main.received.decipher(false)
	await _seconds(0.1)
	main.received.decipher(false)
	check("frappe en cours", ctrl.auto_typing, true)
	for i in 80:
		if not ctrl.auto_typing:
			break
		await _seconds(0.1)
	check("relancée deux fois : message exact", main.hud.get_tape()[1], plain)
	check("frappe finie, touche relâchée", [ctrl.auto_typing, ctrl._held_letter], [false, ""])
	main.received.decipher(false)
	main.received.close()
	check("arrêt immédiat, touche relâchée", [ctrl.auto_typing, ctrl._held_letter], [false, ""])
	main.hud.clear_tape()


func _greek_letters() -> void:
	print("Bague et position du 4e rotor")
	ctrl.apply_settings(SettingsCode.complete({}))
	var before := SettingsCode.encode(ctrl.enigma)
	for key in ["greek_ring", "greek_position"]:
		for v in ["7", "", "AB", "%3F"]:
			var err: String = main.open_link("greek=Beta;reflector=B mince;%s=%s" % [key, v])
			check("%s=%s refusé, sans rien changer" % [key, v], [err != "", SettingsCode.encode(ctrl.enigma)], [true, before])
	check("lettres valides acceptées", main.open_link("greek=Beta;reflector=B mince;greek_ring=c;greek_position=V"), "")
	check("4e rotor réglé", [ctrl.enigma.get_greek_ring(), ctrl.enigma.get_greek_position()], ["C", "V"])
	ctrl.apply_settings(SettingsCode.complete({}))


## Ctrl+V : un lien de réglages s'applique, au lieu d'être chiffré lettre à lettre.
func _paste() -> void:
	print("Lien de réglages collé")
	ctrl.apply_settings(SettingsCode.complete({}))
	var plain_line := SettingsCode.encode(ctrl.enigma)
	ctrl.apply_settings({"rotors": PackedStringArray(["II", "IV", "V"]), "rings": "BUL", "positions": "BLA", "plugboard": "AV BS"})
	var line := SettingsCode.encode(ctrl.enigma)
	var link: String = main.settings_link()
	main.hud.clear_tape()
	check("lien sans câble collé", main.paste("https://exemple.org/#" + plain_line), "")
	check("réglé, sans garder les anciens câbles", SettingsCode.encode(ctrl.enigma), plain_line)
	check("option --settings collée", [main.paste(link), SettingsCode.encode(ctrl.enigma)], ["", line])
	check("rien n'est tapé, pas de message", [main.hud.get_tape()[0], main.received.visible], ["", false])
	check("ligne partielle : le reste est gardé", [main.open_link("rings=AAA"), ctrl.enigma.get_plugboard()], ["", "AV BS"])
	check("lien abîmé refusé", [main.paste("#rotors=I-II-IX") != "", main.hud.get_tape()[0]], [true, ""])
	check("autre texte : chiffré", [main.paste("Guten Tag"), main.hud.get_tape()[0]], ["", "GUTENTAG"])
	ctrl.apply_settings(SettingsCode.complete({}))
	main.hud.clear_tape()


## Ruban plus long que ce que garde la session : ce qui reste doit se relire.
func _long_tape() -> void:
	print("Ruban trop long pour la session")
	SessionStore.path = "user://test_long_tape.cfg"
	ctrl.apply_settings(SettingsCode.complete({"rings": "BUL", "positions": "BLA", "plugboard": "AV BS"}))
	main.hud.clear_tape()
	var start: String = main.hud.tape_start
	var m := SettingsCode.machine(SettingsCode.parse(start))
	var text := "WETTERBERICHT".repeat(400)   # 5200 lettres
	main.hud.set_tape(text, m.encode(text))
	main._persist = true
	main._save_session()
	main._persist = false
	check("ruban à l'écran intact", [main.hud.get_tape()[0].length(), main.hud.tape_start], [5200, start])
	main._load_session()
	var tape: Array = main.hud.get_tape()
	check("5000 dernières lettres gardées", tape[0], text.right(5000))
	check("elles se relisent depuis le départ enregistré", SettingsCode.machine(SettingsCode.parse(main.hud.tape_start)).encode(tape[1]) == tape[0], true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SessionStore.path))
	SessionStore.path = "user://session.cfg"
	ctrl.apply_settings(SettingsCode.complete({}))
	main.hud.clear_tape()


func _decrypt_dialog() -> void:
	var hud = main.get_node("Hud")
	var original := SettingsCode.encode(ctrl.enigma)
	var previous: Array = hud.get_tape()
	var start: String = hud.tape_start
	var reference := "rotors=I-II-III&rings=AAA&positions=AAA&reflector=B"
	ctrl.apply_settings(SettingsCode.complete(SettingsCode.parse(reference)))
	hud.clear_tape()
	ctrl.type_text("AAAAA")
	var before := SettingsCode.encode(ctrl.enigma)
	for button in hud.get_children():
		if button is Button and button.text == "Déchiffrer":
			button.pressed.emit()
	await _frames(3)
	var dialog = hud.get_child(-1)
	check("fenêtre de déchiffrement", dialog is Window, true)
	if dialog is Window:
		dialog._load_tape()
		dialog._decrypt()
		check("départ du ruban", dialog.result.text, "AAAAA")
		check("copie disponible", dialog.copy.disabled, false)
		dialog.original = "ZZZZZ"
		dialog._decrypt()
		check("ruban incohérent signalé", dialog.result.text, "")
		dialog.line.text = "#" + reference
		dialog.cipher.text = "bdz go"
		dialog._decrypt()
		check("lien et groupes de lettres", dialog.result.text, "AAAAA")
		dialog.line.text = reference.replace("I-II-III", "I-I-III")
		dialog._decrypt()
		check("rotors en double refusés", dialog.result.text, "")
		check("copie désactivée", dialog.copy.disabled, true)
		dialog.line.text = reference
		dialog.cipher.text = "123"
		dialog._decrypt()
		check("message vide signalé", dialog.status.text.is_empty(), false)
		dialog.close_requested.emit()
		await _frames(3)
		check("fenêtre libérée", is_instance_valid(dialog), false)
	check("positions intactes", SettingsCode.encode(ctrl.enigma), before)
	check("ruban intact", hud.get_tape(), ["AAAAA", "BDZGO"])
	ctrl.apply_settings(SettingsCode.complete(SettingsCode.parse(original)))
	hud.set_tape(previous[0], previous[1])
	hud.tape_start = start
