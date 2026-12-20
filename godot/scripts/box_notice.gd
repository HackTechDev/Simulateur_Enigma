# Notice du couvercle du coffret : la plaque blanche de la CAO reçoit un texte lisible.
#
# La plaque est trouvée dans le maillage du couvercle : parmi ses faces blanches (ffffff),
# le plus grand plan. Une feuille (quad) est posée juste devant, avec une texture dessinée
# une fois au lancement dans un SubViewport, puis copiée en ImageTexture avec mipmaps.
#
# Le texte est une reconstitution dans l'esprit des notices d'époque (« Zur Beachtung! ») :
# ni l'article ni la CAO ne donnent celui de la réplique, et ce n'est pas une transcription.
class_name BoxNotice
extends RefCounted

const TITLE := "Zur Beachtung!"
const LINES := [
	"1. Walzenlage, Ringstellung und Steckerverbindungen nach der Schlüsseltafel einstellen.",
	"2. Die Walzen auf die Grundstellung drehen; sie erscheint in den Fenstern des Deckels.",
	"3. Taste fest bis zum Anschlag drücken und erst loslassen, wenn der aufleuchtende Buchstabe abgelesen ist.",
	"4. Leuchtet keine Lampe auf, Schalter, Batterie und Lampen mit den Prüflampen prüfen.",
	"5. Nur Ersatzlampen aus dem Kasten verwenden. Beim Lampenwechsel Schalter auf „aus“.",
	"6. Nach Gebrauch Walzen und Stecker verstellen. Schlüsselunterlagen nie beim Gerät lassen.",
]
const PX_PER_M := 7000.0     # résolution de la texture
const LIFT := 0.0004         # écart entre la feuille et la plaque (m)


## Ajoute la feuille sur le couvercle `lid` (MeshInstance3D). Asynchrone : la texture est
## prête une image plus tard.
static func add(lid: MeshInstance3D) -> MeshInstance3D:
	if lid == null or lid.mesh == null:
		return null
	var plate := _find_plate(lid.mesh)
	if plate.is_empty():
		return null
	var n: Vector3 = plate.normal
	var u: Vector3 = plate.u
	var v: Vector3 = n.cross(u)
	var size: Vector2 = plate.size
	var sheet := MeshInstance3D.new()
	sheet.name = "Box Notice"
	var quad := QuadMesh.new()
	quad.size = size
	sheet.mesh = quad
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# QuadMesh : face vers +Z local, X à droite, Y en haut.
	sheet.transform = Transform3D(Basis(u, v, n), plate.center + n * LIFT)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.93, 0.91, 0.84)
	mat.roughness = 0.7
	sheet.material_override = mat
	lid.add_child(sheet)
	_render.call_deferred(sheet, mat, Vector2i(size * PX_PER_M))
	return sheet


static func _render(sheet: Node, mat: StandardMaterial3D, px: Vector2i) -> void:
	var vp := SubViewport.new()
	vp.size = px
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.transparent_bg = false
	var bg := ColorRect.new()
	bg.color = Color(0.93, 0.91, 0.84)
	bg.size = px
	vp.add_child(bg)
	var margin := px.x * 0.07
	var box := VBoxContainer.new()
	box.position = Vector2(margin, margin * 0.8)
	box.size = Vector2(px.x - 2 * margin, px.y - 1.6 * margin)
	box.add_theme_constant_override("separation", int(px.y * 0.014))
	vp.add_child(box)
	var ink := Color(0.10, 0.09, 0.08)
	var title := Label.new()
	title.text = TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", int(px.y * 0.07))
	title.add_theme_color_override("font_color", ink)
	box.add_child(title)
	var rule := ColorRect.new()
	rule.color = ink
	rule.custom_minimum_size = Vector2(0, maxf(2.0, px.y * 0.004))
	box.add_child(rule)
	for line in LINES:
		var l := Label.new()
		l.text = line
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(box.size.x, 0)
		l.add_theme_font_size_override("font_size", int(px.y * 0.034))
		l.add_theme_color_override("font_color", ink)
		box.add_child(l)
	sheet.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img and not img.is_empty():
		img.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.albedo_color = Color.WHITE
	vp.queue_free()


## Plus grand plan des faces blanches du maillage : centre, normale, axe u (le plus proche
## de X), dimensions. Les têtes de vis, dans un plan décalé, sont écartées.
static func _find_plate(mesh: Mesh) -> Dictionary:
	var buckets := {}
	for s in mesh.get_surface_count():
		var m := mesh.surface_get_material(s) as StandardMaterial3D
		if m == null or m.albedo_color.linear_to_srgb().to_html(false) != "ffffff":
			continue
		var a := mesh.surface_get_arrays(s)
		var vtx: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var p0 := vtx[idx[t]]
			# Godot tient les faces avant dans le sens horaire : la normale sortante est
			# l'opposé du produit vectoriel des deux arêtes.
			var c := (vtx[idx[t + 2]] - p0).cross(vtx[idx[t + 1]] - p0)
			var area := c.length() * 0.5
			if area < 1e-9:
				continue
			var nn := c.normalized()
			var key := "%d,%d,%d,%d" % [roundi(nn.x * 50), roundi(nn.y * 50), roundi(nn.z * 50),
					roundi(nn.dot(p0) * 2000)]
			var b: Dictionary = buckets.get_or_add(key, {"area": 0.0, "n": nn, "pts": PackedVector3Array()})
			b.area += area
			b.pts.append_array([p0, vtx[idx[t + 1]], vtx[idx[t + 2]]])
	# La plaque a deux grandes faces (avant et dos) : on garde celle qui regarde l'intérieur
	# du couvercle, c'est-à-dire vers le centre de sa boîte englobante, et la plus en avant.
	var inside := mesh.get_aabb().get_center()
	var best: Dictionary = {}
	var top := 0.0
	for b in buckets.values():
		top = maxf(top, b.area)
	for b in buckets.values():
		if b.area < top * 0.8:
			continue
		# Plusieurs plans parallèles peuvent convenir (feuille de styrène sur sa plaque) : le
		# plus en avant est celui qu'on voit.
		var faces_in: bool = (inside - b.pts[0]).dot(b.n) > 0.0
		if faces_in and (best.is_empty() or b.pts[0].dot(b.n) > best.pts[0].dot(best.n)):
			best = b
	if best.is_empty():
		return {}
	var n: Vector3 = best.n
	var u := (Vector3.RIGHT - n * n.x).normalized()
	var v := n.cross(u)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in best.pts:
		var q := Vector2(p.dot(u), p.dot(v))
		lo = lo.min(q)
		hi = hi.max(q)
	var d: float = best.pts[0].dot(n)
	var mid := (lo + hi) * 0.5
	# La face blanche n'est pas forcément la plus en avant : une feuille d'une autre couleur
	# peut la couvrir. On avance jusqu'au plan parallèle le plus proche de l'observateur dans
	# le centre de la plaque (les vis, dans les coins, restent hors de la zone), à 4 mm près.
	var inner := Rect2(lo + (hi - lo) * 0.2, (hi - lo) * 0.6)
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var vtx: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var p0 := vtx[idx[t]]
			var c := (vtx[idx[t + 2]] - p0).cross(vtx[idx[t + 1]] - p0)
			if c.length_squared() < 1e-18 or c.normalized().dot(n) < 0.999:
				continue
			var g := (p0 + vtx[idx[t + 1]] + vtx[idx[t + 2]]) / 3.0
			var dd := g.dot(n)
			if dd > d and dd < d + 0.004 and inner.has_point(Vector2(g.dot(u), g.dot(v))):
				d = dd
	return {"center": u * mid.x + v * mid.y + n * d, "normal": n, "u": u, "size": hi - lo}
