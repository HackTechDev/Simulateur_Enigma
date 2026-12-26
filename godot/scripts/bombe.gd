extends Control

# Extrait du scénario de référence de test_enigma.gd.
const KEY := "rotors=II-IV-V&rings=BUL&positions=BLA&reflector=B&plugs=AV-BS-CG-DL-FU-HZ-IN-KM-OW-RX"
const DURATION := 15.0
var transfer: Callable
var drums: Array[Node3D] = []
var elapsed := 0.0
var playing := false
var play := Button.new()
var apply := Button.new()
var caption := Label.new()
var progress := ProgressBar.new()

func _ready():
	var bg := ColorRect.new()
	bg.color = Color("101e21")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	add_child(layout)
	layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	layout.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "BOMBE    /    BLETCHLEY PARK     •     Démonstration historique"
	title.modulate = Color("f6ce87")
	title.add_theme_font_size_override("font_size", 20)
	layout.add_child(title)
	var screen := SubViewportContainer.new()
	screen.size_flags_vertical = SIZE_EXPAND_FILL
	screen.stretch = true
	layout.add_child(screen)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	screen.add_child(view)
	_build(view)
	var message := Label.new()
	message.text = "BARBAROSSA   /   1941      EDPUD NRGYS ZRCXN UYTPO MRMBO FKTBZ"
	message.modulate = Color("92dec9")
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(message)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size.y = 78
	layout.add_child(caption)
	progress.max_value = DURATION
	progress.step = 0.01
	progress.show_percentage = false
	progress.custom_minimum_size.y = 8
	layout.add_child(progress)
	var controls := HFlowContainer.new()
	layout.add_child(controls)
	controls.add_child(play)
	play.pressed.connect(toggle)
	var reset := Button.new()
	reset.text = "Réinitialiser"
	reset.pressed.connect(rewind)
	controls.add_child(reset)
	controls.add_child(apply)
	apply.visible = transfer.is_valid()
	if transfer.is_valid():
		apply.text = "Appliquer les réglages à Enigma"
		apply.pressed.connect(func(): transfer.call(KEY))
	var close := Button.new()
	close.text = "Fermer"
	close.pressed.connect(func(): get_window().close_requested.emit() if transfer.is_valid() else get_tree().quit())
	controls.add_child(close)
	rewind()

func _part(parent: Node, mesh: Mesh, pos: Vector3, color: String):
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.42
	obj.material_override = mat
	obj.position = pos
	parent.add_child(obj)
	return obj

func _build(view: SubViewport):
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 12
	view.add_child(camera)
	var fit := func(): camera.size = maxf(6.7, 13.4 * view.size.y / maxf(view.size.x, 1))
	view.size_changed.connect(fit)
	fit.call()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -24, 0)
	sun.light_energy = 1.35
	view.add_child(sun)
	var panel := BoxMesh.new()
	panel.size = Vector3(13, 6.35, 0.45)
	_part(view, panel, Vector3.ZERO, "385453")
	var disk := CylinderMesh.new()
	disk.top_radius = 0.395
	disk.bottom_radius = 0.43
	disk.height = 0.3
	var pointer := BoxMesh.new()
	pointer.size = Vector3(0.055, 0.21, 0.03)
	for row in 6:
		for col in 12:
			var drum := Node3D.new()
			view.add_child(drum)
			drum.position = Vector3((col - 5.5) * 1.05, (2.5 - row), 0.38)
			drums.append(drum)
			var body = _part(drum, disk, Vector3.ZERO, ["c45640","468cb5","d6a440"][row % 3])
			body.rotation.x = PI / 2
			var hub = _part(drum, disk, Vector3(0,0,0.17), "172326")
			hub.rotation.x = PI / 2
			hub.scale = Vector3.ONE * 0.36
			_part(drum, pointer, Vector3(0,0.265,0.16), "fff3d4")

func rewind():
	playing = false
	elapsed = 0
	_refresh()

func toggle():
	if elapsed >= DURATION:
		rewind()
	playing = not playing
	_refresh()

func _process(delta):
	if playing:
		elapsed = minf(DURATION, elapsed + delta)
		playing = elapsed < DURATION
		_refresh()

func _refresh():
	progress.value = elapsed
	apply.disabled = elapsed < DURATION
	play.text = "Pause" if playing else ("Rejouer" if elapsed >= DURATION else ("Reprendre" if elapsed else "Démarrer"))
	for i in drums.size():
		drums[i].rotation.z = i * 0.7 + elapsed * (1.2 + floori(i / 12.0) * 0.43)
	if elapsed >= DURATION:
		caption.text = "Extrait en clair   AUFKL XABTE ILUNG XVONX KURTI NOWAX\nRotors II IV V   •   Bagues BUL   •   Positions BLA   •   Réflecteur B\nConnexions   AV BS CG DL FU HZ IN KM OW RX"
	elif elapsed >= 10:
		caption.text = "Les équipes vérifiaient les résultats avant la lecture des messages. Cet extrait provient des tests du simulateur. Les réglages sont déjà connus."
	elif elapsed >= 5:
		caption.text = "Les opératrices de la Royal Navy, surnommées les Wrens, préparaient et surveillaient les machines. Les tambours tournaient dans un bruit continu."
	else:
		caption.text = "En 1940, la première Bombe britannique entre en service à Bletchley Park. Cette maquette simplifiée illustre son mouvement. Le scénario de 1941 est préenregistré."
