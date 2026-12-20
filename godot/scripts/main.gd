# Scène principale : machine Enigma fixe (étape 2).
# Touches : B = afficher/masquer le coffret en bois, F = recentrer la vue.
# Option de ligne de commande : -- --screenshot chemin.png [--hide-box] [--view yaw,pitch,distance]
extends Node3D

@onready var machine: Node3D = $Machine
@onready var camera: Camera3D = $OrbitCamera

var _box_nodes: Array[Node3D] = []

func _ready() -> void:
	# Le coffret en bois (« Box Assembly ») se masque pour mieux voir la machine.
	for n in machine.find_children("Box Assembly*", "Node3D", true, false):
		_box_nodes.append(n)
	var args := OS.get_cmdline_user_args()
	if "--hide-box" in args:
		_set_box_visible(false)
	var vi := args.find("--view")
	if vi >= 0 and vi + 1 < args.size():
		var v := args[vi + 1].split(",")
		camera.yaw_deg = float(v[0])
		camera.pitch_deg = float(v[1])
		camera.distance = float(v[2])
		camera._apply()
	var si := args.find("--screenshot")
	if si >= 0 and si + 1 < args.size():
		_screenshot(args[si + 1])

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		_set_box_visible(not _box_nodes[0].visible if _box_nodes else true)

func _set_box_visible(v: bool) -> void:
	for n in _box_nodes:
		n.visible = v

func _screenshot(path: String) -> void:
	for i in 120:  # laisse le temps aux ombres et à l'occlusion ambiante de se stabiliser
		await RenderingServer.frame_post_draw
	print("FPS=", Engine.get_frames_per_second(), " draw_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
