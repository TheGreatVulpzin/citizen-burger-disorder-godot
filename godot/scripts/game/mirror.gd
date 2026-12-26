class_name Mirror
extends StaticBody3D
## The mirror on the wall over the sink (not in the original's level).
##
## What it shows is taken by a camera behind the wall, where the eyes are seen
## in the mirror, looking out through the glass as through a window: what
## that camera sees, the other way round, is the reflection. It starts to see
## at the glass, so the wall is not in its way.
##
## The node's +Z side is the front; its origin is on the wall, in the middle.

## Visual layer of what is seen in mirrors only: the player on this computer.
const ONLY_IN_MIRRORS := 1 << 19
const GLASS := Vector2(3.5, 3.6)
const GLASS_OUT := 0.06  ## how far from the wall
const FRAME := 0.3  ## wide
const FRAME_OUT := 0.25
const PIXELS := 640  ## (the sink keeps everybody some way off)
const NEAREST := 0.05
const FURTHEST := 70.0  ## the picture stands still for who is further away
const CLOSE := 8.0  ## and moves without looking for walls in between when closer than this
const SEES := 400.0  ## how far

var _view: SubViewport
var _camera: Camera3D


func _ready() -> void:
	process_priority = 100  # (once the player's camera is in its place)
	name = "Mirror"
	_view = SubViewport.new()
	_view.size = Vector2i(roundi(PIXELS * GLASS.x / GLASS.y), PIXELS)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera = Camera3D.new()
	_view.add_child(_camera)

	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = GLASS
	glass.mesh = quad
	var shown := StandardMaterial3D.new()
	shown.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shown.albedo_texture = _view.get_texture()
	shown.albedo_color = Color(0.95, 0.96, 0.96)
	shown.uv1_scale = Vector3(-1, 1, 1)
	shown.uv1_offset = Vector3(1, 0, 0)
	shown.texture_repeat = false
	glass.material_override = shown
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position.z = GLASS_OUT
	add_child(glass)

	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.8, 0.82, 0.83)
	var out := GLASS + Vector2(FRAME, FRAME) * 2.0
	for side in [-1, 1]:
		_bar(Vector3(out.x, FRAME, FRAME_OUT), Vector3(0, side * (out.y - FRAME) * 0.5, 0), white)
		_bar(Vector3(FRAME, GLASS.y, FRAME_OUT), Vector3(side * (out.x - FRAME) * 0.5, 0, 0), white)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(out.x, out.y, FRAME_OUT)
	shape.position.z = FRAME_OUT * 0.5
	add_child(shape)


func _bar(size: Vector3, at: Vector3, material: Material) -> void:
	var bar := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	bar.mesh = box
	bar.material_override = material
	bar.position = at + Vector3(0, 0, FRAME_OUT * 0.5)
	add_child(bar)


func _process(_delta: float) -> void:
	var eyes := get_viewport().get_camera_3d()
	if eyes == null or not _is_seen_by(eyes):
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var eye := to_local(eyes.global_position)
	var away := maxf(eye.z - GLASS_OUT, NEAREST)
	_camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(eye.x, eye.y, GLASS_OUT - away))
	_camera.set_frustum(GLASS.y, Vector2(eye.x, -eye.y), away, SEES)


## Whether some of the glass can be seen from there. (It costs nothing while not.)
func _is_seen_by(eyes: Camera3D) -> bool:
	var eye := eyes.global_position
	var away := eye.distance_to(global_position)
	if to_local(eye).z <= GLASS_OUT or away > FURTHEST:
		return false
	var spots: Array[Vector3] = [to_global(Vector3(0, 0, GLASS_OUT))]
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		spots.append(to_global(Vector3(corner.x * GLASS.x * 0.49, corner.y * GLASS.y * 0.49, GLASS_OUT)))
	if away < CLOSE:
		return true
	return spots.any(eyes.is_position_in_frustum) and spots.any(func(spot): return _is_clear(eye, spot))


func _is_clear(eye: Vector3, spot: Vector3) -> bool:
	var hit := UnityComponent.seen_wall(get_world_3d(), eye, spot)
	return hit.is_empty() or hit.collider == self
