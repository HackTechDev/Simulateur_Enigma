# Lancer avec affichage. Mesure la vue 3D seule, sans les commandes du musée.
extends SceneTree

func _init() -> void:
	run.call_deferred()


func run() -> void:
	root.size = Vector2i(1100, 700)
	var model := preload("res://scripts/museum/exhibit.gd").new()
	model.batch_drums = not "--individual" in OS.get_cmdline_user_args()
	print("MultiMesh actif ", model.batch_drums)
	root.add_child(model)
	model.size = Vector2(1100, 700)
	for view in ["face", "proche", "salle"]:
		if view == "proche":
			model.distance = 2.8
			model.frame()
		elif view == "salle":
			model.visit(true)
		var calls: Array[int] = []
		for i in 20:
			model.animate(3.0 + i / 30.0, true, 24)
			await RenderingServer.frame_post_draw
			if i >= 5:
				calls.append(model.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		calls.sort()
		print(view, "   ", model.viewport.size, "   médiane ", calls[7], "   plage ", calls.front(), "–", calls.back())
		if "--captures" in OS.get_cmdline_user_args():
			model.viewport.get_texture().get_image().save_png("user://museum-" + view + ".png")
	model.queue_free()
	await process_frame
	quit()
