class_name OptionsPanel
extends VBoxContainer
## The Options page of menu.cs: mouse sensitivity (1-20) and look inversion,
## how loud the music and the other sounds are, whether the button hints show,
## and Debug Mode; saved right away. Used by the main menu and the pause menu.

signal closed

const SAMPLE := "res://assets/AudioClip/patty.ogg"
const SAMPLE_FOR := 1.5  ## seconds after the last change

var _sens_label: Label
var _slider: HSlider
var _music_label: Label
var _music: HSlider
var _sounds_label: Label
var _sounds: HSlider
var _sample: AudioStreamPlayer  ## to hear how loud the sounds are
var _sample_left := 0.0
var _invert: CheckBox
var _hints: CheckBox
var _debug: CheckBox


func _init() -> void:
	add_theme_constant_override("separation", 14)
	var back := UIStyle.button("Back", 360)
	back.pressed.connect(func(): closed.emit())
	add_child(back)
	var rows: Array[HBoxContainer] = [UIStyle.slider_row(1, 20, _on_sensitivity),
			UIStyle.slider_row(0, 100, _on_music), UIStyle.slider_row(0, 100, _on_sounds)]
	for row in rows:
		add_child(row)
	_sens_label = rows[0].get_child(0)
	_slider = rows[0].get_child(1)
	_music_label = rows[1].get_child(0)
	_music = rows[1].get_child(1)
	_sounds_label = rows[2].get_child(0)
	_sounds = rows[2].get_child(1)
	_sample = AudioStreamPlayer.new()
	_sample.stream = load(SAMPLE)
	_sample.bus = &"Sounds"
	add_child(_sample)
	_invert = CheckBox.new()
	_invert.text = "Look Inversion"
	_invert.toggled.connect(_on_invert)
	add_child(_invert)
	_hints = CheckBox.new()
	_hints.text = "Show Button Hints"
	_hints.toggled.connect(_on_hints)
	add_child(_hints)
	_debug = CheckBox.new()
	_debug.text = "Debug Mode"
	_debug.toggled.connect(_on_debug)
	add_child(_debug)


func _process(delta: float) -> void:
	_sample_left -= delta
	if _sample.playing and (_sample_left <= 0.0 or not is_visible_in_tree()):
		_sample.stop()


func open() -> void:
	GameSettings.ensure_loaded()
	_slider.set_value_no_signal(GameSettings.sensitivity)
	_music.set_value_no_signal(GameSettings.music_volume)
	_sounds.set_value_no_signal(GameSettings.sound_volume)
	_invert.set_pressed_no_signal(GameSettings.invert_look)
	_hints.set_pressed_no_signal(GameSettings.show_hints)
	_debug.set_pressed_no_signal(GameSettings.debug_mode)
	_write_values()
	visible = true


func _write_values() -> void:
	_sens_label.text = "Sensitivity: %d" % int(GameSettings.sensitivity)
	_music_label.text = "Music: %d%%" % int(GameSettings.music_volume)
	_sounds_label.text = "Sounds: %d%%" % int(GameSettings.sound_volume)


func _on_sensitivity(v: float) -> void:
	GameSettings.sensitivity = v
	_write_values()
	GameSettings.save_settings()


func _on_music(v: float) -> void:
	GameSettings.music_volume = v
	GameSettings.apply_volumes()
	_write_values()
	GameSettings.save_settings()


func _on_sounds(v: float) -> void:
	GameSettings.sound_volume = v
	GameSettings.apply_volumes()
	_write_values()
	GameSettings.save_settings()
	_sample_left = SAMPLE_FOR
	if not _sample.playing:
		_sample.play()


func _on_invert(on: bool) -> void:
	GameSettings.invert_look = on
	GameSettings.save_settings()


func _on_hints(on: bool) -> void:
	GameSettings.show_hints = on
	GameSettings.save_settings()


func _on_debug(on: bool) -> void:
	GameSettings.debug_mode = on
	GameSettings.save_settings()
