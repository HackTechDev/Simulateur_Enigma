# Niveaux de détail : allège les pièces qu'on ne distingue pas.
#
# Les maillages ont déjà des LOD générés à l'import (meshes/generate_lods) ; le seuil de
# bascule est relevé dans project.godot. En plus :
# - les petites pièces (visserie, ressorts, contacts) ne projettent pas d'ombre ;
# - elles disparaissent quand la caméra s'éloigne assez pour qu'elles ne couvrent plus que
#   quelques pixels (portée de visibilité proportionnelle à leur taille) ;
# - les pièces enfermées sous le clavier (contacts, basculeur) ne sont dessinées que si on
#   s'en approche : la vue éclatée les montre de près.
class_name DetailLevels
extends RefCounted

## Pièces plus petites que ceci (plus grande dimension, m) : pas d'ombre.
const NO_SHADOW_BELOW := 0.012
## Portée de visibilité : PIXEL_FACTOR × taille (m). 120 : une vis de 5 mm disparaît à 0,6 m,
## un ressort de 1,2 cm à 1,44 m.
const PIXEL_FACTOR := 120.0
const RANGE_BELOW := 0.02
## Pièces internes, masquées au-delà de INNER_RANGE (m) de la caméra.
const INNER := ["Switch Board", "Micro Switch", "Rocker", "Keyboard Rocker"]
const INNER_RANGE := 0.45

static var stats := {}
static var _inner: Array[MeshInstance3D] = []


static func apply(root: Node) -> void:
	stats = {"no_shadow": 0, "ranged": 0, "inner": 0}
	_inner.clear()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.owner == null or mi.mesh == null:
			continue   # objets créés par le simulateur (câbles…)
		var size := mi.get_aabb().get_longest_axis_size()
		if size < NO_SHADOW_BELOW:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			stats.no_shadow += 1
		if size < RANGE_BELOW:
			mi.visibility_range_end = size * PIXEL_FACTOR
			mi.visibility_range_end_margin = 0.05
			stats.ranged += 1
		if _is_inner(mi):
			mi.set_meta("range_open", mi.visibility_range_end)
			mi.visibility_range_end = INNER_RANGE if mi.visibility_range_end == 0.0 \
					else minf(mi.visibility_range_end, INNER_RANGE)
			_inner.append(mi)
			stats.inner += 1


## Vue éclatée : les pièces internes sont alors dégagées, on les montre à toute distance
## (en gardant la portée propre aux petites pièces).
static func reveal_inner(on: bool) -> void:
	for mi in _inner:
		if not is_instance_valid(mi):
			continue
		var own: float = mi.get_meta("range_open", 0.0)
		mi.visibility_range_end = own if on else (INNER_RANGE if own == 0.0 else minf(own, INNER_RANGE))


static func _is_inner(n: Node) -> bool:
	while n:
		for prefix in INNER:
			if String(n.name).begins_with(prefix):
				return true
		n = n.get_parent()
	return false
