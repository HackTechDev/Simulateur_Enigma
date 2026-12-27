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
	g._workshop()
	for frame in 5:
		await process_frame
	var model = g.model
	var pos: Vector2 = model.global_position + model.camera.unproject_position(model.wheels[53].global_position + Vector3.BACK * 0.14)
	var tray: Vector2 = model.global_position + model.camera.unproject_position(model.TRAY + Vector3.BACK * 0.14)
	await drag(g, pos, tray)
	assert(model.detached == 53 and g.inspection.visible)
	check_instances(model.wheels[53])
	check_instances(model.wheels[54])
	await drag(g, tray, pos)
	assert(model.detached == -1 and not g.inspection.visible)
	g._step(4)
	await create_timer(0.75).timeout
	var loose: Vector3 = model.wheels[53].global_position + Vector3.BACK * 0.14
	var ring: Vector3 = model.marker.global_position + Vector3.BACK * 0.02
	await drag(g, model.global_position + model.camera.unproject_position(loose),
		model.global_position + model.camera.unproject_position(ring))
	assert(model.detached == -1)
	g._step(0)
	await create_timer(0.75).timeout
	for i in 108:
		assert(model.wheels[i].position == model.homes[i])
		check_instances(model.wheels[i])
	g.side.hide()
	g._walk()
	var start: Vector2 = model.walk.position
	var key := InputEventKey.new()
	key.keycode = KEY_Z
	key.pressed = true
	g.push_input(key)
	for i in 4:
		await process_frame
	key.pressed = false
	g.push_input(key)
	assert(model.walk.position.y < start.y and model.walk.keys.is_empty())
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	g.push_input(escape)
	await process_frame
	assert(not model.walk.active and is_instance_valid(g))
	g._compare()
	var table = g.page.get_child(-1)
	for i in 3:
		table.tabs[i].pressed.emit()
		await process_frame
		assert(g.twin.visible and g.bombe_marker.visible and g.enigma_marker.visible)
		assert(g.enigma_marker.caption == table.PAIRS[i][1])
		assert(g.bombe_marker.caption == table.PAIRS[i][0])
	assert(g.enigma_marker.bounds.size() == 26)
	g._timeline()
	assert(not g.twin.visible and not g.bombe_marker.visible and not g.enigma_marker.visible)
	g.twin.show()
	g._compare()
	g.side.hide()
	assert(g.twin.visible and not g.twin_toggle.disabled)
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


func drag(window: Window, start: Vector2, end: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = start
	window.push_input(press)
	await process_frame
	var motion := InputEventMouseMotion.new()
	motion.position = end
	motion.relative = end - start
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	window.push_input(motion)
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = end
	window.push_input(release)
	await process_frame


func check_instances(wheel: Node3D) -> void:
	for part in wheel.parts:
		var pose: Transform3D = part.group.multimesh.get_instance_transform(part.index)
		assert(pose.is_equal_approx(wheel.transform * part.offset))
