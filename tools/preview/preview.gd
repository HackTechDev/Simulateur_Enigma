# Outil d'aperçu : charge un .glb, cadre la caméra en vue isométrique et enregistre une capture.
# Usage : godot --path tools/preview -- entree.glb sortie.png
extends Node3D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Usage : -- entree.glb sortie.png")
		get_tree().quit(1)
		return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(args[0], state) != OK:
		push_error("Chargement impossible : " + args[0])
		get_tree().quit(1)
		return
	var model := doc.generate_scene(state)
	add_child(model)

	# Boîte englobante de toutes les surfaces.
	var aabb := AABB()
	var first := true
	var tris := 0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b := m.global_transform * m.get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
		for s in m.mesh.get_surface_count():
			var idx = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
			tris += (idx.size() / 3) if idx else 0
	print("TAILLE_M=", aabb.size, " TRIANGLES=", tris)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	# Ciel procédural : donne un éclairage ambiant et des reflets aux métaux.
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.sky = sky
	env.environment.background_mode = Environment.BG_SKY
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.3
	add_child(sun)

	var cam := Camera3D.new()
	var r := aabb.size.length() * 0.5
	cam.fov = 40.0
	cam.near = r * 0.01
	cam.far = r * 20.0
	add_child(cam)
	var dir := Vector3(1.0, 0.8, 1.2).normalized()
	cam.look_at_from_position(aabb.get_center() + dir * r / sin(deg_to_rad(cam.fov * 0.5)) * 1.05, aabb.get_center())

	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[1])
	get_tree().quit()
