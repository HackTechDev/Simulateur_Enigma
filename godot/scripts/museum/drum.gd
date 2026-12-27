extends Node3D

# Les lettres gardent leur visibilité à distance individuelle. Les autres pièces
# partagent un lot par couple maillage/matériau, dans le repère de la façade.
class Part:
	var group: MultiMeshInstance3D
	var index: int
	var offset: Transform3D

var parts: Array[Part] = []


static func batch(parent: Node3D, wheels: Array[Node3D]) -> void:
	var groups := {}
	for wheel in wheels:
		for mesh in wheel.get_children():
			if not mesh is MeshInstance3D or not mesh.material_override:
				continue
			var key := [mesh.mesh, mesh.material_override]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(mesh)
	for key in groups:
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = key[0]
		instances.instance_count = groups[key].size()
		var group := MultiMeshInstance3D.new()
		group.multimesh = instances
		group.material_override = key[1]
		parent.add_child(group)
		for index in instances.instance_count:
			var source: MeshInstance3D = groups[key][index]
			var part := Part.new()
			part.group = group
			part.index = index
			part.offset = source.transform
			source.get_parent().parts.append(part)
			source.free()
	for wheel in wheels:
		wheel._sync_parts()
		wheel.set_notify_local_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		_sync_parts()


func _sync_parts() -> void:
	var pose := transform
	for part in parts:
		part.group.multimesh.set_instance_transform(part.index, pose * part.offset)


# La loupe utilise sa propre scène et ne doit pas déplacer les instances du musée.
func inspection_copy() -> Node3D:
	var copy := duplicate(0) as Node3D
	for part in parts:
		var mesh := MeshInstance3D.new()
		mesh.mesh = part.group.multimesh.mesh
		mesh.material_override = part.group.material_override
		mesh.transform = part.offset
		copy.add_child(mesh)
	return copy
