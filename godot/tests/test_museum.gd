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
	g._view(PI)
	assert(g.model.camera.position.z < 0)
	g._view(0)
	g.play.pressed.emit()
	g._process(2.0)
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
	g.queue_free()
	await process_frame
	print("Musée : contrôles validés")
	quit()
