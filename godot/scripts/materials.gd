# Matériaux de finition, appliqués au chargement à la place des couleurs FreeCAD.
#
# Les couleurs de la CAO servent de classes : chaque surface est rangée d'après sa couleur
# (et son sous-ensemble), puis reçoit un matériau partagé. Le modèle n'a pas de coordonnées
# de texture : les textures sont projetées en triplanaire.
#   838383          pièces imprimées ou peintes      -> noir givré (peinture « wrinkle »)
#   e7e7e7, f6f6f6… visserie, tiges de touches, axes -> acier / aluminium
#   e7dbc6 (coffret) bois                            -> chêne teinté
#   959595 (coffret) compas et guides                -> aluminium brossé
#   laiton, cuivre (métalliques dans le glTF)        -> laiton patiné
#   blanc pur                                        -> lettres (mastic blanc), mat
class_name EnigmaMaterials
extends RefCounted

## Pièces dont la couleur CAO ne dit pas la finition voulue, par début de nom (les copies
## d'une même pièce portent un suffixe : « _002 »…).
const BY_NAME := {
	"Lamp Board Socket Plate": "black_paint",   # plaque noire autour des lampes, comme l'original
	"Thumb Wheel Number": "black_paint",        # molettes des rotors : noires, pas blanches
	"Thumb Wheel Latch": "steel",               # loquet de bague et son ressort
	"Wire Cover": "black_paint",                # anneau du câblage, entre bague et molette
	"Cable Tie Bar": "black_paint",             # barrettes isolantes derrière le tableau (bleu CAO)
}

static var _cache := {}


## Remplace les matériaux de toutes les surfaces sous `root`.
static func apply(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var in_box := _under(mi, "Box Assembly")
		# Les modèles convertis portent des coordonnées de texture (fcstd2glb.box_uv, en
		# mètres) ; sinon, projection triplanaire.
		var am := mi.mesh as ArrayMesh
		var uv := am != null and am.get_surface_count() > 0 \
				and (am.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV) != 0
		var kind := _by_name(String(mi.name))
		if kind != "":
			mi.material_override = _material(kind, Color.WHITE, uv)
			continue
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if src == null:
				continue
			var mat := _classify(src, in_box, uv)
			if mat:
				mi.set_surface_override_material(s, mat)


static func _by_name(name: String) -> String:
	for prefix in BY_NAME:
		if name.begins_with(prefix):
			return BY_NAME[prefix]
	return ""


static func _classify(src: StandardMaterial3D, in_box: bool, uv := false) -> Material:
	var hex := src.albedo_color.linear_to_srgb().to_html(false)
	if src.metallic > 0.5:
		return _material("brass", src.albedo_color)
	match hex:
		"838383", "818181", "646464", "4d4d4d":
			return _material("black_paint", Color.WHITE, uv)
		"e7e7e7", "f6f6f6", "a8a8a8", "d3d3d3", "cccccc":
			return _material("steel")
		"e7dbc6":
			return _material("wood", Color.WHITE, uv) if in_box else null
		"959595":
			return _material("aluminium")
		"00c600":
			return _material("felt") if in_box else null
		"0000ff":
			return _material("enamel") if in_box else null
		"ffffff", "ebebeb", "eaeaea":
			return _material("white_fill")
	return null


static func _material(kind: String, tint := Color.WHITE, uv := false) -> Material:
	var key := (kind if kind != "brass" else kind + tint.to_html()) + ("_uv" if uv else "")
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	match kind:
		"black_paint":
			m.albedo_color = Color(0.035, 0.035, 0.037)
			m.roughness = 0.62
			m.normal_enabled = true
			m.normal_texture = _noise_normal(0.09, 1.2)
			m.normal_scale = 0.35
			m.uv1_triplanar = not uv
			m.uv1_scale = Vector3.ONE * 90.0    # grain fin (le modèle est en mètres)
		"steel":
			m.albedo_color = Color(0.62, 0.62, 0.63)
			m.metallic = 0.85
			m.roughness = 0.38
		"aluminium":
			m.albedo_color = Color(0.75, 0.76, 0.78)
			m.metallic = 0.8
			m.roughness = 0.45
		"brass":
			m.albedo_color = tint.lerp(Color(0.62, 0.45, 0.16), 0.25)
			m.metallic = 0.92
			m.roughness = 0.32
		"felt":
			m.albedo_color = Color(0.09, 0.16, 0.08)
			m.roughness = 1.0
		"enamel":   # insigne du coffret : imprimé et rempli d'émail bleu (article)
			m.albedo_color = Color(0.05, 0.12, 0.55)
			m.roughness = 0.12
			m.clearcoat_enabled = true
			m.clearcoat = 1.0
		"white_fill":
			m.albedo_color = Color(0.86, 0.85, 0.80)
			m.roughness = 0.75
		"wood":
			m.albedo_texture = _wood_texture()
			m.roughness = 0.55
			m.uv1_triplanar = not uv
			m.uv1_scale = Vector3.ONE * 2.0
	_cache[key] = m
	return m


## Carte de normales de bruit, pour le grain de la peinture givrée.
static func _noise_normal(freq: float, bump: float) -> Texture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = freq
	n.seed = 1941
	var t := NoiseTexture2D.new()
	t.noise = n
	t.width = 256
	t.height = 256
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = bump
	return t


## Texture de bois : veines allongées sur une teinte chêne foncé, calculée une fois.
## Elle se raccorde sur ses bords (bruit pris sur un cercle en x, fondu enchaîné en y).
static func _wood_texture() -> Texture2D:
	var w := 256
	var h := 512
	var n := FastNoiseLite.new()
	n.seed = 48
	n.frequency = 0.02
	n.fractal_octaves = 3
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var light := Color(0.50, 0.33, 0.18)
	var dark := Color(0.27, 0.16, 0.08)
	for y in h:
		var t := float(y) / h
		for x in w:
			var v := _wood(n, x, y, w) * (1.0 - t) + _wood(n, x, y - h, w) * t
			img.set_pixel(x, y, light.lerp(dark, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _wood(n: FastNoiseLite, x: int, y: int, w: int) -> float:
	var a := TAU * x / w
	var r := w / TAU
	var d := n.get_noise_3d(cos(a) * r, sin(a) * r, y * 0.12) * 6.0
	var v := 0.5 + 0.5 * sin(TAU * 24.0 * x / w + d * 1.2)   # 24 veines par largeur
	var fine := n.get_noise_3d(cos(a) * r * 12.0, sin(a) * r * 12.0, y * 0.8) * 0.5 + 0.5
	return pow(v, 4.0) * 0.55 + fine * 0.45


static func _under(n: Node, name: String) -> bool:
	while n:
		if n.name == name:
			return true
		n = n.get_parent()
	return false
