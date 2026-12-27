class_name Table
extends UnityComponent
## Port of Table.cs: one table mat (a "Table"-tagged trigger). The customer
## sitting at its seat orders a burger, shown in a speech bubble; a plate with
## a burger put down on the mat is eaten and paid for with notes thrown on the
## table (BurgerMenu.judge), and what the customer thinks of it shows over it.

const SPEECH_BUBBLE := "res://assets/Resources/prefabs/misc/!speechbubble.tscn"
const BUBBLE_VIEW_DISTANCE := 15.0
const PLATE_DIRT_AFTER_MEAL := 1.0
const REACTION_LASTS := 5.0  ## seconds
const REACTION_HEIGHT := 2.4  ## over the mat
const REACTION_COLORS := {
	BurgerMenu.Grade.WRONG: Color(1.0, 0.3, 0.25),
	BurgerMenu.Grade.BAD: Color(1.0, 0.62, 0.2),
	BurgerMenu.Grade.GOOD: Color(0.95, 0.95, 0.85),
	BurgerMenu.Grade.PERFECT: Color(0.45, 1.0, 0.4),
}
const SPECIAL_COLOR := Color(1.0, 0.82, 0.2)

## Fired when a customer is served.
signal served(order: String, verdict: BurgerMenu.Verdict)

## The day (TimeOfDay.day) that has had its first roast rat.
static var _rat_king_day := 0

var table_number := 0
var food_order: Array[String] = []
var npc_at_table: NPC
var my_table_node: TableNodes

var _area: Area3D
var _bubble: Node3D
var _waited := 0.0  ## since the order, in seconds
var _reaction: Reaction
var _reacting := ["", Color.WHITE]  ## what _reaction says, and its colour
var _reaction_left := 0.0


func _ready() -> void:
	table_number = int(field("tableNumber", 0))
	add_to_group("table_seat")  # the kitchen monitor lists the orders
	_area = trigger_area()
	_rat_king_day = 0


func is_for_show() -> bool:
	return true


func look() -> Variant:
	return [food_order.duplicate(), _reacting]


func show_look(what: Variant) -> void:
	if what[0] != food_order:
		clear_order()
		food_order.assign(what[0])
		_create_bubble()
	_show_reaction(what[1])


func _up() -> Vector3:
	return game_object().global_basis.y.normalized()


func _physics_process(delta: float) -> void:
	if _reaction_left > 0.0:
		_reaction_left -= delta
		if _reaction_left <= 0.0:
			_show_reaction(["", Color.WHITE])
	if food_order.is_empty():
		return
	_waited += delta
	_update_bubble(delta)
	if Net.is_guest():
		return  # (what is eaten is up to the host's game)
	# Original: OnTriggerEnter. Polling also catches a plate that was let go
	# while already over the mat, or put there before the order came.
	if _area and npc_at_table:
		for b in _area.get_overlapping_bodies():
			var plate := Plate.of(b)
			if plate and not b.has_meta("held_by") and not plate.food_on_plate.is_empty():
				_serve(b as RigidBody3D, plate)
				return


func _update_bubble(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var pos := game_object().global_position
	if cam:
		var near := cam.global_position.distance_to(pos) < BUBBLE_VIEW_DISTANCE
		if near and _bubble == null:
			_create_bubble()
		elif not near and _bubble != null:
			_destroy_bubble()
	if _bubble:
		_bubble.global_position = _bubble.global_position.lerp(pos + _up() * 2.0, minf(3.0 * delta, 1.0))


## Table.GenerateFoodOrder: one random burger from the menu.
func generate_food_order() -> void:
	food_order.clear()
	food_order.append(BurgerMenu.random_order())
	_waited = 0.0
	print_debug("table %d orders %s" % [table_number, food_order[0]])
	# TODO(phase 5): Computer.AddFoodToTable (the order list on the monitor).
	_create_bubble()


func clear_order() -> void:
	_destroy_bubble()
	food_order.clear()


func _create_bubble() -> void:
	if _bubble or food_order.is_empty():
		return
	var scene := load(SPEECH_BUBBLE) as PackedScene
	_bubble = scene.instantiate() as Node3D
	spawn_in_world(_bubble)
	var go := game_object()
	_bubble.global_transform = Transform3D(go.global_basis.orthonormalized(), go.global_position + _up())
	var speech := _bubble.get_node_or_null("!speech") as StaticBody3D
	if speech:
		speech.collision_layer = 0  # just a picture, not something to bump into
		speech.collision_mask = 0
		var mesh := speech.get_node_or_null("Mesh") as MeshInstance3D
		var path := BurgerMenu.ORDER_MATERIAL % food_order[0].to_lower()
		if mesh and ResourceLoader.exists(path):
			mesh.set_surface_override_material(0, load(path))


func _destroy_bubble() -> void:
	if is_instance_valid(_bubble):
		_bubble.queue_free()
	_bubble = null


func _serve(plate_body: RigidBody3D, plate: Plate) -> void:
	var burger: Food = plate.food_on_plate[0]
	var order := food_order[0]
	var verdict := BurgerMenu.judge(order, burger, _waited, _rat_king_day != TimeOfDay.day)
	if verdict.from_rat_king:
		_rat_king_day = TimeOfDay.day
	print_debug("table %d served %s after %.0f s: %s" % [table_number, order, _waited, str(verdict).replace("\n", ", ")])
	_spawn_money(verdict.pay)
	_show_reaction([str(verdict), SPECIAL_COLOR if verdict.is_special and verdict.pay > 0 else REACTION_COLORS[verdict.grade]])
	_reaction_left = REACTION_LASTS
	served.emit(order, verdict)

	var npc := npc_at_table
	npc.set_wants(NPC.Wants.TO_LEAVE)
	npc.inside = false
	npc.find_exit(false)
	if my_table_node:
		my_table_node.set_occupied(false)
	plate.set_dirt(PLATE_DIRT_AFTER_MEAL)
	for f in plate.food_on_plate:
		if is_instance_valid(f):
			UnityComponent.destroy_attached(f.body)
	plate.food_on_plate.clear()
	clear_order()
	npc_at_table = null


## Shows `what` ([text, colour]) over the mat, or nothing any more.
func _show_reaction(what: Array) -> void:
	if what == _reacting:
		return
	_reacting = what
	if is_instance_valid(_reaction):
		_reaction.go_away()
	_reaction = null
	if what[0] == "":
		return
	_reaction = Reaction.make(what[0], what[1])
	spawn_in_world(_reaction)
	_reaction.global_position = game_object().global_position + _up() * REACTION_HEIGHT
	_reaction.pop_up()


## Table.SpawnMoney: as few notes as make up `dollars`, thrown towards the
## counter side.
func _spawn_money(dollars: int) -> void:
	var npc_basis := npc_at_table.body.global_basis if npc_at_table else Basis()
	for note in CashRegister.notes_for(dollars):
		var tip := (load(note) as PackedScene).instantiate() as RigidBody3D
		tip.name = "Tip"
		spawn_in_world(tip)
		tip.global_position = game_object().global_position + _up() * 1.5
		# Unity: AddForce(up * 700 + forward * 400), one physics step of 0.02 s.
		var forward := -npc_basis.z
		var impulse := (Vector3.UP * 700.0 + forward * 400.0) * 0.02 + Vector3(randf(), randf(), randf()) * 0.04
		tip.apply_central_impulse(impulse * tip.mass)
