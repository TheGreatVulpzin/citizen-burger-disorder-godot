class_name UIStyle
## Shared look of the menus (Unity's OnGUI with the game's MainSkin and the
## Eras Bold font): dark translucent buttons and white text.

const FONT := "res://assets/Resources/text/ERASBD.ttf"
const SMALL := &"SmallButton"  ## theme_type_variation of the buttons in a list
const SHADOW := Color(0.1, 0.1, 0.1)  ## Color.Lerp(black, grey, 0.1)


static func theme() -> Theme:
	var t := Theme.new()
	var font := load(FONT) as Font
	t.default_font = font
	t.default_font_size = 22
	for kind in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {
			"normal": Color(0.1, 0.1, 0.1, 0.75),
			"hover": Color(0.25, 0.25, 0.25, 0.85),
			"pressed": Color(0.4, 0.15, 0.1, 0.9),
			"focus": Color(0.1, 0.1, 0.1, 0.75),
			"disabled": Color(0.1, 0.1, 0.1, 0.4),
		}[kind]
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(10)
		if kind == "focus":
			sb.draw_center = false
			sb.border_color = Color(1, 0.8, 0.3)
			sb.set_border_width_all(2)
		t.set_stylebox(kind, "Button", sb)
		var small := sb.duplicate() as StyleBoxFlat
		small.content_margin_top = 3
		small.content_margin_bottom = 3
		t.set_stylebox(kind, SMALL, small)
		if kind == "normal" or kind == "focus":
			var le := sb.duplicate() as StyleBoxFlat
			if kind == "focus":
				le.draw_center = true
				le.bg_color = Color(0.1, 0.1, 0.1, 0.75)
			t.set_stylebox(kind, "LineEdit", le)
	t.set_type_variation(SMALL, "Button")
	t.set_font_size("font_size", SMALL, 16)
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_color("font_color", "CheckBox", Color.WHITE)
	t.set_icon("unchecked", "CheckBox", _empty_box())
	return t


## (Godot's own can hardly be seen on a dark button.)
static func _empty_box() -> ImageTexture:
	var box := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	box.fill_rect(Rect2i(1, 1, 14, 14), Color(0.88, 0.88, 0.88))
	box.fill_rect(Rect2i(3, 3, 10, 10), Color(0.1, 0.1, 0.1))
	return ImageTexture.create_from_image(box)


## OnGUI drew big labels twice: a dark copy 2 px down-left, then white.
static func shadow_label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_shadow_color", SHADOW)
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## A label and beside it a slider in whole steps. (`changed` also gets the
## value put in the slider later, unless that is done with no signal.)
static func slider_row(from: float, to: float, changed: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := shadow_label("", 22)
	label.custom_minimum_size = Vector2(190, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.step = 1
	slider.custom_minimum_size = Vector2(160, 30)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(changed)
	row.add_child(slider)
	return row


static func button(text: String, width := 220.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 56)
	return b
