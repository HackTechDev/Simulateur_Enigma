# Vérification avec affichage, dans une session de test indépendante.
extends SceneTree


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for frame in 6:
		await process_frame
	for entry in main.hud.get_children():
		if entry is Button and entry.text == "Musée Bombe":
			entry.pressed.emit()
	var g = main.hud.get_child(-1)
	for frame in 6:
		await process_frame
	assert(g.visible and g is Window)
	g._audio(false)
	var original_size: Vector2i = g.size
	g.full.pressed.emit()
	await process_frame
	assert(g.size.x >= original_size.x)
	g.full.pressed.emit()
	await process_frame
	assert(g.size == original_size)
	var center: Vector2 = g.model.get_global_rect().get_center()
	await click(g, center)
	assert(g.side.visible)
	g.side.hide()
	await process_frame
	g.model.visit(true)
	await process_frame
	var file_pos: Vector2 = g.model.camera.unproject_position(Vector3(-3.45, -0.23, -0.32))
	await click(g, g.model.global_position + file_pos)
	assert(g.side.visible)
	g.model.visit(false)
	g.twin.show()
	g.size = Vector2i(780, 560)
	await process_frame
	assert(g.column.size.x <= g.size.x)
	for i in HistoricalMessages.MESSAGES.size():
		g._document(i)
		g._transfer()
		assert(g.transfer_status.text.begins_with("Réglages appliqués"))
		var expected := SettingsCode.machine(HistoricalMessages.MESSAGES[i].settings)
		assert(SettingsCode.encode(main.controller.enigma) == SettingsCode.encode(expected))
	for frame in 4:
		await process_frame
	assert(g.twin.get_child(0).world_3d == main.get_world_3d())
	g.close_requested.emit()
	await create_timer(0.3).timeout
	assert(not is_instance_valid(g))
	print("Musée : intégration validée")
	quit()


func click(window: Window, point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		window.push_input(event)
		await process_frame
