# Scène principale du simulateur.
# Touches : F1 = réglages, F2 = coffret en bois, F3 = recentrer la vue (géré par la caméra),
#           F4 = remettre les rotors sur AAA et effacer le ruban, F5 = couvercle,
#           F6 = vue éclatée, F7 = fiches d'information, F8 = son, F9 = volet des rotors,
#           F10 = ouvrir ou fermer le coffret, F11 = manette d'alimentation,
#           Échap = remettre en place le rotor ou le réflecteur sorti.
# Les lettres A–Z sont réservées à la frappe (voir machine_controller.gd).
#
# Options de ligne de commande (après « -- »), pour les captures et démos :
#   --hide-box                    masque le coffret en bois
#   --hide "Nom1,Nom2"            masque les nœuds dont le nom commence par ces préfixes
#   --view yaw,pitch,distance     angle de caméra
#   --target x,y,z                point visé par la caméra (m)
#   --settings "clé=valeur;…"     réglages, ex. "rotors=II IV V;rings=BUL;positions=BLA;plugboard=AV BS"
#                                 autres clés : reflector (A, B, C, D, B mince, C mince), ukw_d,
#                                 greek (Beta, Gamma), greek_ring, greek_position, uhr (oui/non),
#                                 uhr_position (0–39)
#   --lid-closed                  couvercle fermé
#   --cover-closed                volet des rotors fermé
#   --show-settings               ouvre le panneau de réglages
#   --exploded                    vue éclatée
#   --info FICHE                  ouvre une fiche (rotors, reflector, lid…, voir info_sheets.gd)
#   --mute                        sans son
#   --preferences                 ouvre les préférences (Ctrl+P)
#   --help-shown                  affiche l'aide des commandes (Ctrl+A)
#   --slow LETTRE                 ralenti d'une touche (Ctrl+E)
#   --cutaway                     vue en coupe du mécanisme (Ctrl+M)
#   --tutorial                    ouvre le didacticiel (Ctrl+D)
#   --operator N                  mode opérateur (Ctrl+O), journée numéro N
#   --chapter N                   ouvre le didacticiel au chapitre N (1 à 6)
#   --trace                       affiche le trajet du courant (F12)
#   --fresh                       ignore la session enregistrée (réglages et ruban)
#   --full-detail                 sans allègement des petites pièces (voir detail_levels.gd)
#   --type TEXTE                  frappe automatique ; la dernière lettre reste enfoncée
#   --screenshot fichier.png      capture puis quitte (après la frappe éventuelle)
#   --quit-when-done              quitte après la frappe (utile avec --write-movie)
#   --box-closed                  coffret fermé (couvercle et porte)
#   --power N                     manette d'alimentation : 0 hell, 1 dunkel, 2 aus, 3 Sammler
#   --no-intro                    pas d'ouverture animée du coffret au lancement
# L'ouverture animée du coffret n'a lieu qu'en lancement interactif : ni script de test,
# ni capture, ni frappe automatique.
extends Node3D

@onready var machine: Node3D = $Machine
@onready var camera: Camera3D = $OrbitCamera
@onready var controller: Node = $MachineController
@onready var exploded: Node = $Exploded
@onready var sfx: Node = $Sfx
@onready var hud: CanvasLayer = $Hud
@onready var box: Node = $Box
@onready var rotor_handling: Node = $RotorHandling
@onready var reflector_wiring: Node = $ReflectorWiring

var _box_nodes: Array[Node3D] = []
var quit_dialog: ConfirmationDialog
var tutorial: Tutorial
var operator_day: OperatorDay
var form_panel: FormPanel
var received: ReceivedMessage
var cutaway: CutawayView
var slow_motion: SlowMotion
var current_path: CurrentPath3D
var preferences: Preferences
var preferences_panel: PreferencesPanel
var _typing_before_dialog := true


func _ready() -> void:
	EnigmaMaterials.apply(machine)
	if not "--full-detail" in OS.get_cmdline_user_args():
		DetailLevels.apply(machine)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_tune_for_compatibility()
	exploded.info_panel = hud.info
	# Le coffret en bois (« Box Assembly ») se masque pour mieux voir la machine.
	for n in machine.find_children("Box Assembly*", "Node3D", true, false):
		_box_nodes.append(n)
	_build_quit_dialog()
	current_path = CurrentPath3D.new()
	current_path.name = "CurrentPath"
	current_path.controller = controller
	current_path.hud = hud
	current_path.exploded = exploded
	machine.add_child(current_path)
	hud.current_path = current_path
	current_path.stage_changed.connect(hud._refresh_trace)
	var rocker := Rocker3D.new()
	rocker.name = "Rocker"
	rocker.controller = controller
	add_child(rocker)
	rocker.setup(machine)
	cutaway = CutawayView.new()
	cutaway.name = "Cutaway"
	cutaway.main = self
	add_child(cutaway)
	slow_motion = SlowMotion.new()
	slow_motion.name = "SlowMotion"
	slow_motion.main = self
	add_child(slow_motion)
	tutorial = Tutorial.new()
	tutorial.name = "Tutorial"
	tutorial.main = self
	hud.add_child(tutorial)
	operator_day = OperatorDay.new()
	operator_day.name = "OperatorDay"
	operator_day.main = self
	hud.add_child(operator_day)
	form_panel = FormPanel.new()
	form_panel.name = "FormPanel"
	form_panel.main = self
	hud.add_child(form_panel)
	received = ReceivedMessage.new()
	received.name = "ReceivedMessage"
	received.main = self
	hud.add_child(received)
	_setup_preferences(OS.get_cmdline_user_args())
	_restore_session(OS.get_cmdline_user_args())
	_apply_cmdline(OS.get_cmdline_user_args())
	if OS.has_feature("web"):
		_apply_url_settings()


# --- Réglages dans l'adresse (version web) --------------------------------------
# Le # de l'adresse porte les réglages (voir settings_code.gd), lus au lancement et quand
# on change l'adresse à la main ; il est réécrit à chaque changement de réglages, pour
# qu'on puisse copier le lien depuis la barre d'adresse.
var _url_callback: JavaScriptObject
var _writing_hash := false
const MESSAGE_MAX := 1500   # lettres : une adresse trop longue est coupée par certains logiciels


func _apply_url_settings() -> void:
	_read_hash()
	_url_callback = JavaScriptBridge.create_callback(func(_args): _read_hash())
	JavaScriptBridge.get_interface("window").addEventListener("hashchange", _url_callback)
	controller.settings_changed.connect(_write_hash)


func _read_hash() -> void:
	if _writing_hash:
		return
	var h: String = str(JavaScriptBridge.eval("window.location.hash", true))
	if h.trim_prefix("#").strip_edges() == "":
		return
	var err := open_link(h)
	if err != "":
		controller.show_hint("Adresse : " + err, 6.0)


func _write_hash() -> void:
	_writing_hash = true
	JavaScriptBridge.eval("history.replaceState(null, '', '#%s')" % (SettingsCode.encode(controller.enigma) + _text_part(received.cipher)), true)
	_writing_hash = false


## Lien vers la configuration courante : adresse de la page sur le web, sinon option
## --settings équivalente.
func settings_link() -> String:
	return _link(SettingsCode.encode(controller.enigma))


static func _text_part(cipher: String) -> String:
	return "" if cipher == "" else "&text=" + cipher


## Applique une ligne de réglages (adresse, --settings) ; avec un texte, c'est un message reçu.
func open_link(line: String) -> String:
	var st := SettingsCode.parse(line)
	var cipher := EnigmaMachine.letters_only(st.get("text", "")).left(MESSAGE_MAX)
	st.erase("text")
	if operator_day.visible:
		operator_day.stop()
	if tutorial.visible:
		tutorial.stop()
	if cipher == "":
		return controller.apply_settings(SettingsCode.complete(st) if SettingsCode.is_full(st) else st)
	var err: String = controller.apply_settings(SettingsCode.complete(st))
	if err == "":
		received.receive(cipher)
	return err


## Texte collé (Ctrl+V) : un lien de réglages ou de message s'ouvre, tout autre texte est
## chiffré. Renvoie un message d'erreur, ou "".
func paste(text: String) -> String:
	if not SettingsCode.parse(text).has("rotors"):
		return type_text(text)
	var err := open_link(text)
	if err == "" and not SettingsCode.parse(text).has("text"):
		controller.show_hint("Réglages du lien appliqués.", 2.5)
	return err


## Lien vers le message du ruban : réglages de départ et texte chiffré. Copie le lien et
## renvoie un message d'erreur, ou "".
func copy_message_link() -> String:
	var tape: Array = hud.get_tape()
	if tape[1] == "":
		return "Le ruban est vide : chiffrez d'abord un texte."
	if tape[1].length() > MESSAGE_MAX:
		return "Message trop long pour un lien : %d lettres au plus." % MESSAGE_MAX
	if SettingsCode.machine(SettingsCode.parse(hud.tape_start)).encode(tape[0]) != tape[1]:
		return "Les réglages ont changé en cours de ruban : effacez-le (F4) et retapez le message."
	DisplayServer.clipboard_set(_link(hud.tape_start + _text_part(tape[1])))
	return ""


func _link(code: String) -> String:
	if OS.has_feature("web"):
		var page: String = str(JavaScriptBridge.eval("window.location.href.split('#')[0]", true))
		return page + "#" + code
	return '--settings "%s"' % code.replace("&", ";")


# --- Fermeture de la fenêtre --------------------------------------------------
# La croix de la fenêtre demande confirmation au lieu de quitter tout de suite.
# (Dans le navigateur, fermer l'onglet ne passe pas par ici.)
func _build_quit_dialog() -> void:
	get_tree().auto_accept_quit = false
	quit_dialog = ConfirmationDialog.new()
	quit_dialog.title = "Quitter"
	quit_dialog.dialog_text = "Quitter le simulateur Enigma ?"
	quit_dialog.ok_button_text = "Quitter"
	quit_dialog.cancel_button_text = "Annuler"
	quit_dialog.dialog_hide_on_ok = true
	quit_dialog.confirmed.connect(func():
		_save_session()
		get_tree().quit())
	quit_dialog.visibility_changed.connect(_on_quit_dialog_visibility)
	add_child(quit_dialog)


# --- Préférences de l'application (voir preferences.gd) ---------------------------
func _setup_preferences(args: PackedStringArray) -> void:
	preferences = Preferences.new(self)
	preferences_panel = PreferencesPanel.new()
	preferences_panel.name = "Preferences"
	preferences_panel.main = self
	preferences_panel.prefs = preferences
	hud.add_child(preferences_panel)
	if "--script" in OS.get_cmdline_args() or _arg(args, "--screenshot") != "" \
			or _arg(args, "--type") != "" or "--quit-when-done" in args:
		return
	preferences.load_file()
	preferences.persist = true


# --- Session conservée (voir session_store.gd) -----------------------------------
# Restaurée au lancement interactif, sauf avec --fresh ; jamais en mode script, capture ou
# démonstration, ni avec --settings, pour que ces lancements soient reproductibles et
# n'écrasent pas la session de l'utilisateur.
var _persist := false
var _session_dirty := false
var _session_timer := 0.0


func _restore_session(args: PackedStringArray) -> void:
	_persist = not ("--script" in OS.get_cmdline_args() or "--fresh" in args
		or _arg(args, "--screenshot") != "" or _arg(args, "--type") != ""
		or "--quit-when-done" in args or _arg(args, "--settings") != "")
	if not _persist:
		return
	_load_session()
	var mark := func(_a = null, _b = null): _session_dirty = true
	tutorial.progress_changed.connect(mark)
	controller.settings_changed.connect(mark)
	controller.positions_changed.connect(mark)
	controller.key_pressed.connect(mark)
	controller.power_changed.connect(mark)
	hud.tape_changed.connect(mark)


func _load_session() -> void:
	var data := SessionStore.load_from(SessionStore.path)
	if data.has("settings"):
		var err: String = controller.apply_settings(SettingsCode.parse(data.settings))
		if err != "":
			push_warning("Session : " + err)
	hud.set_tape(data.get("tape_in", ""), data.get("tape_out", ""))
	if data.get("tape_in", "") != "":
		hud.tape_start = data.get("tape_start", "")
	if data.has("power"):
		controller.set_power_position(clampi(int(data.power), 0, controller.POWER_POSITIONS.size() - 1), false)
	if data.has("sound"):
		sfx.enabled = bool(data.sound)
	if data.get("tutorial") is Dictionary:
		tutorial.set_progress(data.tutorial)


func _process(delta: float) -> void:
	if _session_dirty:
		_session_timer += delta
		if _session_timer > 1.0:
			_save_session()


func _save_session() -> void:
	_session_dirty = false
	_session_timer = 0.0
	if not _persist:
		return
	var tape: Array = hud.get_tape()
	var settings := SettingsCode.encode(controller.enigma)
	var tape_start: String = hud.tape_start
	if not tutorial.user_state.is_empty():   # didacticiel ouvert : garder l'état de l'utilisateur
		tape = tutorial.user_state.tape
		settings = tutorial.user_state.line
		tape_start = tutorial.user_state.tape_start
	# Le début d'un ruban trop long n'est pas gardé : son départ avance d'autant.
	tape_start = SettingsCode.advanced(tape_start, tape[0].length() - SessionStore.TAPE_MAX)
	SessionStore.save_to(SessionStore.path, {
		"settings": settings,
		"tape_in": tape[0],
		"tape_out": tape[1],
		"tape_start": tape_start,
		"power": controller.power_position,
		"sound": sfx.enabled,
		"tutorial": tutorial.get_progress(),
	})


# --- Texte : chiffrer d'un coup, copier et enregistrer le ruban -----------------------

## Chiffre un texte d'un coup ; renvoie un message d'erreur, ou "".
func type_text(text: String) -> String:
	if not box.is_open or box.busy():
		return "Coffret fermé : F10 pour l'ouvrir."
	if _parts_out():
		return "Remettez d'abord le rotor ou le réflecteur en place (Échap)."
	if exploded.exploded:
		return "Quittez d'abord la vue éclatée (F6)."
	if EnigmaMachine.letters_only(text) == "":
		return "Aucune lettre à chiffrer."
	controller.type_text(text)
	return ""


func copy_tape() -> void:
	DisplayServer.clipboard_set(hud.tape_text())


func save_tape() -> void:
	save_files("enigma", "txt", "text/plain", [hud.tape_text().to_utf8_buffer()], "Ruban enregistré")


## Enregistre un ou plusieurs fichiers : boîte d'enregistrement sur ordinateur, téléchargement
## dans le navigateur. À partir du deuxième, le nom choisi reçoit un numéro.
func save_files(prefix: String, ext: String, mime: String, contents: Array, done: String) -> void:
	var name := "%s-%s.%s" % [prefix, Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_"), ext]
	if OS.has_feature("web"):
		for i in contents.size():
			JavaScriptBridge.download_buffer(contents[i], numbered(name, i), mime)
		return
	var dlg := FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.filters = PackedStringArray(["*." + ext])
	dlg.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	dlg.current_file = name
	dlg.title = "Enregistrer"
	dlg.file_selected.connect(func(path: String): write_files(path, contents, done))
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free())
	add_child(dlg)
	dlg.popup_centered_ratio(0.6)


func write_files(path: String, contents: Array, done: String) -> void:
	for i in contents.size():
		var f := FileAccess.open(numbered(path, i), FileAccess.WRITE)
		if f == null:
			controller.show_hint("Impossible d'écrire " + numbered(path, i), 4.0)
			return
		f.store_buffer(contents[i])
	controller.show_hint("%s : %s" % [done, path], 4.0)


static func numbered(path: String, i: int) -> String:
	return path if i == 0 else "%s-%d.%s" % [path.get_basename(), i + 1, path.get_extension()]


func _notification(what: int) -> void:
	# Ouverture à l'image suivante : la demande de fermeture est propagée à tous les nœuds,
	# y compris à la boîte elle-même, qui la prend pour « Annuler » et programme sa fermeture
	# (en différé) : ouverte tout de suite, elle se refermerait aussitôt.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and quit_dialog and not quit_dialog.visible:
		get_tree().process_frame.connect(quit_dialog.popup_centered, CONNECT_ONE_SHOT)


func _on_quit_dialog_visibility() -> void:
	# Tant que la boîte est ouverte, les lettres tapées ne vont pas à la machine.
	if quit_dialog.visible:
		_typing_before_dialog = controller.typing_enabled
		controller.typing_enabled = false
		quit_dialog.get_cancel_button().grab_focus()
	else:
		controller.typing_enabled = _typing_before_dialog


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	# Pendant le ralenti, seuls Échap et Ctrl+E agissent : ils l'abrègent.
	if slow_motion.running:
		if event.keycode == KEY_ESCAPE or (event.keycode == KEY_E and event.is_command_or_control_pressed()):
			slow_motion.skip()
		return
	if event.is_command_or_control_pressed():
		match event.keycode:
			KEY_E:
				if exploded.exploded:
					controller.show_hint("Quittez d'abord la vue éclatée (F6).", 2.5)
				elif tutorial.visible:
					controller.show_hint("Fermez d'abord le didacticiel (Ctrl+D).", 2.5)
				elif _machine_reachable("le ralenti"):
					slow_motion.toggle()
			KEY_A:
				hud.toggle_help()
			KEY_O:
				operator_day.toggle()
			KEY_D:
				if operator_day.visible:
					operator_day.stop()
				tutorial.toggle()
			KEY_M:
				if cutaway.on:
					cutaway.set_on(false)
				elif exploded.exploded:
					controller.show_hint("Quittez d'abord la vue éclatée (F6).", 2.5)
				elif _machine_reachable("la vue en coupe"):
					cutaway.set_on(true)
			KEY_P:
				preferences_panel.toggle()
			KEY_Q:   # même confirmation que la croix de la fenêtre (rien à quitter sur le web)
				if not OS.has_feature("web") and not quit_dialog.visible:
					quit_dialog.popup_centered()
			KEY_V:
				var err := paste(DisplayServer.clipboard_get())
				if err != "":
					controller.show_hint(err, 3.0)
			KEY_C:
				copy_tape()
				controller.show_hint("Ruban copié dans le presse-papiers.", 2.0)
		return
	# Ces commandes agissent sur des pièces que la vue en coupe cache : on en sort d'abord.
	if cutaway.on and event.keycode in [KEY_F2, KEY_F5, KEY_F6, KEY_F9, KEY_F10, KEY_ESCAPE]:
		cutaway.set_on(false)
	match event.keycode:
		KEY_F1:
			hud.settings.toggle(not hud.settings.visible)
		KEY_F12:
			hud.toggle_trace()
		KEY_F5:
			if _machine_reachable("le couvercle"):
				controller.set_lid_closed(not controller.is_lid_closed())
		KEY_F6:
			if exploded.exploded or _machine_reachable("la vue éclatée"):
				exploded.toggle()
		KEY_F10:
			if exploded.exploded or _parts_out():
				controller.show_hint("Revenez d'abord à la machine assemblée (F6, Échap).", 2.5)
			else:
				box.toggle()
		KEY_F11:
			if not box.is_open:
				controller.show_hint("Coffret fermé : F10 pour l'ouvrir.", 2.5)
			else:
				controller.set_power_position((controller.power_position + 1) % controller.POWER_POSITIONS.size())
		KEY_ESCAPE:
			rotor_handling.put_back()
			reflector_wiring.put_back()
		KEY_F7:
			hud.info.visible = not hud.info.visible
		KEY_F8:
			sfx.enabled = not sfx.enabled
			_session_dirty = true
		KEY_F9:
			if not exploded.exploded and _machine_reachable("le volet des rotors"):
				controller.set_rotor_cover_closed(not controller.is_rotor_cover_closed())
		KEY_F2:
			if not exploded.exploded:
				_set_box_visible(not _box_nodes[0].visible if _box_nodes else true)
		KEY_F4:
			controller.stop_auto_type()
			controller.reset()
			hud.clear_tape()


## Vue de face du tableau de connexions, pour regarder les câbles se brancher.
const PLUGBOARD_VIEW := [Vector3(0.0, 0.05, 0.15), 0.0, -14.0, 0.55]
const VIEW_TIME := 0.6


## Vrai si un changement de fiches peut être montré : machine assemblée, coffret ouvert.
func can_show_plugging() -> bool:
	return box.is_open and not box.busy() and not exploded.exploded and not cutaway.on \
			and not slow_motion.running and not _parts_out()


## Regarde le branchement en cours, puis rend sa vue à l'utilisateur (sauf s'il a bougé la
## caméra entre-temps).
func watch_plugging() -> void:
	var before: Array = camera.view()
	camera.fly_to(PLUGBOARD_VIEW, VIEW_TIME)
	while controller.plugboard.is_plugging():
		await get_tree().process_frame
	if not controller.plugboard.interrupted:
		await get_tree().create_timer(0.6).timeout
		var now: Array = camera.view()
		if not (now[0].is_equal_approx(PLUGBOARD_VIEW[0]) and is_equal_approx(now[1], PLUGBOARD_VIEW[1])
				and is_equal_approx(now[2], PLUGBOARD_VIEW[2]) and is_equal_approx(now[3], PLUGBOARD_VIEW[3])):
			return
	camera.fly_to(before, VIEW_TIME)


func _parts_out() -> bool:
	return rotor_handling.busy() or reflector_wiring.busy()


## Vrai si on peut agir sur la machine : coffret ouvert, rien de sorti. Sinon, une consigne.
func _machine_reachable(what: String) -> bool:
	if box.busy() or not box.is_open:
		controller.show_hint("Coffret fermé : F10 pour l'ouvrir.", 2.5)
		return false
	if _parts_out():
		controller.show_hint("Remettez d'abord le rotor ou le réflecteur en place avant %s (Échap)." % what, 2.5)
		return false
	return true


## Ouverture animée au lancement : coffret et couvercle fermés, puis tout s'ouvre.
## `quick` : les câbles sont déjà branchés quand la porte s'abaisse.
func _intro(quick := false) -> void:
	var cover_closed: bool = controller.is_rotor_cover_closed()
	box.set_open(false, false)
	controller.show_hint("")
	await get_tree().create_timer(0.1 if quick else 0.8).timeout
	await box.set_open(true)
	if quick:
		controller.plugboard.finish_plugging()
	controller.set_lid_closed(false)
	if not cover_closed:
		await get_tree().create_timer(controller.LID_TIME).timeout
		controller.set_rotor_cover_closed(false)


## Moteur Compatibility (navigateur, WebGL 2) : ombres plus tolérantes contre l'acné
## de la table, et éclairage un peu baissé (ce moteur rend plus clair que Mobile).
func _tune_for_compatibility() -> void:
	var sun := $Sun as DirectionalLight3D
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.5
	sun.light_energy *= 0.8
	($WorldEnvironment as WorldEnvironment).environment.ambient_light_energy *= 0.7


func _set_box_visible(v: bool) -> void:
	for n in _box_nodes:
		n.visible = v


func _apply_cmdline(args: PackedStringArray) -> void:
	if "--hide-box" in args:
		_set_box_visible(false)
	var hide := _arg(args, "--hide")
	if hide != "":
		for prefix in hide.split(","):
			for n in machine.find_children(prefix + "*", "Node3D", true, false):
				n.visible = false
	var settings := _arg(args, "--settings")
	if settings != "":
		var err := open_link(settings)
		if err != "":
			push_error(err)
	if "--box-closed" in args:
		box.set_open(false, false)
	var power := _arg(args, "--power")
	if power != "":
		controller.set_power_position(int(power), false)
	var interactive := not ("--script" in OS.get_cmdline_args() or "--no-intro" in args
		or "--box-closed" in args or "--hide-box" in args or _arg(args, "--screenshot") != ""
		or _arg(args, "--type") != "" or "--quit-when-done" in args or "--exploded" in args)
	if interactive and preferences.values.intro != "aucune":
		_intro(preferences.values.intro == "rapide")
	if "--preferences" in args:
		preferences_panel.toggle()
	if "--lid-closed" in args:
		controller.set_lid_closed(true, false)
	if "--cover-closed" in args:
		controller.set_rotor_cover_closed(true, false)
	if "--show-settings" in args:
		hud.settings.toggle(true)
	if "--help-shown" in args:
		hud.toggle_help()
	if "--tutorial" in args:
		tutorial.start()
	var chapter := _arg(args, "--chapter")
	if chapter != "":
		tutorial.start()
		tutorial.open_chapter(clampi(int(chapter), 1, tutorial._chapters.size()) - 1, true)
	var service := _arg(args, "--operator")
	if service != "":
		operator_day.start(int(service))
	if "--cutaway" in args:
		cutaway.set_on(true)
	var slow := _arg(args, "--slow")
	if slow != "":
		slow_motion.armed = true
		slow_motion.take(slow.to_upper().left(1))
	if "--trace" in args:
		hud.toggle_trace()
	if "--mute" in args:
		sfx.enabled = false
	if "--exploded" in args:
		await get_tree().process_frame   # la vue éclatée se prépare après les pivots
		exploded.set_exploded(true, false)
	var info := _arg(args, "--info")
	if info != "":
		hud.info.show_sheet(info)
		hud.info.visible = true
	var target := _arg(args, "--target")
	if target != "":
		var t := target.split_floats(",")
		camera.target = Vector3(t[0], t[1], t[2])
	var view := _arg(args, "--view")
	if view != "":
		var v := view.split_floats(",")
		camera.yaw_deg = v[0]
		camera.pitch_deg = v[1]
		camera.distance = v[2]
	camera._apply()
	_run_script(_arg(args, "--type"), _arg(args, "--screenshot"), "--quit-when-done" in args)


func _run_script(text: String, shot: String, quit_when_done: bool) -> void:
	if text == "" and shot == "":
		return
	for i in 30:  # laisse le temps au rendu (ombres) de se stabiliser
		await RenderingServer.frame_post_draw
	if text != "":
		await controller.auto_type(text.left(-1))
		controller.press_key(text.right(1))   # dernière lettre tenue : lampe allumée
		await get_tree().create_timer(0.4).timeout
	if shot != "":
		current_path.finish()   # fil du trajet (F12) dessiné en entier
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		print("Capture : ", shot, "  FPS=", Engine.get_frames_per_second())
	if shot != "" or quit_when_done:
		get_tree().quit()


static func _arg(args: PackedStringArray, name: String) -> String:
	var i := args.find(name)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else ""
