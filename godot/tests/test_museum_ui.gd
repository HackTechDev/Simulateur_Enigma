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
	g.twin.show()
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
