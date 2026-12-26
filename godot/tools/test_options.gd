extends SceneTree
## Headless check of the options that change something at once: how loud the
## music and the other sounds are, and how many may play in a hosted game; all
## of them are remembered. (The settings are put back as they were: not at the
## same time as test_debug, which does that too.)
## usage: godot --headless --path . --script res://tools/test_options.gd

var failures := 0


func _init() -> void:
	Net.use_router = false
	await process_frame
	GameSettings.ensure_loaded()
	var were := [GameSettings.music_volume, GameSettings.sound_volume, GameSettings.room, GameSettings.address, GameSettings.port, GameSettings.username]
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(0.5).timeout
	var menu := current_scene
	var music: AudioStreamPlayer3D = menu.get_node("Backdrop/Main Camera/Audio")
	_check(music.playing and music.bus == &"Music", "the menu's music is on the Music bus")
	menu._show_options()
	var options: OptionsPanel = menu._options
	options._music.value = 40
	_check(is_equal_approx(_loud("Music"), 0.4) and "40%" in options._music_label.text, "the music at 40%%: %s" % options._music_label.text)
	_check(not options._sample.playing, "that makes no other sound")
	options._sounds.value = 0
	_check(is_zero_approx(_loud("Sounds")) and is_equal_approx(_loud("Music"), 0.4), "no sounds at 0%, the music stays")
	_check(options._sample.playing, "one can hear how loud it is")
	options.closed.emit()
	await create_timer(0.2).timeout
	_check(not options._sample.playing, "until the page is closed")
	_forget()
	_check(is_equal_approx(_loud("Music"), 0.4) and is_zero_approx(_loud("Sounds")), "both are remembered the next time")

	menu._show_online()
	var online: MultiplayerPanel = menu._online
	online._room.value = 6
	_check("6" in online._room_label.text, "room for: %s" % online._room_label.text)
	online._port.text = "25161"
	online._on_host()
	_check(Net.hosting() and Net.me.room == 6, "the game that is hosted has room for 6")
	Net.me.leave()
	_forget()
	menu._show_online()
	_check(GameSettings.room == 6 and online._room.value == 6, "that is remembered too")

	await create_timer(1.0).timeout
	var grill: HeatSource = current_scene.level.find_children("*", "Node", true, false).filter(func(n): return n is HeatSource and n._sound)[0]
	_check(grill._play_at(Vector3.ZERO).bus == &"Sounds", "the grill sizzles on the Sounds bus")

	GameSettings.music_volume = were[0]
	GameSettings.sound_volume = were[1]
	GameSettings.room = were[2]
	GameSettings.address = were[3]
	GameSettings.port = were[4]
	GameSettings.username = were[5]
	GameSettings.save_settings()
	print("RESULT failures=%d" % failures)
	quit(failures)


## As when the game starts again.
func _forget() -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Music"), 1.0)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Sounds"), 1.0)
	GameSettings.music_volume = 100.0
	GameSettings.sound_volume = 100.0
	GameSettings.room = Net.USUAL_ROOM
	GameSettings._loaded = false
	GameSettings.ensure_loaded()


func _loud(bus: StringName) -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1
