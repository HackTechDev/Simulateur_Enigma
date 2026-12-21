# Didacticiel (Ctrl+D) : un menu de chapitres, chacun fait d'étapes expliquées. Ce fichier
# contient le panneau, le menu, la frappe guidée et le premier chapitre (chiffrer une phrase
# pas à pas, puis la déchiffrer) ; les autres sont dans tutorial_chapters.gd.
#
# Clés d'une étape : title, text (texte ou Callable), view (VIEWS), enter (Callable), trace
# (panneau F12), wait_typing (« Suivant » attend la fin de la frappe), wait (Callable -> bool),
# action_label et action_button, reflector_out et check_pairs (réflecteur D sorti), cutaway (vue en coupe).
#
# Premier chapitre :
# Chaque étape règle une partie de la machine (rotors, bagues, réflecteur, tableau de
# connexions, position de départ), amène la caméra sur la pièce concernée et l'explique.
# Les réglages sont ceux d'un vrai message de l'opération Barbarossa (juillet 1941), vérifié
# par les tests, et la procédure d'indicateur de l'époque est suivie : position de base
# choisie par l'opérateur (WXC, transmise en clair), clé de message (BLA) chiffrée à partir
# d'elle (KCH, c'est l'en-tête « WXC KCH » du vrai message), puis texte chiffré à partir de
# la clé de message. Pendant la frappe, le didacticiel attend la bonne lettre : une autre
# lettre est annulée (rotors et ruban reviennent en arrière) et l'étape le signale.
class_name Tutorial
extends PanelContainer

signal progress_changed   # étape atteinte : à enregistrer

const ROTORS := ["II", "IV", "V"]
const RINGS := "BUL"
const REFLECTOR := "B"
const PLUGS := "AV BS CG DL FU HZ IN KM OW RX"
const GRUND := "WXC"   # position de base (Grundstellung), choisie par l'opérateur
const START := "BLA"   # clé de message (Spruchschlüssel), position de départ du texte
const KENN := "QF"     # deux lettres de remplissage devant le Kenngruppe (au choix)
const DEFAULT_PHRASE := "GUTEN TAG"

## Vues de caméra : cible, lacet, tangage (degrés), distance.
const VIEWS := {
	"overview": [Vector3(0, 0.13, 0), 25.0, -32.0, 1.1],
	"rotors": [Vector3(0, 0.085, -0.07), 15.0, -38.0, 0.36],
	"reflector": [Vector3(-0.065, 0.085, -0.07), -60.0, -22.0, 0.3],
	"plugboard": [Vector3(0, 0.05, 0.15), 0.0, -10.0, 0.45],
	"mechanism": CutawayView.VIEW,
	"windows": [Vector3(0, 0.1, -0.06), 0.0, -50.0, 0.4],
	"ukw": [Vector3(-0.01, 0.2, 0.09), 0.0, -12.0, 0.22],
	"keyboard": [Vector3(0, 0.07, 0.02), 0.0, -48.0, 0.55],
}
const KEY_1941 := {"rotors": ROTORS, "rings": RINGS, "reflector": REFLECTOR, "plugboard": PLUGS}
const CAMERA_TIME := 0.9
const SHIFT := 0.13   # décalage de la cible vers la droite, en fraction de la distance

var main: Node   # main.gd : contrôleur, caméra, HUD, coffret…

var chapter := -1            # -1 : menu des chapitres
var step := 0
var _chapters: Array[Dictionary] = []
var uhr_position := 0        # chapitre « Uhr »
var with_plugs := true       # chapitre « Avant mai 1940 »
var _steps: Array[Dictionary] = []
var _phrase := ""            # lettres à chiffrer (A–Z)
var _expected_out := ""      # texte chiffré attendu
var _key_out := ""           # clé de message chiffrée (KCH)
var _kenngruppe := ""        # groupe d'identification, en tête du texte
# Frappe en cours (clé de message ou phrase) : lettres attendues, résultat, fenêtres avant
# chaque lettre.
var _target := ""
var _target_out := ""
var _target_pos := PackedStringArray()
var _typed := 0              # lettres déjà tapées correctement
var _remark := ""            # message ponctuel (mauvaise lettre…)
var _trace_was_visible := false
## Réglages, ruban et caméra de l'utilisateur, rendus à la fermeture ; vide hors didacticiel.
var user_state := {}
## Progression, conservée d'un lancement à l'autre : chapitres terminés, et étape où chacun a été
## quitté (absente au début et à la fin d'un chapitre). Voir SessionStore.
var done := {}      # indice du chapitre -> true
var _replaying := false   # étapes passées rejouées à la reprise : sans animation
var resume := {}    # indice du chapitre -> étape

var _title: Label
var _counter: Label
var _body: RichTextLabel
var _phrase_edit: LineEdit
var _prev: Button
var _next: Button
var _action: Button
var _menu: VBoxContainer
var _menu_buttons: Array[Button] = []
var _restart_buttons: Array[Button] = []
var _chapters_button: Button


func _ready() -> void:
	visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.94)
	style.border_color = Color(0.83, 0.66, 0.29)
	style.set_border_width_all(1)
	style.set_content_margin_all(16)
	style.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", style)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -16
	offset_top = 146
	custom_minimum_size = Vector2(470, 0)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var head := HBoxContainer.new()
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 20)
	_title.add_theme_color_override("font_color", Color(0.95, 0.76, 0.31))
	_counter = Label.new()
	_counter.add_theme_color_override("font_color", Color(0.7, 0.68, 0.62))
	head.add_child(_title)
	head.add_child(_counter)
	box.add_child(head)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size = Vector2(470, 0)
	_body.add_theme_font_size_override("normal_font_size", 16)
	_body.add_theme_font_size_override("bold_font_size", 16)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "monospace"])
	_body.add_theme_font_override("mono_font", mono)
	_body.add_theme_font_size_override("mono_font_size", 15)
	box.add_child(_body)
	_phrase_edit = LineEdit.new()
	_phrase_edit.text = DEFAULT_PHRASE
	_phrase_edit.max_length = 60
	_phrase_edit.placeholder_text = "Phrase à chiffrer"
	box.add_child(_phrase_edit)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 6)
	box.add_child(_menu)
	_action = _button("", func(): _steps[step].action_button.call())
	box.add_child(_action)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_END
	_prev = _button("Précédent", func(): go(step - 1))
	_next = _button("Suivant", _go_next)
	var close := _button("Fermer (Ctrl+D)", stop)
	_chapters_button = _button("Chapitres", show_menu)
	nav.add_child(close)
	nav.add_child(_chapters_button)
	nav.add_child(_prev)
	nav.add_child(_next)
	box.add_child(nav)
	_build_chapters()


## Les boutons ne prennent pas le focus : les lettres tapées vont à la machine, et Entrée ou
## Espace ne les déclenchent pas par mégarde.
func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


func toggle() -> void:
	if visible:
		stop()
	else:
		start()


func start() -> void:
	var ctrl: Node = main.controller
	if not ctrl.key_pressed.is_connected(_on_key):
		ctrl.key_pressed.connect(_on_key)
	main.hud.settings.toggle(false)
	main.hud.info.visible = false
	_trace_was_visible = main.hud.trace_panel.visible
	if user_state.is_empty():
		_save_user_state()
		if main.cutaway.on:   # rendre la vue d'avant la coupe
			user_state.camera = main.cutaway._saved_view
	visible = true
	show_menu()


func _save_user_state() -> void:
	var e: EnigmaMachine = main.controller.enigma
	var cam: Node = main.camera
	user_state = {
		"settings": {"rotors": e.rotor_names.duplicate(), "rings": e.get_rings(), "positions": e.get_positions(),
			"reflector": e.reflector_name, "ukw_d": e.get_ukw_d_wiring(), "plugboard": e.get_plugboard(),
			"greek": e.greek_name, "greek_ring": e.get_greek_ring(), "greek_position": e.get_greek_position(),
			"uhr": e.uhr_enabled, "uhr_position": e.uhr_position},
		"line": SettingsCode.encode(e),
		"tape": main.hud.get_tape(),
		"tape_start": main.hud.tape_start,
		"camera": [cam.target, cam.yaw_deg, cam.pitch_deg, cam.distance],
	}


func _restore_user_state() -> void:
	if user_state.is_empty():
		return
	var st := user_state
	user_state = {}
	_apply(st.settings)
	main.hud.set_tape(st.tape[0], st.tape[1])
	main.hud.tape_start = st.tape_start
	_tween_camera(st.camera)


func show_menu() -> void:
	_leave_step()
	main.cutaway.set_on(false, false)
	chapter = -1
	step = 0
	_steps = []
	_remark = ""
	if main.hud.trace_panel.visible != _trace_was_visible:
		main.hud.toggle_trace()
	_title.text = "Didacticiel"
	_counter.text = ""
	_body.text = "Choisissez un chapitre. Chacun règle la machine à sa façon : vos réglages et votre ruban reviennent à la fermeture."
	_phrase_edit.visible = false
	_phrase_edit.release_focus()
	_action.visible = false
	_refresh_menu()
	_menu.visible = true
	for b in [_prev, _next, _chapters_button]:
		b.visible = false
	_fit()


## Chapitres terminés, et étape où reprendre chacun des autres.
func _refresh_menu() -> void:
	for i in _chapters.size():
		var c: Dictionary = _chapters[i]
		var state := ""
		if resume.has(i):
			state = "  -  reprendre à l'étape %d" % (resume[i] + 1)
		elif done.has(i):
			state = "  -  terminé"
		_menu_buttons[i].text = "%d. %s%s\n%s" % [i + 1, c.title, state, c.about]
		_menu_buttons[i].add_theme_color_override("font_color",
			Color(0.6, 0.85, 0.6) if done.has(i) else Color(0.88, 0.88, 0.88))
		_restart_buttons[i].visible = resume.has(i)


## Progression à enregistrer, et sa relecture (session.cfg peut avoir été modifié à la main).
func get_progress() -> Dictionary:
	return {"done": done.keys(), "resume": resume.duplicate(), "phrase": _phrase_edit.text, "uhr": uhr_position}


func set_progress(p: Dictionary) -> void:
	done = {}
	resume = {}
	for i in p.get("done", []):
		if i is int and i >= 0 and i < _chapters.size():
			done[i] = true
	var steps: Dictionary = p.get("resume", {})
	for i in steps:
		if i is int and i >= 0 and i < _chapters.size() and steps[i] is int and steps[i] > 0:
			resume[i] = steps[i]
	_phrase_edit.text = str(p.get("phrase", DEFAULT_PHRASE))
	uhr_position = clampi(int(p.get("uhr", 0)), 0, 39)


## Une étape atteinte : c'est là que le chapitre reprendra. La dernière le termine.
func _record_progress() -> void:
	resume.erase(chapter)
	if step == _steps.size() - 1:
		done[chapter] = true
	elif step > 0:
		resume[chapter] = step
	progress_changed.emit()


## Met la machine dans l'état où les étapes précédentes l'auraient laissée.
func _replay_before(target: int) -> void:
	if chapter == 0:
		_set_phrase(_phrase_edit.text)
	_replaying = true
	var uhr := uhr_position   # la première étape du chapitre de l'Uhr la remet à zéro
	for k in target:
		if _steps[k].has("enter") and not _steps[k].get("reflector_out", false):
			_steps[k].enter.call()
			uhr_position = uhr
	_replaying = false


## Ouvre un chapitre à l'étape où il a été quitté, ou au début.
func open_chapter(i: int, from_start := false) -> void:
	_leave_step()
	var run := _run
	chapter = i
	step = 0
	_steps = []
	_steps_reset()
	_menu.visible = false
	_body.text = "Préparation de la machine..."
	await _make_machine_ready()
	if run != _run or not visible:
		return
	main.hud.clear_tape()
	_steps = _chapters[i].steps.call()
	for b in [_prev, _next, _chapters_button]:
		b.visible = true
	var first: int = 0 if from_start else mini(resume.get(i, 0), _steps.size() - 1)
	_replay_before(first)
	go(first)


func _go_next() -> void:
	if step < _steps.size() - 1:
		go(step + 1)
	elif chapter < _chapters.size() - 1:
		open_chapter(chapter + 1)


## Interrompt ce que l'étape courante a lancé (frappe automatique, réflecteur sorti).
func _leave_step() -> void:
	_run += 1
	main.current_path.guided = false
	main.controller.stop_auto_type()


## Le panneau garde la taille de l'étape la plus grande si on ne la remet pas à zéro ;
## il reste calé contre le bord droit.
func _fit() -> void:
	_place_panel.call_deferred()


func _place_panel() -> void:
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	offset_left -= 16
	offset_right -= 16
	offset_top = 146
	offset_bottom = 146 + get_combined_minimum_size().y


func stop() -> void:
	visible = false
	_leave_step()
	main.cutaway.set_on(false, false)
	_steps = []
	chapter = -1
	_reflector_in()
	_phrase_edit.release_focus()
	if main.hud.trace_panel.visible != _trace_was_visible:
		main.hud.toggle_trace()
	_steps_reset()
	if main.controller.key_pressed.is_connected(_on_key):
		main.controller.key_pressed.disconnect(_on_key)
	main.controller.release_key()
	_restore_user_state()


## Coffret ouvert, couvercle ouvert, rien de sorti, pas de vue éclatée.
func _make_machine_ready() -> void:
	if main.exploded.exploded:
		main.exploded.set_exploded(false, false)
	main.cutaway.set_on(false, false)
	main.rotor_handling.put_back()
	await _reflector_in()
	if not main.reflector_wiring.pairs_changed.is_connected(_on_pairs_changed):
		main.reflector_wiring.pairs_changed.connect(_on_pairs_changed)
	if not main.box.is_open and not main.box.busy():
		await main.box.set_open(true)
	if main.controller.is_lid_closed():
		main.controller.set_lid_closed(false)


func go(i: int) -> void:
	i = clampi(i, 0, _steps.size() - 1)
	if chapter == 0 and step == 0 and i > 0:
		_set_phrase(_phrase_edit.text)
	if main.hud.trace_panel.visible != _steps[i].get("trace", false):
		main.hud.toggle_trace()
	_leave_step()
	main.current_path.guided = _steps[i].get("trace", false)
	step = i
	_remark = ""
	var s: Dictionary = _steps[i]
	if s.has("enter"):
		s.enter.call()
	if s.has("view"):
		_move_camera(s.view)
	main.cutaway.set_on(s.get("cutaway", false), false)
	if not s.get("reflector_out", false):
		_reflector_in()
	_phrase_edit.visible = chapter == 0 and i == 0
	if not _phrase_edit.visible:
		_phrase_edit.release_focus()
	_action.visible = s.has("action_button")
	if s.has("action_label"):
		_action.text = s.action_label
	_record_progress()
	_refresh()


func _refresh() -> void:
	if _steps.is_empty():
		return
	var s: Dictionary = _steps[step]
	_title.text = s.title
	_counter.text = "Chapitre %d · %d / %d" % [chapter + 1, step + 1, _steps.size()]
	var text: String = s.text.call() if s.text is Callable else s.text
	if _remark != "":
		text += "\n\n[color=#e5735f]" + _remark + "[/color]"
	_body.text = text
	_prev.disabled = step == 0
	var last := step == _steps.size() - 1
	_next.text = "Chapitre suivant" if last and chapter < _chapters.size() - 1 else "Suivant"
	_next.disabled = ((last and chapter == _chapters.size() - 1)
		or (s.get("wait_typing", false) and _typed < _target.length())
		or (s.has("wait") and not s.wait.call()))
	_fit()


func _move_camera(view: String) -> void:
	var cam: Node = main.camera
	var v: Array = VIEWS[view].duplicate()
	var from := [cam.target, cam.yaw_deg, cam.pitch_deg, cam.distance]
	# Le panneau occupe la droite de l'écran : la cible est décalée vers la droite de la
	# caméra (axe X de sa vue finale), pour que la pièce apparaisse à gauche du panneau.
	cam.target = v[0]
	cam.yaw_deg = v[1]
	cam.pitch_deg = v[2]
	cam.distance = v[3]
	cam._apply()
	v[0] = (v[0] as Vector3) + (cam.global_basis.x as Vector3) * (v[3] as float) * SHIFT
	cam.target = from[0]
	cam.yaw_deg = from[1]
	cam.pitch_deg = from[2]
	cam.distance = from[3]
	cam._apply()
	_tween_camera(v)


func _tween_camera(v: Array) -> void:
	main.camera.fly_to(v, CAMERA_TIME)


## Étape du tableau de connexions : les câbles se branchent un par un, même s'ils y étaient déjà.
func _plug_cables() -> void:
	var board: Node = main.controller.plugboard
	if _replaying:
		_apply({"plugboard": PLUGS})
	elif main.controller.enigma.get_plugboard() == PLUGS:
		board.replay()
	else:
		board.animate_changes = true
		_apply({"plugboard": PLUGS})
		board.animate_changes = false


func _apply(st: Dictionary) -> void:
	st = st.duplicate()
	if st.has("rotors"):
		st["rotors"] = PackedStringArray(st.rotors)
	var err: String = main.controller.apply_settings(st)
	if err != "":
		push_warning("Didacticiel : " + err)


# --- Phrase et texte attendu ----------------------------------------------------

func _steps_reset() -> void:
	_typed = 0
	_target = ""


## Machine témoin réglée sur une clé (rotors, rings, reflector, plugboard, ukw_d, uhr,
## uhr_position), à une position donnée.
static func witness(positions: String, key: Dictionary = KEY_1941) -> EnigmaMachine:
	var m := EnigmaMachine.new()
	m.set_rotors(PackedStringArray(key.rotors))
	m.set_rings(key.rings)
	if key.has("ukw_d"):
		m.set_ukw_d_wiring(key.ukw_d)
	m.set_reflector(key.reflector)
	m.set_plugboard(key.plugboard)
	m.set_uhr(key.get("uhr", false), key.get("uhr_position", 0))
	m.set_positions(positions)
	return m


## Règle toute la machine sur une clé, rotors à une position donnée.
func _set_machine(key: Dictionary, positions: String) -> void:
	var st := {"greek": "", "uhr": false}
	st.merge(key, true)
	st["positions"] = positions
	_apply(st)


func _set_phrase(text: String) -> void:
	_phrase = EnigmaMachine.letters_only(text)
	if _phrase == "":
		_phrase = EnigmaMachine.letters_only(DEFAULT_PHRASE)
		_phrase_edit.text = DEFAULT_PHRASE
	_expected_out = witness(START).encode(_phrase)
	_key_out = witness(GRUND).encode(START)
	# Kenngruppe : un des groupes du carnet du simulateur (fictif), précédé de deux lettres
	# au choix, pour former un groupe de cinq.
	var d := Time.get_date_dict_from_system()
	_kenngruppe = KENN + "ABC"
	for e in KeySheet.generate(d.year * 100 + d.month):   # carnet du mois, comme le panneau F1
		if e.day == d.day:
			_kenngruppe = KENN + String(e.groups[0])


## Prépare une frappe guidée : machine réglée sur `start`, ruban vide, `text` attendu.
func _begin_typing(text: String, start: String, key: Dictionary = KEY_1941) -> void:
	_set_machine(key, start)
	main.hud.clear_tape()
	_target = text
	_typed = 0
	var m := witness(start, key)
	_target_out = ""
	_target_pos = PackedStringArray()
	for ch in text:
		_target_pos.append(m.get_positions())
		_target_out += m.press_key(ch)
	_target_pos.append(m.get_positions())


static func _groups(s: String) -> String:
	var out := PackedStringArray()
	for i in range(0, s.length(), 5):
		out.append(s.substr(i, 5))
	return " ".join(out)


## Le message tel qu'il partait : en-tête (heure, nombre de lettres, position de base et clé
## chiffrée), puis le Kenngruppe et le texte chiffré en groupes de cinq.
func _transmitted() -> String:
	var body := _kenngruppe + _expected_out
	return "1840 = %d = %s %s =\n%s" % [body.length(), GRUND, _key_out, _groups(body)]


# --- Frappe -------------------------------------------------------------------------

func _on_key(input: String, output: String) -> void:
	if not visible or _steps.is_empty() or not _steps[step].get("wait_typing", false) or main.controller.auto_typing:
		return
	if _typed >= _target.length():
		_undo_last("Tout est déjà tapé : passez à l'étape suivante.")
		return
	var want := _target[_typed]
	if input != want:
		_undo_last("Vous avez tapé %s au lieu de %s : la machine a été remise comme avant cette lettre." % [input, want])
		return
	_typed += 1
	_remark = ""
	_last_in = input
	_last_out = output
	_refresh()


var _last_in := ""
var _last_out := ""


## Annule la dernière frappe : rotors remis sur leurs lettres précédentes, ruban raccourci.
func _undo_last(message: String) -> void:
	_remark = message
	var tape: Array = main.hud.get_tape()
	main.hud.set_tape(String(tape[0]).left(-1), String(tape[1]).left(-1))
	_undo_positions.call_deferred(_target_pos[_typed])
	_refresh()


func _undo_positions(positions: String) -> void:
	main.controller.release_key()
	main.controller._show_positions(positions)


## Ligne de suivi de la frappe : lettres tapées en couleur, texte chiffré obtenu.
func _progress(typed_label := "Clair", lit_label := "Chiffré") -> String:
	return "\n\n[code]%-8s: [color=#f2c14e]%s[/color]%s\n%-8s: %s[/code]" % [typed_label,
		_target.substr(0, _typed), _target.substr(_typed).to_lower(), lit_label, _target_out.substr(0, _typed)]


func _key_typing_text() -> String:
	var t := ""
	if _typed == 0:
		t = ("Les rotors sont sur la position de base [b]%s[/b]. Tapez la clé de message [b]%s[/b], "
			+ "en commençant par [b]%s[/b].") % [GRUND, START, START[0]]
	elif _typed < _target.length():
		t = "[b]%s[/b] est devenu [b]%s[/b]. Lettre suivante : [b]%s[/b]." % [_last_in, _last_out, _target[_typed]]
		t += ("\n\nLe fil avance lentement ; prenez la main pour le suivre. [b]Flèche droite[/b] : étage "
			+ "suivant ; [b]flèche gauche[/b] : étage précédent. Maintenez la flèche pour faire défiler le "
			+ "signal. Le tableau en bas à gauche marque l'étage où il se trouve.")
	else:
		t = ("La clé de message [b]%s[/b], chiffrée à partir de %s, donne [b]%s[/b]. L'en-tête du "
			+ "message portera « %s %s » : la position de base en clair, la clé chiffrée. C'est "
			+ "exactement l'en-tête du vrai message de 1941.") % [START, GRUND, _key_out, GRUND, _key_out]
	return t + _progress()


func _typing_text() -> String:
	var t := ""
	if _typed == 0:
		t = ("Tapez la phrase au clavier, une lettre après l'autre, en commençant par [b]%s[/b].\n\n"
			+ "À chaque touche, [b]le rotor de droite avance d'un cran avant[/b] que le courant passe : "
			+ "la même lettre tapée deux fois ne donne donc presque jamais la même lettre chiffrée. "
			+ "Le tableau en bas à gauche (F12) et le fil lumineux dans la machine montrent le chemin "
			+ "du courant.") % _target[0]
	elif _typed < _target.length():
		t = "[b]%s[/b] est devenu [b]%s[/b] : c'est la lampe qui s'est allumée.\n\n" % [_last_in, _last_out]
		if _typed == 1:
			t += ("Suivez le fil : le courant traverse le tableau de connexions, les trois rotors de "
				+ "droite à gauche (en jaune), le réflecteur, puis revient par les rotors et le "
				+ "tableau jusqu'à la lampe (en rouge). Les flèches gauche et droite le font reculer et avancer. ")
		t += "Lettre suivante : [b]%s[/b]." % _target[_typed]
	else:
		t = ("[b]%s[/b] est devenu [b]%s[/b]. La phrase est chiffrée ! Les fenêtres sont passées de "
			+ "%s à %s. Passez à l'étape suivante.") % [_last_in, _last_out, START, _target_pos[-1]]
	return t + _progress()


# --- Étapes ----------------------------------------------------------------------------

func _build_chapters() -> void:
	_chapters = [
		{"title": "Chiffrer une phrase", "steps": _encrypt_steps,
			"about": "De la clé du jour au message transmis, comme les opérateurs de 1940 à 1945."},
		{"title": "Déchiffrer un message reçu", "steps": TutorialChapters.decipher.bind(self),
			"about": "Trouver la bonne clé dans la feuille du mois, puis lire le message."},
		{"title": "Le double pas", "steps": TutorialChapters.double_step.bind(self),
			"about": "Comment les rotors avancent, et la bizarrerie de celui du milieu."},
		{"title": "Câbler le réflecteur D", "steps": TutorialChapters.ukw_d.bind(self),
			"about": "Douze cavaliers à poser pour lire un vrai message de 1945."},
		{"title": "L'Uhr", "steps": TutorialChapters.uhr.bind(self),
			"about": "Le boîtier à 40 positions qui rend les câbles non réciproques."},
		{"title": "Avant mai 1940", "steps": TutorialChapters.doubled_key.bind(self),
			"about": "La clé de message tapée deux fois, et la faille trouvée par les Polonais."},
	]
	for i in _chapters.size():
		var row := HBoxContainer.new()
		var b := _button("", open_chapter.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		_menu_buttons.append(b)
		var again := _button("Depuis le début", open_chapter.bind(i, true))
		row.add_child(again)
		_restart_buttons.append(again)
		_menu.add_child(row)
	_refresh_menu()


func _encrypt_steps() -> Array[Dictionary]:
	return [
		{
			"title": "Chiffrer une phrase",
			"view": "overview",
			"text": ("Ce didacticiel règle la machine pas à pas, puis vous fait chiffrer une phrase lettre "
				+ "par lettre, en suivant la procédure des opérateurs allemands.\n\nL'Enigma n'a que 26 "
				+ "lettres : ni espaces, ni chiffres, ni accents. Les opérateurs supprimaient les espaces "
				+ "ou les remplaçaient par X. Ici, « GUTEN TAG » devient [b]GUTENTAG[/b].\n\n"
				+ "Vous pouvez changer la phrase ci-dessous, puis cliquez sur « Suivant »."),
		},
		{
			"title": "La clé du jour",
			"view": "overview",
			"text": ("Pour se comprendre, l'expéditeur et le destinataire règlent leurs machines à "
				+ "l'identique, d'après la même [b]feuille de clés[/b] (Schlüsseltafel), changée chaque jour.\n\n"
				+ "Nous prenons la clé d'un vrai message de l'opération Barbarossa, en juillet 1941 :\n"
				+ "[code]Rotors    : II IV V\nBagues    : B U L\nRéflecteur: B\nFiches    : %s[/code]\n\n"
				+ "La feuille ne donne pas la position de départ des rotors : chaque message a la "
				+ "sienne, choisie par l'opérateur (voir plus loin).") % PLUGS,
		},
		{
			"title": "1. L'ordre des rotors",
			"view": "rotors",
			"enter": func(): _apply({"rotors": PackedStringArray(ROTORS)}),
			"text": ("Les [b]rotors[/b] (Walzen) sont des disques câblés : chacun remplace une lettre par une "
				+ "autre, et ce remplacement change à chaque cran. L'armée en avait 5 ; on en place 3, "
				+ "dans un ordre donné par la clé.\n\nLa machine a maintenant, de gauche à droite, les "
				+ "rotors [b]II, IV et V[/b].\n\nDans le simulateur, on peut aussi les échanger en les "
				+ "faisant glisser le long de leur axe."),
		},
		{
			"title": "2. Les bagues",
			"view": "rotors",
			"enter": func(): _apply({"rings": RINGS}),
			"text": ("Autour de chaque rotor tourne une [b]bague[/b] portant les lettres et l'encoche qui "
				+ "fait avancer le rotor voisin. La régler (Ringstellung) décale le câblage par rapport "
				+ "aux lettres affichées.\n\nLes bagues sont réglées sur [b]B, U et L[/b].\n\n"
				+ "Dans le simulateur, un double-clic sur un rotor le sort de la machine, et la molette "
				+ "tourne sa bague."),
		},
		{
			"title": "3. Le réflecteur",
			"view": "reflector",
			"enter": func(): _apply({"reflector": REFLECTOR}),
			"text": ("À gauche des rotors, le [b]réflecteur[/b] (Umkehrwalze) renvoie le courant dans les "
				+ "rotors par un autre chemin. Nous utilisons le réflecteur [b]B[/b].\n\n"
				+ "Deux conséquences : chiffrer et déchiffrer sont la même opération (le même réglage "
				+ "relit le message), et [b]aucune lettre ne peut être chiffrée en elle-même[/b], une "
				+ "faiblesse dont les cryptanalystes de Bletchley Park ont tiré parti."),
		},
		{
			"title": "4. Le tableau de connexions",
			"view": "plugboard",
			"enter": _plug_cables,
			"text": ("À l'avant, le [b]tableau de connexions[/b] (Steckerbrett) échange des paires de "
				+ "lettres, avant et après les rotors. Dix câbles sont branchés :\n[code]%s[/code]\n\n"
				+ "Le câble A–V fait entrer un A tapé dans les rotors comme un V. C'est l'élément qui "
				+ "multiplie le plus le nombre de clés possibles.\n\n"
				+ "Dans le simulateur, on branche un câble en cliquant sur deux douilles.") % PLUGS,
		},
		{
			"title": "5. Position de base et clé de message",
			"view": "windows",
			"enter": func():
				main.controller.release_key()
				main.controller._show_positions(GRUND),
			"text": ("Si tous les messages du jour partaient de la même position, l'ennemi aurait des "
				+ "dizaines de textes chiffrés de la même façon. L'opérateur choisit donc, pour chaque "
				+ "message :\n"
				+ "- une [b]position de base[/b] (Grundstellung), ici [b]%s[/b], transmise en clair ;\n"
				+ "- une [b]clé de message[/b] (Spruchschlüssel), ici [b]%s[/b], qui restera secrète.\n\n"
				+ "Les rotors sont tournés sur %s : les lettres sont en haut des rotors, et dans les "
				+ "fenêtres du couvercle quand on le ferme (F5). La molette sur un rotor le tourne d'un "
				+ "cran.") % [GRUND, START, GRUND],
		},
		{
			"title": "6. Chiffrer la clé de message",
			"view": "keyboard",
			"wait_typing": true,
			"trace": true,
			"enter": func(): _begin_typing(START, GRUND),
			"text": _key_typing_text,
		},
		{
			"title": "7. Régler la clé de message",
			"view": "windows",
			"enter": func():
				main.controller.release_key()
				main.controller._show_positions(START),
			"text": func(): return ("L'opérateur tourne maintenant les rotors sur la clé de message "
				+ "[b]%s[/b], en clair dans les fenêtres. C'est à partir de cette position que la phrase "
				+ "sera chiffrée.\n\nLe destinataire fera de même : rotors sur %s, il tape %s et ses "
				+ "lampes lui donnent %s, la position où commencer à déchiffrer.") % [START, GRUND, _key_out, START],
		},
		{
			"title": "8. Taper la phrase",
			"view": "keyboard",
			"wait_typing": true,
			"trace": true,
			"enter": func(): _begin_typing(_phrase, START),
			"text": _typing_text,
		},
		{
			"title": "9. Le message transmis",
			"view": "overview",
			"action_label": "Déchiffrer pour vérifier",
			"action_button": _decrypt,
			"text": func(): return ("Le message part en morse, avec son en-tête :\n"
				+ "[code][color=#f2c14e]%s[/color][/code]\n\n"
				+ "[b]1840[/b] : l'heure ; [b]%d[/b] : le nombre de lettres ; [b]%s %s[/b] : la position de "
				+ "base et la clé de message chiffrée. Le premier groupe, [b]%s[/b], est le "
				+ "[b]Kenngruppe[/b] : deux lettres au choix et un groupe de trois lettres de la feuille "
				+ "de clés (ici celle, fictive, du simulateur), qui indique au destinataire quelle clé "
				+ "du jour utiliser. Il n'est pas chiffré.\n\n"
				+ "« Déchiffrer pour vérifier » fait le travail du destinataire : rotors sur %s, %s "
				+ "donne %s ; rotors sur %s, le texte chiffré redonne la phrase.") % [
					_transmitted(), (_kenngruppe + _expected_out).length(), GRUND, _key_out, _kenngruppe,
					GRUND, _key_out, START, START],
		},
		{
			"title": "Pour aller plus loin",
			"view": "overview",
			"text": ("[b]F12[/b] affiche le chemin du courant pour chaque lettre, en texte et dans la machine.\n"
				+ "[b]F1[/b], onglet Messages : de vrais messages de 1930 à 1945 à déchiffrer.\n"
				+ "[b]F1[/b], onglet Carnet de clés : un mois de clés d'époque.\n"
				+ "[b]F1[/b], onglet Texte, ou [b]Ctrl+V[/b] : chiffrer un long texte d'un coup.\n\n"
				+ "Cette procédure est celle de 1940 à 1945. Avant mai 1940, la clé de message était "
				+ "tapée deux fois, une répétition qui a permis aux mathématiciens polonais de casser "
				+ "Enigma : c'est le sujet du chapitre 6.\n\n"
				+ "Ctrl+D ferme ce didacticiel."),
		},
	]


## Fait le travail du destinataire : la clé chiffrée redonne la clé de message, puis le
## texte chiffré redonne la phrase.
var _run := 0   # change à chaque étape : une vérification en cours s'arrête


func _decrypt() -> void:
	_run += 1
	var run := _run
	var ctrl: Node = main.controller
	ctrl.release_key()
	ctrl._show_positions(GRUND)
	main.hud.clear_tape()
	_remark = ""
	_refresh()
	await ctrl.auto_type(_key_out, 0.45, 0.3)
	if not visible or run != _run:
		return
	await get_tree().create_timer(0.6).timeout
	ctrl._show_positions(START)
	await get_tree().create_timer(0.6).timeout
	if not visible or run != _run:
		return
	ctrl.auto_type(_expected_out, 0.45, 0.3)


## Règle la machine et tape `text` toute seule (bouton de vérification d'un chapitre).
func _verify(text: String, start: String, key: Dictionary) -> void:
	_run += 1
	_set_machine(key, start)
	main.hud.clear_tape()
	main.controller.auto_type(text, 0.45, 0.3)


# --- Réflecteur D sorti de la machine --------------------------------------------------

## Sort le réflecteur et retire ses cavaliers. Il peut être en train de rentrer : on attend.
func _reflector_out() -> void:
	var run := _run
	var rw: Node = main.reflector_wiring
	while rw._moving:
		await get_tree().process_frame
	if run != _run or not visible:
		return
	if not rw.is_out():
		rw.take_out(false)
	if rw.is_out():
		rw.set_pairs(PackedStringArray())
	_refresh()


## Remet le réflecteur en place, sauf si l'étape affichée le veut dehors.
func _reflector_in() -> void:
	var rw: Node = main.reflector_wiring
	while rw._moving:
		await get_tree().process_frame
	if rw.is_out() and (_steps.is_empty() or not _steps[step].get("reflector_out", false)):
		await rw.put_back()


func _missing_pairs(target: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for p in target:
		if not main.reflector_wiring._pairs.has(p):
			out.append(p)
	return out


func _fill_reflector(target: PackedStringArray) -> void:
	_remark = ""
	main.reflector_wiring.set_pairs(target)
	_refresh()


## Une paire posée ou retirée à la souris : une mauvaise paire est retirée aussitôt.
func _on_pairs_changed() -> void:
	if not visible or _steps.is_empty() or not _steps[step].has("check_pairs"):
		return
	var rw: Node = main.reflector_wiring
	_remark = ""
	if rw.is_out():
		var good := PackedStringArray()
		for p in rw._pairs:
			if p in _steps[step].check_pairs:
				good.append(p)
			else:
				_remark = "La paire %s n'est pas dans la clé : son cavalier a été retiré." % p
		if good.size() != rw._pairs.size():
			rw.set_pairs(good)
	_refresh()
