extends SceneTree
## Headless check of what customers pay:
##   judge: what burgers are worth, good and bad, big, and with a rat;
##   serve: a customer gets one at the table: the notes thrown, what shows over
##     the table and for how long, that the plate is dirty and the customer goes;
##   rat: a rat is drowned in the sink, roasted on the grill, put in a burger
##     and served, two times on a day and once on the next;
##   register: notes of all kinds, let go over it and inside it.
## usage: godot --headless --path . --script res://tools/test_payment.gd -- <judge|serve|rat|register>
## (half a minute each at most; they can run at the same time)

const T := Food.Type
const SCENES := {T.PATTY: "patty", T.CHEESE: "cheese", T.LETTUCE: "lettuce", T.TOMATO: "tomato", T.BACON: "bacon", T.BUN: "bun-bottom", T.TOP_BUN: "bun-top"}
const RAT := "res://assets/Resources/prefabs/npc/rat.tscn"
const AWAY := Vector3(300, 50, 300)  ## nothing is there

var game: Node
var failures := 0
var _built := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var which := args[0] if not args.is_empty() else ""
	if not which in ["judge", "serve", "rat", "register"]:
		print("which one? judge, serve, rat, register")
		quit(1)
		return
	await process_frame
	change_scene_to_file("res://scenes/game.tscn")
	await create_timer(0.5).timeout
	game = current_scene
	for spawner in game.find_children("SpawnNPC", "Node", true, false):
		spawner.set_physics_process(false)
	await call(which)
	print("%s FAILED: %d" % [which, failures] if failures else "%s ALL OK" % which)
	quit(1 if failures else 0)


func judge() -> void:
	for order in BurgerMenu.ITEM_NAMES:
		var recipe: Array = BurgerMenu.RECIPES[order]
		var price: int = BurgerMenu.PRICES[order]
		_is(order, recipe, "PERFECT!", price + 2, "LIKE THE PICTURE +$2", "as in the picture")
		_is(order, recipe, "PERFECT!", price + 4, "QUICK +$2\nLIKE THE PICTURE +$2", "and quick", 30.0)
		_is(order, [T.BACON], "WRONG!", 0, "NO MEAT", "only a slice of bacon")
	var mixed := [T.LETTUCE, T.CHEESE, T.PATTY]
	_is("Citizen", mixed, "PERFECT!", 8, "", "in another order")
	_is("Citizen", mixed, "PERFECT!", 10, "QUICK +$2", "in another order, quick", 30.0)
	_is("Citizen", [T.PATTY, T.LETTUCE], "GOOD", 6, "NO CHEESE", "without cheese")
	_is("Citizen", [T.PATTY], "BAD", 2, "", "only the patty")
	_is("Family", [T.PATTY], "WRONG!", 0, "NOT MY ORDER", "only a patty")
	_is("Citizen", [[T.PATTY, 0.0], T.CHEESE, T.LETTUCE], "BAD", 2, "RAW MEAT", "raw")
	_is("Citizen", [[T.PATTY, 0.8], T.CHEESE, T.LETTUCE], "PERFECT!", 10, "LIKE THE PICTURE +$2", "just done")
	_is("Citizen", [[T.PATTY, 1.0, 0.4], T.CHEESE, T.LETTUCE], "GOOD", 6, "BURNT MEAT", "a bit burnt")
	_is("Citizen", [[T.PATTY, 1.0, 1.0], T.CHEESE, T.LETTUCE], "BAD", 2, "BURNT MEAT", "burnt black")
	_is("Boss", [[T.PATTY, 0.0], T.CHEESE, [T.PATTY, 0.0], T.BACON, T.BACON], "WRONG!", 0, "RAW MEAT", "all raw")
	_is("Citizen", [T.PATTY, T.CHEESE, [T.LETTUCE, 0.9]], "GOOD", 6, "COOKED LETTUCE", "fried lettuce")
	_is("Citizen", [T.PATTY, T.CHEESE, T.LETTUCE, T.TOMATO], "GOOD", 6, "TOO MANY EXTRAS", "one thing too many")
	_is("Citizen", [T.PATTY, T.CHEESE, T.LETTUCE, T.TOMATO, T.TOMATO, T.BACON, T.BACON, T.BACON], "BAD", 2, "TOO MANY EXTRAS", "five too many")
	_is("Citizen", [T.LETTUCE, T.CHEESE, T.TOMATO], "WRONG!", 0, "NO MEAT", "a salad")
	_is("President", BurgerMenu.RECIPES["Citizen"], "GOOD", 8, "NO TOMATO", "a Citizen")
	_is("Mayor", BurgerMenu.RECIPES["Boss"], "WRONG!", 0, "NOT MY ORDER", "a Boss")
	_is("Family", BurgerMenu.RECIPES["Citizen"], "BAD", 4, "", "a Citizen")

	var more := [T.PATTY, T.CHEESE, T.LETTUCE, T.TOMATO, T.BACON]
	for size in [[9, "WRONG!", 0], [10, "BIG BURGER!", 12], [15, "BIG BURGER!", 12], [16, "GIANT BURGER!", 16], [24, "GIANT BURGER!", 16], [25, "CRAZY HAMBURGER!", 32], [40, "CRAZY HAMBURGER!", 32]]:
		var parts := [T.PATTY, T.CHEESE, T.LETTUCE]
		while parts.size() < size[0]:
			parts.append(more[parts.size() % 5])
		_is("Citizen", parts, size[1], size[2], "", "%d layers" % size[0])
	var family: Array = (BurgerMenu.RECIPES["Family"] as Array).slice(0, -1)
	while family.size() < 25:
		family.append(more[family.size() % 5])
	_is("Family", family, "CRAZY HAMBURGER!", 72, "", "25 layers")
	_is("Family", family + [[T.PATTY, 0.0]], "CRAZY HAMBURGER!", 54, "RAW MEAT", "25 layers and a raw patty")
	var bacon := []
	bacon.resize(25)
	bacon.fill(T.BACON)
	_is("Citizen", bacon, "WRONG!", 0, "NO MEAT", "25 slices of bacon")
	_is("Citizen", bacon + [T.PATTY], "WRONG!", 0, "", "and a patty")

	_is("Citizen", [[T.RAT, 0.0], T.CHEESE, T.LETTUCE], "WRONG!", 0, "RAW RAT", "a raw rat", INF, true)
	_is("Citizen", [T.PATTY, T.CHEESE, T.LETTUCE, [T.RAT, 0.5]], "WRONG!", 0, "RAW RAT", "a raw rat as well", INF, true)
	_is("Citizen", [T.RAT, T.CHEESE, T.LETTUCE], "THE RAT KING APPROVES!", 50, "", "the first roast rat", INF, true)
	_is("Citizen", [T.RAT, T.CHEESE, T.LETTUCE], "MYSTERY MEAT!", 16, "", "another")
	_is("Citizen", [T.PATTY, T.CHEESE, T.LETTUCE, T.RAT], "MYSTERY MEAT!", 16, "", "a rat on top")
	_is("Citizen", [[T.RAT, 1.0, 1.0], T.CHEESE, T.LETTUCE], "BAD", 2, "BURNT MEAT", "a burnt rat", INF, true)
	_is("Citizen", [T.RAT], "BAD", 2, "", "only a rat", INF, true)
	_is("Family", family + [T.RAT], "THE RAT KING APPROVES!", 72, "", "a crazy one with a rat", INF, true)


## Judges a burger of `parts` (type, or [type, how cooked, how burnt]). Meat is
## done and the rest fresh unless told. `remark` "" also stands for any.
func _is(order: String, parts: Array, title: String, pay: int, remark: String, what: String, waited := INF, rat_king := false) -> void:
	var bun := _burger(parts)
	var verdict := BurgerMenu.judge(order, Food.of(bun), waited, rat_king)
	var ok := verdict.title == title and verdict.pay == pay and (remark == "" or verdict.remark == remark)
	_check(ok, "%s, %s: %s%s" % [order, what, _line(verdict), "" if ok else ", not %s $%d %s" % [title, pay, remark]])
	bun.queue_free()


func serve() -> void:
	for burger in [["Mayor", BurgerMenu.RECIPES["Mayor"], [10, 2, 2, 2, 2]], ["Family", [T.BACON], []], ["Worker", [T.PATTY, T.CHEESE, T.PATTY], [2, 2, 2, 2]]]:
		var npc := await _customer(burger[0])
		var table := npc.target_seat.get_table()
		var before := _notes()
		var verdict: Array[BurgerMenu.Verdict] = []
		table.served.connect(func(_o, v): verdict.append(v), CONNECT_ONE_SHOT)
		var plate := await _serve_at(table, _burger(burger[1]))
		await _until(func(): return not verdict.is_empty(), 3.0)
		_check(not verdict.is_empty(), "the customer gets the %s" % burger[0])
		if verdict.is_empty():
			return
		await process_frame
		var thrown := _notes().filter(func(n): return not before.has(n)).map(func(n): return CashRegister.NOTES[n.scene_file_path])
		thrown.sort()
		thrown.reverse()
		_check(thrown == burger[2], "%s: throws %s" % [_line(verdict[0]), thrown])
		_check(thrown.reduce(func(a, b): return a + b, 0) == verdict[0].pay, "which is what it says")
		await create_timer(0.6).timeout
		var said := game.find_children("Reaction*", "Label3D", true, false)
		_check(said.size() == 1 and said[0].text == str(verdict[0]) and said[0].global_position.distance_to(table.trigger_area().global_position) < 4.0, "it shows over the table")
		_check(table.food_order.is_empty() and Plate.of(plate).get_dirt() == 1.0 and npc.currently_wants in [NPC.Wants.TO_LEAVE, NPC.Wants.TO_EXIT_SCENE], "the plate is dirty and the customer goes")
		await create_timer(Table.REACTION_LASTS + 0.3).timeout
		_check(game.find_children("Reaction*", "Label3D", true, false).is_empty(), "it goes away again")
		plate.queue_free()
		if is_instance_valid(npc):
			npc.body.queue_free()
		await process_frame


func rat() -> void:
	var sink: Area3D = (game.find_children("Sink", "Node", true, false).filter(func(n): return n is UnityComponent)[0] as UnityComponent).trigger_area()
	var grill: Area3D = (game.find_children("*", "Node", true, false).filter(func(n): return n is HeatSource)[0] as HeatSource).trigger_area()
	for time in [["the first one", "THE RAT KING APPROVES!", 50], ["the second", "MYSTERY MEAT!", 24], ["on the next day", "THE RAT KING APPROVES!", 50]]:
		if time[0] == "on the next day":
			TimeOfDay.instance._elapsed = (TimeOfDay.END_HOUR - TimeOfDay.START_HOUR) * TimeOfDay.SECONDS_PER_HOUR
			await create_timer(0.2).timeout
			_check(TimeOfDay.day == 2, "it is day %d" % TimeOfDay.day)
		var body: RigidBody3D = load(RAT).instantiate()
		game.add_child(body)
		body.global_position = sink.global_position + Vector3.UP
		body.set_meta("last_held_by", _player())
		await _until(func(): return Rat.of(body).drowned, 3.0)
		_check(Rat.of(body).drowned, "%s: drowned in the sink" % time[0])
		body.global_position = grill.global_position
		body.linear_velocity = Vector3.ZERO
		await create_timer(0.5).timeout
		var warm := Food.of(body).cooked
		_check(warm > 0.03, "roasts on the grill (%.2f in half a second)" % warm)
		Food.of(body).cooked = 0.95
		await _until(func(): return Food.of(body).cooked >= 1.0, 2.0)
		_check(Food.of(body).cooked >= 1.0, "until it is done")
		var bun := _part("bun-bottom")
		await create_timer(0.3).timeout
		var stack := BurgerStacking.of(bun)
		for food in ["", "cheese", "patty", "cheese", "bun-top"]:
			var part := body if food == "" else _part(food)
			if Food.of(part).type == T.PATTY:
				Food.of(part).cooked = 1.0
			part.global_position = stack.game_object().global_position + Vector3.UP * 0.1
			part.linear_velocity = Vector3.ZERO
			await _until(func(): return Food.of(part).in_food, 2.0)
		var types := stack.food_on_burger.map(func(f): return f.type)
		_check(stack.complete and types == [T.RAT, T.CHEESE, T.PATTY, T.CHEESE, T.TOP_BUN], "goes in a burger %s" % [types])
		var npc := await _customer("Worker")
		var table := npc.target_seat.get_table()
		var verdict: Array[BurgerMenu.Verdict] = []
		table.served.connect(func(_o, v): verdict.append(v), CONNECT_ONE_SHOT)
		var before := _notes()
		await _serve_at(table, bun)
		await _until(func(): return not verdict.is_empty(), 3.0)
		_check(not verdict.is_empty() and verdict[0].title == time[1] and verdict[0].pay in [time[2], time[2] + 2], "served %s: %s" % [time[0], _line(verdict[0]) if not verdict.is_empty() else "nothing"])
		await process_frame
		var gold := _notes().filter(func(n): return not before.has(n) and CashRegister.NOTES[n.scene_file_path] == 50).size()
		_check(gold == (1 if time[2] == 50 else 0), "%d golden note(s)" % gold)
		npc.body.queue_free()
		await process_frame


func register() -> void:
	var till: CashRegister = game.find_children("CashRegister", "Node", true, false)[0]
	var at := till.trigger_area().global_position
	_check(till.money == 100.0, "starts with $%d" % till.money)
	var lying: Array = game.level.find_children("Tip*", "RigidBody3D", true, false)
	_check(lying.size() == 10, "%d notes lie about" % lying.size())
	var worth := {2: "a", 10: "a", 50: "a"}
	for path in CashRegister.NOTES:
		worth[CashRegister.NOTES[path]] = path
	var money := till.money
	for dollars in worth:
		var note := _part_of(worth[dollars])
		note.global_position = at + Vector3.UP * 2.0
		money += dollars
		await _until(func(): return till.money == money, 2.0)
		_check(till.money == money and not is_instance_valid(note), "a $%d note dropped on it: $%d" % [dollars, till.money])
	money += 2.0
	lying[0].global_position = at + Vector3.UP * 2.0
	lying[0].sleeping = false
	await _until(func(): return till.money == money, 2.0)
	_check(till.money == money, "one of those that lay about: $%d" % till.money)
	# Held inside, and then let go there, by a hand.
	var held := _part_of(worth[10])
	var arm: PlayerArm = _player().right_arm
	arm.set_physics_process(false)
	arm.set_process(false)
	_player().set_physics_process(false)
	arm.grab(held)
	held.global_position = at
	await create_timer(0.4).timeout
	_check(till.money == money and is_instance_valid(held), "not while a hand holds it")
	held.global_position = at
	arm.drop()
	money += 10.0
	await _until(func(): return till.money == money, 1.0)
	_check(till.money == money, "but when it lets go inside: $%d" % till.money)
	_check(game.find_child("Display", true, false).text == "$%d" % int(till.money), "the display says %s" % game.find_child("Display", true, false).text)
	for amount in [0, 2, 8, 12, 18, 50, 76]:
		var notes := CashRegister.notes_for(amount).map(func(n): return CashRegister.NOTES[n])
		_check(notes.reduce(func(a, b): return a + b, 0) == amount and notes.size() <= 8, "$%d is %s" % [amount, notes])


# --- what they share ----------------------------------------------------------

## A closed burger, floating by itself.
func _burger(parts: Array) -> RigidBody3D:
	var bun := _part("bun-bottom")
	bun.freeze = true
	_built += 1
	bun.global_position = AWAY + Vector3(_built % 50, 0, 0) * 5.0
	var stack := BurgerStacking.of(bun)
	stack._area.monitoring = false
	for part in parts + ([] if parts[-1] is int and parts[-1] == T.TOP_BUN else [T.TOP_BUN]):
		var how: Array = part if part is Array else [part, 1.0 if BurgerMenu._is_meat(part) else 0.0]
		var body := _part_of(RAT) if how[0] == T.RAT else _part(SCENES[how[0]])
		if Rat.of(body):
			Rat.of(body).drown()
		Food.of(body).cooked = how[1]
		Food.of(body).overcooked = how[2] if how.size() > 2 else 0.0
		stack._add(body)
	stack.complete = true
	return bun


func _part(food: String) -> RigidBody3D:
	return _part_of("res://assets/Resources/prefabs/food/%s.tscn" % food)


func _part_of(scene: String) -> RigidBody3D:
	var body: RigidBody3D = load(scene).instantiate()
	if CashRegister.NOTES.has(scene):
		body.name = "Tip"
	game.add_child(body, true)
	body.global_position = Vector3(0, 7, -10)
	body.set_meta("last_held_by", _player())
	return body


## Somebody who has just sat down and ordered that.
func _customer(order: String) -> NPC:
	var spawner: SpawnNPC = game.find_children("SpawnNPC", "Node", true, false)[0]
	var npc := spawner.spawn_npc(NPC.Wants.TO_FIND_SEAT, 1)
	NPC.npcs_waiting += 1
	await _until(func(): return npc.target_seat != null, 5.0)
	npc._sit()
	npc.target_seat.get_table().food_order.assign([order])
	await physics_frame
	return npc


func _serve_at(table: Table, bun: RigidBody3D) -> RigidBody3D:
	var plate := _part_of("res://assets/Resources/prefabs/plates/plate.tscn")
	plate.freeze = true
	plate.global_position = AWAY
	bun.global_position = AWAY + Vector3.UP * 0.5
	Plate.of(plate)._serve(bun)
	await physics_frame
	plate.global_position = table.trigger_area().global_position + Vector3.UP * 0.3
	plate.freeze = false
	return plate


## The notes customers threw (not those of the level).
func _notes() -> Array:
	return game.find_children("*", "RigidBody3D", true, false).filter(func(b): return CashRegister.NOTES.has(b.scene_file_path) and not b.is_queued_for_deletion())


func _line(verdict: BurgerMenu.Verdict) -> String:
	return str(verdict).replace("\n", ", ")


func _until(done: Callable, longest: float) -> void:
	var end := Time.get_ticks_msec() + longest * 1000.0
	while not done.call() and Time.get_ticks_msec() < end:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("%s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _player() -> Player:
	return game.players.values()[0]
