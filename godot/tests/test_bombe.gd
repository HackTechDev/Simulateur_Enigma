extends SceneTree

var received := ""

func _initialize():
	run.call_deferred()

func run():
	var demo = load("res://scenes/bombe.tscn").instantiate()
	demo.transfer = func(line): received = line
	root.add_child(demo)
	assert(demo.drums.size() == 72 and demo.apply.disabled)
	demo.toggle()
	demo._process(6)
	demo.toggle()
	demo._process(2)
	assert(demo.elapsed == 6)
	demo.toggle()
	demo._process(10)
	assert(not demo.playing and not demo.apply.disabled)
	demo.apply.pressed.emit()
	var m := SettingsCode.machine(SettingsCode.parse(received))
	assert(m.encode("EDPUDNRGYSZRCXNUYTPOMRMBOFKTBZ") == "AUFKLXABTEILUNGXVONXKURTINOWAX")
	demo.rewind()
	assert(demo.elapsed == 0 and demo.apply.disabled)
	print("Bombe OK")
	quit()
