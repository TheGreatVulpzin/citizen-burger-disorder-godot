extends SceneTree
## Headless check of the mirror over the sink and of hands in the water:
##   - what is in the room shows in the mirror where a real one would show it,
##     from anywhere in front of it;
##   - it is only drawn while it can be seen;
##   - the player sees their own body there and nowhere else;
##   - a hand makes bubbles as long as it is in the water, everybody's does.
## usage: godot --headless --path . --script res://tools/test_sink.gd

const BY_SINK := Vector3(-43.95, 3.68, 1.0)

var failures := 0


func _init() -> void:
	change_scene_to_file("res://scenes/game.tscn")
	await create_timer(0.7).timeout
	var player: Player = current_scene.players[1]
	var mirror: Mirror = current_scene.level.find_child("Mirror", true, false)
	player.gravity = 0.0

	# Where things show.
	var room := [Vector3(-44, 5, 3), Vector3(-42, 8, -1), Vector3(-30, 6, 2), Vector3(-10, 4, 4)]
	var worst := 0.0
	for from in [BY_SINK, Vector3(-43.95, 3.68, 6.0), Vector3(-43.95, 5.0, -2.5), Vector3(-35, 3.68, 2)]:
		await _stand(player, from, mirror.global_position)
		var eye := mirror.to_local(player.camera.global_position)
		for thing: Vector3 in room:
			var at := mirror.to_local(thing)
			var pixel := mirror._camera.unproject_position(thing) / Vector2(mirror._view.size)
			var shown := Vector2(0.5 - pixel.x, 0.5 - pixel.y) * Mirror.GLASS  # (the picture is put on the other way round)
			# Light goes from the thing to the glass and on to the eye at the same angle.
			var a := eye.z - Mirror.GLASS_OUT
			var b := at.z - Mirror.GLASS_OUT
			var real := Vector2(eye.x, eye.y).lerp(Vector2(at.x, at.y), a / (a + b))
			worst = maxf(worst, shown.distance_to(real))
	_check(worst < 0.01, "things show where they should in the mirror (at most %.4f off)" % worst)

	# When it is drawn.
	await _stand(player, BY_SINK, mirror.global_position)
	_check(_is_on(mirror), "it is on for who stands in front of it")
	await _stand(player, Vector3(-30, 3.68, 2), mirror.global_position)
	_check(_is_on(mirror), "and for who sees it through the door")
	await _stand(player, Vector3(-30, 3.68, 2), Vector3(0, 6, 2))
	_check(not _is_on(mirror), "off for who looks away")
	await _stand(player, Vector3(10, 3.68, -20), mirror.global_position)
	_check(not _is_on(mirror), "and for who has walls in between")

	# One's own body.
	var own := player.get_node("Reflection") as MeshInstance3D
	_check(own.layers & player.camera.cull_mask == 0 and own.layers & mirror._camera.cull_mask != 0, "one's own body is only in the mirror")
	_check(own.get_surface_override_material(0) == (player.get_node("Body") as MeshInstance3D).get_surface_override_material(0), "in the same uniform")

	# Hands in the water.
	var sink: UnityComponent = current_scene.level.get_node("Sink/Cube/Sink")
	await _stand(player, BY_SINK, BY_SINK + Vector3(-1, 2.7, 0))
	Input.action_press("left_hand")
	await create_timer(0.5).timeout
	_check(_bubbling(sink) == 0, "a hand over the water makes no bubbles")
	player.pitch = -70.0
	player.head.rotation.x = deg_to_rad(-70.0)
	await create_timer(0.5).timeout
	_check(_bubbling(sink) == 1, "in the water it does")
	Input.action_press("right_hand")
	await create_timer(0.5).timeout
	_check(_bubbling(sink) == 2, "and so does the other one")
	var over: float = sink._hands[player.left_arm.get_instance_id()].global_position.distance_to(player.left_arm.hand.global_position)
	_check(over < 1.0, "where the hand is (%.2f)" % over)
	Input.action_release("left_hand")
	Input.action_release("right_hand")
	await create_timer(0.3).timeout
	_check(_bubbling(sink) == 0, "none once they are out")
	# Another player's.
	var other: Player = current_scene._add_player(2, [0, BY_SINK + Vector3(0, 0, 3), PI / 2.0, 0.0, 0, Vector3.ZERO])
	for i in 30:
		other.trail.add([i * 33, BY_SINK + Vector3(0, 0, 3), PI / 2.0, -70.0, 2, Vector3.ZERO], Time.get_ticks_msec())
		await create_timer(0.033).timeout
	_check(_bubbling(sink) == 1, "another player's hand makes them too")
	other.queue_free()
	await create_timer(0.2).timeout
	_check(sink._hands.size() == 2, "and takes them along when they leave")
	print("RESULT failures=%d" % failures)
	quit(failures)


func _stand(player: Player, at: Vector3, look: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	var way := look - player.camera.global_position
	player.rotation.y = atan2(-way.x, -way.z)
	player.pitch = rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length()))
	player.head.rotation.x = deg_to_rad(player.pitch)
	for i in 3:
		await physics_frame
		await process_frame


func _is_on(mirror: Mirror) -> bool:
	return mirror._view.render_target_update_mode == SubViewport.UPDATE_ALWAYS


func _bubbling(sink: UnityComponent) -> int:
	return sink._hands.values().filter(func(b): return b.emitting).size()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1
