# Didacticiel (Ctrl+D) : chiffrer une phrase pas à pas, des réglages de la machine jusqu'au
# texte chiffré, puis le vérifier en le déchiffrant.
#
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
	"windows": [Vector3(0, 0.1, -0.06), 0.0, -50.0, 0.4],
	"keyboard": [Vector3(0, 0.07, 0.02), 0.0, -48.0, 0.55],
}
const CAMERA_TIME := 0.9
const SHIFT := 0.13   # décalage de la cible vers la droite, en fraction de la distance

var main: Node   # main.gd : contrôleur, caméra, HUD, coffret…

var step := 0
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

var _title: Label
var _counter: Label
var _body: RichTextLabel
var _phrase_edit: LineEdit
var _prev: Button
var _next: Button
var _action: Button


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
	_body.add_theme_font_size_override("mono_font_size", 16)
	box.add_child(_body)
	_phrase_edit = LineEdit.new()
	_phrase_edit.text = DEFAULT_PHRASE
	_phrase_edit.max_length = 60
	_phrase_edit.placeholder_text = "Phrase à chiffrer"
	box.add_child(_phrase_edit)
	_action = _button("", func(): _steps[step].action_button.call())
	box.add_child(_action)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_END
	_prev = _button("Précédent", func(): go(step - 1))
	_next = _button("Suivant", func(): go(step + 1))
	var close := _button("Fermer (Ctrl+D)", stop)
	nav.add_child(close)
	nav.add_child(_prev)
	nav.add_child(_next)
	box.add_child(nav)
	_build_steps()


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
	visible = true
	await _make_machine_ready()
	go(0)


func stop() -> void:
	visible = false
	_run += 1
	main.controller.stop_auto_type()
	_phrase_edit.release_focus()
	if main.hud.trace_panel.visible != _trace_was_visible:
		main.hud.toggle_trace()
	_steps_reset()
	if main.controller.key_pressed.is_connected(_on_key):
		main.controller.key_pressed.disconnect(_on_key)


## Coffret ouvert, couvercle ouvert, rien de sorti, pas de vue éclatée.
func _make_machine_ready() -> void:
	if main.exploded.exploded:
		main.exploded.set_exploded(false, false)
	main.rotor_handling.put_back()
	main.reflector_wiring.put_back()
	if not main.box.is_open and not main.box.busy():
		await main.box.set_open(true)
	if main.controller.is_lid_closed():
		main.controller.set_lid_closed(false)


func go(i: int) -> void:
	i = clampi(i, 0, _steps.size() - 1)
	if step == 0 and i > 0:
		_set_phrase(_phrase_edit.text)
	if main.hud.trace_panel.visible != _steps[i].get("trace", false):
		main.hud.toggle_trace()
	main.controller.stop_auto_type()
	_run += 1
	step = i
	_remark = ""
	var s: Dictionary = _steps[i]
	if s.has("enter"):
		s.enter.call()
	if s.has("view"):
		_move_camera(s.view)
	_phrase_edit.visible = i == 0
	if i != 0:
		_phrase_edit.release_focus()
	_action.visible = s.has("action_button")
	if s.has("action_label"):
		_action.text = s.action_label
	_refresh()


func _refresh() -> void:
	var s: Dictionary = _steps[step]
	_title.text = s.title
	_counter.text = "%d / %d" % [step + 1, _steps.size()]
	var text: String = s.text.call() if s.text is Callable else s.text
	if _remark != "":
		text += "\n\n[color=#e5735f]" + _remark + "[/color]"
	_body.text = text
	_prev.disabled = step == 0
	_next.disabled = step == _steps.size() - 1 or (s.get("wait_typing", false) and _typed < _target.length())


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
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(t: float):
		cam.target = (from[0] as Vector3).lerp(v[0], t)
		cam.yaw_deg = lerpf(from[1], v[1], t)
		cam.pitch_deg = lerpf(from[2], v[2], t)
		cam.distance = lerpf(from[3], v[3], t)
		cam._apply(), 0.0, 1.0, CAMERA_TIME)


func _apply(st: Dictionary) -> void:
	var err: String = main.controller.apply_settings(st)
	if err != "":
		push_warning("Didacticiel : " + err)


# --- Phrase et texte attendu ----------------------------------------------------

func _steps_reset() -> void:
	_typed = 0
	_target = ""


## Machine témoin réglée sur la clé du jour, à une position donnée.
static func _reference(positions: String) -> EnigmaMachine:
	var m := EnigmaMachine.new()
	m.set_rotors(ROTORS)
	m.set_rings(RINGS)
	m.set_reflector(REFLECTOR)
	m.set_plugboard(PLUGS)
	m.set_positions(positions)
	return m


func _set_phrase(text: String) -> void:
	_phrase = EnigmaMachine.letters_only(text)
	if _phrase == "":
		_phrase = EnigmaMachine.letters_only(DEFAULT_PHRASE)
		_phrase_edit.text = DEFAULT_PHRASE
	_expected_out = _reference(START).encode(_phrase)
	_key_out = _reference(GRUND).encode(START)
	# Kenngruppe : un des groupes du carnet du simulateur (fictif), précédé de deux lettres
	# au choix, pour former un groupe de cinq.
	var d := Time.get_date_dict_from_system()
	_kenngruppe = KENN + "ABC"
	for e in KeySheet.generate(d.year * 100 + d.month):   # carnet du mois, comme le panneau F1
		if e.day == d.day:
			_kenngruppe = KENN + String(e.groups[0])


## Prépare une frappe guidée : machine réglée sur `start`, ruban vide, `text` attendu.
func _begin_typing(text: String, start: String) -> void:
	_apply({"rotors": PackedStringArray(ROTORS), "rings": RINGS, "reflector": REFLECTOR,
		"plugboard": PLUGS, "positions": start, "greek": "", "uhr": false})
	main.controller.release_key()
	main.controller._show_positions(start)
	main.hud.clear_tape()
	_target = text
	_typed = 0
	var m := _reference(start)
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
	if not visible or not _steps[step].get("wait_typing", false) or main.controller.auto_typing:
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
func _progress() -> String:
	return "\n\n[code]Clair   : [color=#f2c14e]%s[/color]%s\nChiffré : %s[/code]" % [
		_target.substr(0, _typed), _target.substr(_typed).to_lower(), _target_out.substr(0, _typed)]


func _key_typing_text() -> String:
	var t := ""
	if _typed == 0:
		t = ("Les rotors sont sur la position de base [b]%s[/b]. Tapez la clé de message [b]%s[/b], "
			+ "en commençant par [b]%s[/b].") % [GRUND, START, START[0]]
	elif _typed < _target.length():
		t = "[b]%s[/b] est devenu [b]%s[/b]. Lettre suivante : [b]%s[/b]." % [_last_in, _last_out, _target[_typed]]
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
				+ "tableau jusqu'à la lampe (en rouge). ")
		t += "Lettre suivante : [b]%s[/b]." % _target[_typed]
	else:
		t = ("[b]%s[/b] est devenu [b]%s[/b]. La phrase est chiffrée ! Les fenêtres sont passées de "
			+ "%s à %s. Passez à l'étape suivante.") % [_last_in, _last_out, START, _target_pos[-1]]
	return t + _progress()


# --- Étapes ----------------------------------------------------------------------------

func _build_steps() -> void:
	_steps = [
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
			"enter": func(): _apply({"plugboard": PLUGS}),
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
				+ "Cette procédure est celle de 1940 à 1945. Avant mai 1940, la position de base était "
				+ "donnée par la feuille de clés et la clé de message était tapée deux fois, une "
				+ "répétition qui a permis aux mathématiciens polonais de casser Enigma.\n\n"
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
