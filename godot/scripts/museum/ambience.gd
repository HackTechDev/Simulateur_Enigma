# Boucle non musicale de quatre secondes, synthétisée une seule fois.
extends AudioStreamPlayer
var room_tone := false

func _ready() -> void:
	const RATE := 22050
	const COUNT := RATE * 4
	var data := PackedByteArray()
	data.resize(COUNT * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1940
	var air := 0.0
	for i in COUNT:
		var t := float(i) / RATE
		air = lerpf(air, rng.randf_range(-1, 1), 0.13)
		var motor := 0.22 * sin(TAU * 50 * t) + 0.09 * sin(TAU * 101 * t)
		var tick := exp(-90 * fmod(t, 0.125)) + 0.6 * exp(-130 * fmod(t, 0.08))
		var sample := air * 0.62 + motor * 0.4 if room_tone else motor + tick * (air + 0.09 * sin(TAU * 770 * t))
		var fade := minf(1, minf(i, COUNT - i) / 220.0)
		data.encode_s16(i * 2, int(clampf(sample, -1, 1) * 32000 * fade))
	var loop := AudioStreamWAV.new()
	loop.format = AudioStreamWAV.FORMAT_16_BITS
	loop.mix_rate = RATE
	loop.data = data
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = COUNT
	stream = loop
	volume_db = -24
