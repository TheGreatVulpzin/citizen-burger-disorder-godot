class_name CashRegister
extends UnityComponent
## Port of CashRegister.cs: notes let go on the register are added to the
## display, and removed. (All notes were $2 in the original, and one that was
## let go with the hand inside the register was not noticed.)

## Scene of a note -> dollars, the biggest first. (Those that lie about when
## the game starts are $2 as well.)
const NOTES := {
	"res://assets/Resources/prefabs/objects/tip_50.tscn": 50,
	"res://assets/Resources/prefabs/objects/tip_10.tscn": 10,
	"res://assets/Resources/prefabs/objects/tip.tscn": 2,
}
const USUAL_NOTE := 2

var money := 100.0
var _display: Label3D
var _area: Area3D


func _ready() -> void:
	money = float(field("money", 100.0))
	_area = trigger_area()
	var register := game_object().get_parent()
	_display = register.get_node_or_null("Display") as Label3D


func look() -> Variant:
	return money


func show_look(what: Variant) -> void:
	money = what
	refresh_display()


func refresh_display(change := 0.0) -> void:
	money += change
	if _display:
		# Unity printed "$" + money: whole amounts without decimals.
		_display.text = "$%d" % int(money) if is_equal_approx(money, roundf(money)) else "$%.2f" % money


func _physics_process(_delta: float) -> void:
	if _area == null:
		return
	for b in _area.get_overlapping_bodies():
		if b.name.contains("Tip") and not b.has_meta("held_by") and not b.is_queued_for_deletion():
			refresh_display(NOTES.get(b.scene_file_path, USUAL_NOTE))
			b.queue_free()


## The scenes of the fewest notes that make up `dollars` (an even number).
static func notes_for(dollars: int) -> Array[String]:
	var notes: Array[String] = []
	for note: String in NOTES:
		while dollars >= NOTES[note]:
			dollars -= NOTES[note]
			notes.append(note)
	return notes
