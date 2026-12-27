extends RefCounted

var active := false
var position := Vector2(0, 4.3)
var heading := 0.0
var elevation := -0.15
var keys := {}
var obstacles := [
	Rect2(-2.10, -0.85, 4.32, 1.75),
	Rect2(-4.75, -1.51, 2.60, 2.03),
	Rect2(1.95, -0.31, 3.25, 2.05),
]


func free_at(p: Vector2) -> bool:
	if not Rect2(-6.15, -1.56, 12.30, 8.86).has_point(p):
		return false
	for obstacle in obstacles:
		if obstacle.has_point(p):
			return false
	return true


func key(event: InputEventKey) -> bool:
	if event.keycode not in [KEY_Z, KEY_Q, KEY_S, KEY_D, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]:
		return false
	if event.pressed:
		keys[event.keycode] = true
	else:
		keys.erase(event.keycode)
	return true


func advance(delta: float) -> void:
	var direction := Vector2(
		int(KEY_D in keys or KEY_RIGHT in keys) - int(KEY_Q in keys or KEY_LEFT in keys),
		int(KEY_S in keys or KEY_DOWN in keys) - int(KEY_Z in keys or KEY_UP in keys))
	var offset := direction.normalized().rotated(-heading) * 2.4 * minf(delta, 0.15)
	var steps := maxi(1, ceili(offset.length() / 0.06))
	for i in steps:
		for axis in 2:
			var candidate := position
			candidate[axis] += offset[axis] / steps
			if free_at(candidate):
				position = candidate


func orient(camera: Camera3D) -> void:
	camera.position = Vector3(position.x, 0.59, position.y)
	camera.rotation = Vector3(elevation, heading, 0)
