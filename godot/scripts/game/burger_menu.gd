class_name BurgerMenu
## Port of the static Menu class (menu.cs): the burgers customers can order,
## and what they pay for what they are given.
##
## (The original counted points, but threw 2 to 7 notes of $2 by chance: one
## slice of bacon between buns got as much as many a perfect burger. Here
## each order has a price, and how good the burger is decides how much of it
## is paid.)

const T := Food.Type

enum Grade { WRONG, BAD, GOOD, PERFECT }

## Ingredients from the bottom bun up; each recipe ends with the top bun.
const RECIPES := {
	"Citizen": [T.PATTY, T.CHEESE, T.LETTUCE, T.TOP_BUN],
	"Family": [T.PATTY, T.CHEESE, T.BUN, T.PATTY, T.CHEESE, T.LETTUCE, T.TOP_BUN],
	"Worker": [T.PATTY, T.CHEESE, T.PATTY, T.CHEESE, T.TOP_BUN],
	"President": [T.CHEESE, T.PATTY, T.LETTUCE, T.TOMATO, T.TOMATO, T.TOP_BUN],
	"Mayor": [T.PATTY, T.LETTUCE, T.TOMATO, T.TOMATO, T.BACON, T.BACON, T.TOP_BUN],
	"Boss": [T.PATTY, T.CHEESE, T.PATTY, T.BACON, T.BACON, T.TOP_BUN],
}
const ITEM_NAMES: Array[String] = ["Citizen", "Family", "Worker", "President", "Mayor", "Boss"]

## Dollars for a perfect one.
const PRICES := {"Citizen": 8, "Family": 18, "Worker": 12, "President": 12, "Mayor": 14, "Boss": 14}
const SMALLEST_NOTE := 2  ## what is paid is rounded down to these
const SHARES := {Grade.WRONG: 0.0, Grade.BAD: 0.25, Grade.GOOD: 0.75, Grade.PERFECT: 1.0}  ## of the price
const FROM := {Grade.PERFECT: 0.95, Grade.GOOD: 0.75, Grade.BAD: 0.5}  ## how much of the order has to be right
const WEIGHTS := {T.PATTY: 2.0, T.CHEESE: 1.0, T.LETTUCE: 1.0, T.BUN: 1.0, T.TOMATO: 0.5, T.BACON: 0.5}  ## in the order
const EXTRA_COSTS := 0.1  ## of the order, for each thing in it that nobody asked for
const DONE := 0.8  ## cooked this far, meat is done
const QUICK := 90.0  ## seconds from the order to the burger
const BONUS := 2  ## dollars, for a perfect one: when quick, and when stacked as in the picture

## With the order in it and this many layers (without the outer buns), what
## else is in it makes it worth more: [layers, times the price, what it is called].
const SIZES := [[25, 4.0, "CRAZY HAMBURGER!"], [16, 2.0, "GIANT BURGER!"], [10, 1.5, "BIG BURGER!"]]

## A secret: customers love a roast rat. (Raw, they do not pay.)
const RAT_KING_PAYS := 50  ## at least, for the first of the day
const RAT_TIMES := 2.0  ## the price, for the others

const NAMES := {T.PATTY: "PATTY", T.CHEESE: "CHEESE", T.LETTUCE: "LETTUCE", T.BUN: "BUN", T.TOMATO: "TOMATO", T.BACON: "BACON", T.RAT: "RAT"}
const TITLES := {Grade.WRONG: "WRONG!", Grade.BAD: "BAD", Grade.GOOD: "GOOD", Grade.PERFECT: "PERFECT!"}

## Speech-bubble picture of each order.
const ORDER_MATERIAL := "res://assets/Resources/ui/materials/%s.tres"


## What a customer thinks of a burger.
class Verdict:
	var grade := Grade.WRONG
	var pay := 0  ## dollars
	var title := ""
	var remark := ""  ## what was the matter with it, or what they liked
	var is_special := false  ## a big one, or the secret
	var from_rat_king := false  ## the first roast rat of the day

	func _to_string() -> String:
		return "%s $%d%s" % [title, pay, "" if remark == "" else "\n" + remark]


static func random_order() -> String:
	return ITEM_NAMES[randi() % ITEM_NAMES.size()]


static func _stack_of(food: Food) -> Array[Food]:
	if food == null or not is_instance_valid(food):
		return []
	var stack := BurgerStacking.of(food.body)
	return stack.food_on_burger if stack else []


## Menu.CompareAgainstFood: the burger is exactly the recipe, in order.
static func matches(order: String, food: Food) -> bool:
	if food == null or food.type != Food.Type.BUN or not RECIPES.has(order):
		return false
	var stack := _stack_of(food)
	var recipe: Array = RECIPES[order]
	if stack.size() != recipe.size():
		return false
	for i in stack.size():
		if not is_instance_valid(stack[i]) or stack[i].type != recipe[i]:
			return false
	return true


static func _is_meat(type: Food.Type) -> bool:
	return type in [T.PATTY, T.BACON, T.RAT]


## 0 to 1: meat has to be done, the rest fresh, and nothing burnt.
static func how_well_made(food: Food) -> float:
	var done := minf(food.cooked / DONE, 1.0) if _is_meat(food.type) else 1.0 - food.cooked
	return done * (1.0 - food.overcooked)


static func _complaint(food: Food) -> String:
	var what: String = "MEAT" if _is_meat(food.type) else NAMES.get(food.type, "FOOD")
	if food.is_burnt():
		return "BURNT " + what
	return ("RAW " if _is_meat(food.type) else "COOKED ") + what


## What the customer who ordered `order` and `waited` so many seconds pays
## for the burger on the bottom bun `food`. `rat_king`: the first roast rat of
## the day is still to come.
static func judge(order: String, food: Food, waited := INF, rat_king := false) -> Verdict:
	var verdict := Verdict.new()
	verdict.title = TITLES[Grade.WRONG]
	var parts: Array = _stack_of(food).filter(func(f): return is_instance_valid(f) and f.type != T.TOP_BUN)
	var rats := parts.filter(func(f): return f.type == T.RAT)
	if rats.any(func(f): return f.cooked < DONE):
		verdict.remark = "RAW RAT"
		return verdict
	if not parts.any(func(f): return f.type in [T.PATTY, T.RAT]):
		verdict.remark = "NO MEAT"
		return verdict

	# Each thing asked for is there or not: the best of its kind counts. A rat
	# stands in for a patty that is not there, and otherwise nobody minds it.
	parts.sort_custom(func(a, b): return how_well_made(a) > how_well_made(b) if (a.type == T.RAT) == (b.type == T.RAT) else b.type == T.RAT)
	var wanted: Array = (RECIPES[order] as Array).slice(0, -1)
	var worth: float = wanted.reduce(func(sum, type): return sum + WEIGHTS[type], 0.0)
	var right := 0.0
	var layers := 0  ## that are good to eat
	var extras: Array[Food] = []
	var lost := {}  ## complaint -> how much of the order it spoils
	for part: Food in parts:
		var made := how_well_made(part)
		if made >= DONE:
			layers += 1
		var at := wanted.find(part.type if part.type != T.RAT else T.PATTY)
		if at == -1:
			if part.type != T.RAT:
				extras.append(part)
			continue
		var weight: float = WEIGHTS[wanted[at]] / worth
		wanted.remove_at(at)
		right += weight * made
		if made < 1.0:
			_add_up(lost, _complaint(part), weight * (1.0 - made))
	for type in wanted:
		_add_up(lost, "NO " + NAMES[type], WEIGHTS[type] / worth)

	var bad_extras := extras.filter(func(f): return how_well_made(f) < DONE)
	var times := 1.0
	if _reaches(right - EXTRA_COSTS * bad_extras.size(), Grade.GOOD):
		for size in SIZES:
			if layers >= size[0]:
				times = size[1]
				verdict.title = size[2]
				verdict.is_special = true
				extras.assign(bad_extras)
				break
	for extra in extras:
		_add_up(lost, _complaint(extra) if verdict.is_special else "TOO MANY EXTRAS", EXTRA_COSTS)
	right -= EXTRA_COSTS * extras.size()

	for grade in FROM:
		if _reaches(right, grade):
			verdict.grade = grade
			break
	if not verdict.is_special:
		verdict.title = TITLES[verdict.grade]
	var worst := ""
	for complaint in lost:
		if worst == "" or lost[complaint] > lost[worst]:
			worst = complaint
	if verdict.grade != Grade.PERFECT:
		verdict.remark = worst
	if verdict.grade == Grade.WRONG and not (worst.begins_with("RAW") or worst.begins_with("BURNT")):
		verdict.remark = "NOT MY ORDER"

	var likes_rat := not rats.is_empty() and verdict.grade >= Grade.GOOD
	if likes_rat:
		times = maxf(times, RAT_TIMES)
	verdict.pay = floori(PRICES[order] * SHARES[verdict.grade] * times / SMALLEST_NOTE + 0.001) * SMALLEST_NOTE
	if verdict.grade == Grade.PERFECT:
		var liked: Array[String] = []
		if waited < QUICK:
			liked.append("QUICK +$%d" % BONUS)
		if matches(order, food):
			liked.append("LIKE THE PICTURE +$%d" % BONUS)
		verdict.pay += BONUS * liked.size()
		verdict.remark = "\n".join(liked)
	if likes_rat:
		if rat_king:
			verdict.from_rat_king = true
			verdict.title = "THE RAT KING APPROVES!"
			verdict.remark = ""
			verdict.pay = maxi(verdict.pay, RAT_KING_PAYS)
		elif not verdict.is_special:
			verdict.title = "MYSTERY MEAT!"
		verdict.is_special = true
	return verdict


static func _reaches(right: float, grade: Grade) -> bool:
	return right > FROM[grade] - 0.001


static func _add_up(sums: Dictionary, what: String, more: float) -> void:
	sums[what] = sums.get(what, 0.0) + more
