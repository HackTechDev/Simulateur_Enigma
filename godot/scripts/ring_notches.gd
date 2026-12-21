# Encoches des bagues selon le rotor (piste 41). Dans la CAO, le flanc gauche de chaque bague à
# lettres (l'anneau lisse où s'appuie le cliquet du rotor voisin) porte une seule encoche, taillée
# pour les rotors I, II et III. Ce flanc est retiré du maillage et refait au même profil, avec
# l'encoche, ou les deux des rotors VI à VIII, à la bonne lettre.
#
# Une encoche : un bord franc, que le cliquet pousse, puis une rampe droite qui le fait remonter.
# Son bord est aligné sur la dent de la roue à rochet, comme dans la CAO (les roues ont depuis été
# tournées d'un demi-cran par machine_controller.gd, piste 50).
#
# Cotes en mm dans le repère du pivot du rotor (x le long de l'axe) ; angles en degrés, comptés
# du haut vers l'arrière.
class_name RingNotches
extends RefCounted

const FACE_X := -14.33                       # face gauche de la bague
const BEVEL := 0.25
const BACK_X := -10.83                       # épaulement, contre la partie qui porte les lettres
const BORE := 31.1                           # un peu en dedans du chanfrein, pour couvrir le joint
const RIM := 37.1
const SHOULDER := 37.25
const BORE_LIMIT := 32.0                     # au-dessous : l'alésage de la CAO, conservé
const WALL_ANGLE := 90.0                     # bord de l'encoche quand le cliquet y tombe
const STEP := 360.0 / 26.0
const PLAIN_STEP := 5.0
## Profil d'une encoche : angle depuis son bord, rayon.
const FLOOR: Array[Vector2] = [Vector2(0, 33.6), Vector2(0.05, 33.42), Vector2(0.21, 33.27),
	Vector2(0.45, 33.16), Vector2(0.75, 33.10), Vector2(1.06, 33.11)]
const RAMP_END := 17.0

var _ring: MeshInstance3D
var _zero := 0                               # lettre en fenêtre à l'angle 0 du pivot
var _to_mesh := Transform3D.IDENTITY         # du repère du pivot (m) à celui du maillage
var _surfaces: Array = []                    # la bague sans son flanc : [tableaux, matériau]
var _rim_surface := 0                        # surface d'où vient le flanc
var _meshes := {}                            # encoches -> maillage
var _shown := ""


## À appeler le pivot à l'angle 0.
func _init(ring: MeshInstance3D, pivot: Node3D, zero_letter: int) -> void:
	_ring = ring
	_zero = zero_letter
	var to_pivot := pivot.global_transform.affine_inverse() * ring.global_transform
	_to_mesh = to_pivot.affine_inverse()
	for s in ring.mesh.get_surface_count():
		var arrays := ring.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var in_rim := PackedByteArray()      # 0 : ailleurs, 1 : alésage du flanc, 2 : flanc
		for v in verts:
			var p := to_pivot * v * 1000.0
			in_rim.append(0 if p.x > BACK_X + 0.02 else (1 if Vector2(p.y, p.z).length() < BORE_LIMIT else 2))
		var kept := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			var a := in_rim[idx[i]]
			var b := in_rim[idx[i + 1]]
			var c := in_rim[idx[i + 2]]
			if mini(a, mini(b, c)) > 0 and maxi(a, maxi(b, c)) == 2:
				_rim_surface = s
			else:
				kept.append_array([idx[i], idx[i + 1], idx[i + 2]])
		arrays[Mesh.ARRAY_INDEX] = kept
		_surfaces.append([arrays, ring.mesh.surface_get_material(s)])


## Taille les encoches aux lettres données (« Q », « ZM »…).
func show_letters(notches: String) -> void:
	if notches == _shown:
		return
	_shown = notches
	var count := _surfaces.size()
	var overrides: Array[Material] = []
	for s in count:
		overrides.append(_ring.get_surface_override_material(s))
	if not _meshes.has(notches):
		_meshes[notches] = _build(notches)
	_ring.mesh = _meshes[notches]
	for s in count:
		_ring.set_surface_override_material(s, overrides[s])
	_ring.set_surface_override_material(count, overrides[_rim_surface])


func _build(notches: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s in _surfaces:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s[0])
		mesh.surface_set_material(mesh.get_surface_count() - 1, s[1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := _profile(notches)
	for i in points.size():
		_segment(st, points[i], points[(i + 1) % points.size()])
	st.generate_tangents()
	st.commit(mesh)
	mesh.surface_set_material(_surfaces.size(), _surfaces[_rim_surface][1])
	return mesh


## Contour du flanc : (angle, rayon), dans l'ordre des angles, sur un tour.
func _profile(notches: String) -> Array[Vector2]:
	var walls: Array[float] = []
	for ch in notches:
		walls.append(fposmod(WALL_ANGLE + (ch.unicode_at(0) - 65 - _zero) * STEP, 360.0))
	walls.sort()
	var points: Array[Vector2] = []
	for i in walls.size():
		var wall := walls[i]
		points.append(Vector2(wall, RIM))
		for f in FLOOR:
			points.append(Vector2(wall + f.x, f.y))
		var from := wall + RAMP_END
		points.append(Vector2(from, RIM))
		var to: float = walls[i + 1] if i + 1 < walls.size() else walls[0] + 360.0
		var parts := ceili((to - from) / PLAIN_STEP)
		for k in range(1, parts):
			points.append(Vector2(lerpf(from, to, float(k) / parts), RIM))
	return points


func _segment(st: SurfaceTool, p: Vector2, q: Vector2) -> void:
	# Normales : lisses sur l'anneau, à plat dans l'encoche.
	var np := _at(0, 1, p.x)
	var nq := _at(0, 1, q.x)
	if minf(p.y, q.y) < RIM - 0.01:   # marge : Vector2 est en simple précision
		var along := _at(0, q.y, q.x) - _at(0, p.y, p.x)
		np = Vector3.RIGHT.cross(along).normalized()   # vers l'extérieur du métal
		nq = np
	var left := Vector3.LEFT
	var bevel_x := FACE_X + BEVEL
	_quad(st, [_at(bevel_x, p.y, p.x), _at(BACK_X, p.y, p.x), _at(BACK_X, q.y, q.x), _at(bevel_x, q.y, q.x)],
		[np, np, nq, nq])
	_quad(st, [_at(FACE_X, p.y - BEVEL, p.x), _at(bevel_x, p.y, p.x), _at(bevel_x, q.y, q.x), _at(FACE_X, q.y - BEVEL, q.x)],
		[(np + left).normalized(), (np + left).normalized(), (nq + left).normalized(), (nq + left).normalized()])
	if p.x == q.x:
		return   # le bord franc n'a pas d'épaisseur vue de côté
	_quad(st, [_at(FACE_X, BORE, p.x), _at(FACE_X, p.y - BEVEL, p.x), _at(FACE_X, q.y - BEVEL, q.x), _at(FACE_X, BORE, q.x)],
		[left, left, left, left])
	_quad(st, [_at(BACK_X, p.y, p.x), _at(BACK_X, SHOULDER, p.x), _at(BACK_X, SHOULDER, q.x), _at(BACK_X, q.y, q.x)],
		[left, left, left, left])


static func _at(x: float, radius: float, degrees: float) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(x, radius * cos(a), -radius * sin(a))


func _quad(st: SurfaceTool, c: Array, n: Array) -> void:
	# Godot : la face visible tourne dans le sens horaire, sa normale est l'opposé du produit.
	var cross: Vector3 = (c[2] - c[0]).cross(c[3] - c[1])
	var order := [0, 2, 1, 0, 3, 2] if cross.dot(n[0] + n[2]) > 0.0 else [0, 1, 2, 0, 2, 3]
	var flat := absf(n[0].x) > 0.9
	for k in order:
		var v: Vector3 = c[k] / 1000.0
		st.set_normal((_to_mesh.basis * n[k]).normalized())
		st.set_uv(Vector2(v.y, v.z) if flat else Vector2(v.x, atan2(-v.z, v.y) * RIM / 1000.0))
		st.add_vertex(_to_mesh * v)
