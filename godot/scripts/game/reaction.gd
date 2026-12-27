class_name Reaction
extends Label3D
## What a customer says about a burger, over the table: it pops up, and fades
## when it is told to go.

const FONT := "res://assets/Resources/text/ERASBD.ttf"
const RISES := 0.8  ## units, while popping up
const POPS_UP_IN := 0.35  ## seconds
const FADES_IN := 0.4


static func make(what: String, color: Color) -> Reaction:
	var reaction := Reaction.new()
	reaction.name = "Reaction"
	reaction.text = what
	reaction.modulate = color
	reaction.font = load(FONT)
	reaction.font_size = 64
	reaction.outline_size = 16
	reaction.pixel_size = 0.008
	reaction.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	reaction.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return reaction


## Call once it is where it belongs.
func pop_up() -> void:
	scale = Vector3.ONE * 0.2
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector3.ONE, POPS_UP_IN)
	tween.tween_property(self, "position:y", position.y + RISES, POPS_UP_IN)


func go_away() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 0.0, FADES_IN)
	tween.tween_property(self, "outline_modulate:a", 0.0, FADES_IN)
	tween.chain().tween_callback(queue_free)
