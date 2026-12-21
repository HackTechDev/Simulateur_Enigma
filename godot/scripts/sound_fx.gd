# Bruitages synthétisés au démarrage (aucun fichier audio) : touches, crans des rotors,
# fiches, couvercle. Chaque son est un AudioStreamWAV 16 bits calculé une fois.
# play() varie légèrement la hauteur pour éviter l'effet mitraillette.
extends Node

const RATE := 44100

var enabled := true
var muted: Array[String] = []   # sons coupés dans les préférences
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	_streams["key_down"] = _render(0.09, _key_down)
	_streams["key_up"] = _render(0.05, _key_up)
	_streams["rotor_step"] = _render(0.06, _ratchet)
	_streams["detent"] = _render(0.03, _detent)
	_streams["plug_in"] = _render(0.10, _plug_in)
	_streams["plug_out"] = _render(0.07, _plug_out)
	_streams["lid"] = _render(0.25, _lid)
	for i in 8:   # plusieurs voix : un cran de rotor peut chevaucher la touche
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)


func play(name: String, volume_db := 0.0) -> void:
	if not enabled or name in muted or not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.volume_db = volume_db - 4.0   # marge : touche et cran de rotor se superposent
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play()


# --- Synthèse ------------------------------------------------------------------
# Chaque générateur reçoit le temps t (s) et renvoie un échantillon dans [-1, 1].

var _noise_state := 1941

func _noise() -> float:
	_noise_state = (_noise_state * 1103515245 + 12345) & 0x7fffffff
	return float(_noise_state) / 0x3fffffff - 1.0


func _tone(t: float, f: float, decay: float) -> float:
	return sin(TAU * f * t) * exp(-t / decay)


## Touche enfoncée : bruit sec de la tige qui bute, puis le choc sourd du basculeur.
func _key_down(t: float) -> float:
	var click := _noise() * exp(-t / 0.003) * 0.6
	var thump := _tone(t, 150.0, 0.025) * 0.7
	var body := _tone(t, 620.0, 0.012) * 0.25
	return click + thump + body


func _key_up(t: float) -> float:
	return _noise() * exp(-t / 0.002) * 0.35 + _tone(t, 900.0, 0.008) * 0.2


## Cran de rotor : deux claquements métalliques (cliquet puis ressort de crantage).
func _ratchet(t: float) -> float:
	var s := _tone(t, 2900.0, 0.006) * 0.35 + _tone(t, 4300.0, 0.004) * 0.2 + _noise() * exp(-t / 0.0015) * 0.3
	var t2 := t - 0.022
	if t2 > 0.0:
		s += _tone(t2, 3400.0, 0.005) * 0.3 + _noise() * exp(-t2 / 0.0012) * 0.2
	return s


func _detent(t: float) -> float:
	return _tone(t, 3600.0, 0.004) * 0.35 + _noise() * exp(-t / 0.001) * 0.25


func _plug_in(t: float) -> float:
	var push := _noise() * exp(-t / 0.02) * 0.15
	var t2 := t - 0.035
	if t2 > 0.0:
		push += _tone(t2, 1800.0, 0.006) * 0.4 + _tone(t2, 240.0, 0.02) * 0.4
	return push


func _plug_out(t: float) -> float:
	return _tone(t, 700.0, 0.01) * 0.4 + _noise() * exp(-t / 0.004) * 0.3


## Couvercle : choc sourd du métal sur le boîtier, avec un léger tintement.
func _lid(t: float) -> float:
	return _tone(t, 95.0, 0.06) * 0.8 + _tone(t, 1250.0, 0.03) * 0.12 + _noise() * exp(-t / 0.008) * 0.4


func _render(duration: float, gen: Callable) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var fade := minf(1.0, (n - i) / (0.004 * RATE))   # évite un clic en fin de son
		var v: float = clampf(gen.call(t) * fade, -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
