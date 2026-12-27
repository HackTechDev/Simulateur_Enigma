extends SceneTree

const Gallery := preload("res://scripts/museum/gallery.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var g := Gallery.new()
	root.add_child(g)
	g.size = Vector2i(1260, 810)
	g.show()
	await process_frame
	assert(g.model.wheels.size() == 108)
	assert(g.model.wheels[0].get_child(0).mesh.get_surface_count() == 1)
	g._view(PI)
	assert(g.model.camera.position.z < 0)
	g._view(0)
	assert(g.model.pick(Vector2(g.model.viewport.size) * 0.5) == 1)
	g.model.separate(true)
	g.model.movement.custom_step(1.0)
	assert(g.model.loom.position.z < -1)
	g.model.selected.emit(2)
	assert(g.side.visible)
	g.model.separate(false)
	g._audio(true)
	assert(g.hum.playing)
	g._audio(false)
	assert(not g.hum.playing)
	g.play.pressed.emit()
	g._process(2.0)
	assert(g.meter.seconds == 2.0)
	assert(g.running and g.elapsed == 2.0)
	g._toggle()
	g._process(1.0)
	assert(g.elapsed == 2.0)
	g._power()
	assert(g.play.disabled)
	g._power()
	g._restart()
	g._process(25.0)
	assert(not g.running and g.elapsed == g.duration)
	g._history()
	for i in 6:
		g._chapter(i)
		var feedback := Label.new()
		g._answer(i, g.History.VISIT[i][4], feedback)
		feedback.free()
	assert(g.passed.size() == 6)
	g._archives()
	for i in HistoricalMessages.MESSAGES.size():
		g._document(i)
		g._restart()
		g._process(12)
		assert(g.last_char > 0 and g.last_char < g.printout.length())
		g._process(12)
		assert(g.receipt.text.begins_with("CONFORME"))
	g.model.visit(true)
	assert(g.model.room.visible and g.model.room.hands.size() == 3)
	g.model.visit(false)
	g.guided.button_pressed = true
	g._guide()
	g._process(13)
	assert(g.model.camera.position.z < 0)
	g.model.manual.emit()
	assert(not g.guided.button_pressed)
	assert(g.model.finishes[g.model.BRASS].roughness_texture != null)
	g.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	print("Musée : contrôles validés")
	quit()
