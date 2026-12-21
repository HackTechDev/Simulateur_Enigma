# Morse (piste 60) : code international, durées et son. Un point dure une unité, un trait trois ;
# une unité sépare les signes d'une lettre, trois les lettres, sept les mots. À V mots par minute
# (mot étalon PARIS, 50 unités), l'unité dure 1,2 / V seconde.
#
# Le son d'un texte est assemblé à partir d'un point, d'un trait et de silences calculés une fois :
# c'est immédiat, même pour un long message.
class_name Morse
extends RefCounted

const CODE := {
	"A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.", "G": "--.",
	"H": "....", "I": "..", "J": ".---", "K": "-.-", "L": ".-..", "M": "--", "N": "-.",
	"O": "---", "P": ".--.", "Q": "--.-", "R": ".-.", "S": "...", "T": "-", "U": "..-",
	"V": "...-", "W": ".--", "X": "-..-", "Y": "-.--", "Z": "--..",
	"0": "-----", "1": ".----", "2": "..---", "3": "...--", "4": "....-", "5": ".....",
	"6": "-....", "7": "--...", "8": "---..", "9": "----.", "=": "-...-",
}
const RATE := 11025
const PITCH := 700.0
const RAMP := 0.005     # montée et descente du son : sans elles, chaque signe claque


static func unit(wpm: float) -> float:
	return 1.2 / wpm


## Signes d'un texte, lettres séparées par une espace et mots par « / ».
static func to_signs(text: String) -> String:
	var words := PackedStringArray()
	for w in text.to_upper().split(" ", false):
		var letters := PackedStringArray()
		for ch in w:
			if CODE.has(ch):
				letters.append(CODE[ch])
		words.append(" ".join(letters))
	return " / ".join(words)


## Son d'un texte et repères : {stream, starts}, où starts[i] est l'instant (s) où commence le
## i-ème caractère du texte.
static func render(text: String, wpm: float) -> Dictionary:
	var u := unit(wpm)
	var dot := _tone(u) + _silence(u)
	var dash := _tone(3.0 * u) + _silence(u)
	var letter_gap := _silence(2.0 * u)      # s'ajoute à l'unité qui suit chaque signe
	var word_gap := _silence(4.0 * u)
	var data := _silence(0.15)
	var starts := PackedFloat32Array()
	for ch in text.to_upper():
		starts.append(data.size() / 2.0 / RATE)
		if ch == " ":
			data.append_array(word_gap)
		elif CODE.has(ch):
			for s in CODE[ch]:
				data.append_array(dot if s == "." else dash)
			data.append_array(letter_gap)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return {"stream": w, "starts": starts}


static func _tone(duration: float) -> PackedByteArray:
	var n := roundi(duration * RATE)
	var out := PackedByteArray()
	out.resize(n * 2)
	for i in n:
		var edge := minf(i, n - 1 - i) / (RAMP * RATE)
		out.encode_s16(i * 2, int(sin(TAU * PITCH * i / RATE) * minf(edge, 1.0) * 14000.0))
	return out


static func _silence(duration: float) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(roundi(duration * RATE) * 2)
	return out


## Groupes de cinq lettres tirées au hasard, comme un texte chiffré.
static func exercise(groups: int, rng: RandomNumberGenerator) -> String:
	var out := PackedStringArray()
	for g in groups:
		var s := ""
		for i in 5:
			s += String.chr(65 + rng.randi_range(0, 25))
		out.append(s)
	return " ".join(out)


## Corrige une copie : {good, total, marks}, marks ayant un caractère par lettre attendue, « . »
## si elle est juste, « x » si elle est fausse, « _ » si elle manque ou si l'élève a laissé un trou
## (point, tiret ou espace souligné). Une lettre oubliée sans trou ne décale pas la suite.
static func correct(wanted: String, copy: String) -> Dictionary:
	var a := wanted.replace(" ", "")
	var b := ""
	for ch in copy.to_upper():
		if ch != " ":
			b += ch
	# Alignement au moindre coût (distance d'édition).
	var n := a.length()
	var m := b.length()
	var cost := []
	for i in n + 1:
		var row := PackedInt32Array()
		row.resize(m + 1)
		cost.append(row)
		for j in m + 1:
			if i == 0 or j == 0:
				cost[i][j] = i + j
			else:
				cost[i][j] = mini(cost[i - 1][j - 1] + int(a[i - 1] != b[j - 1]), mini(cost[i - 1][j], cost[i][j - 1]) + 1)
	var marks := ""
	var good := 0
	var i := n
	var j := m
	while i > 0:
		if j > 0 and cost[i][j] == cost[i - 1][j - 1] + int(a[i - 1] != b[j - 1]):
			if a[i - 1] == b[j - 1]:
				good += 1
				marks = "." + marks
			else:
				marks = ("_" if b[j - 1] in "._-?" else "x") + marks
			i -= 1
			j -= 1
		elif j > 0 and cost[i][j] == cost[i][j - 1] + 1:
			j -= 1
		else:
			marks = "_" + marks
			i -= 1
	return {"good": good, "total": n, "marks": marks}
