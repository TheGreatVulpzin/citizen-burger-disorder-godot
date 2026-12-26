extends UnityComponent
## Port of Sink.cs: spawns soap bubbles on whatever enters the water and
## slowly washes dirty plates that stay in it. A player's hand makes bubbles
## as long as it is in the water (in the original it made none).

const BUBBLES := "res://assets/Resources/prefabs/dishwashing/bubbles.tscn"
const WASH_SPEED := 0.1  ## dirt removed per second
const BUBBLE_MATERIAL := "res://assets/Material/SoapBubble.tres"
## Bubbles prefab: the emitter runs for DestroyAfterTime.existForDuration.
const BUBBLES_EMIT_FOR := 4.0
const HAND_BUBBLES := 20  ## at a time
const HAND_REACH := 0.25  ## from the middle of the hand to where it gets wet

var _area: Area3D
var _bubbles: PackedScene
var _water := AABB()
var _hands := {}  ## instance id of an arm -> the bubbles its hand makes


func _ready() -> void:
	_area = trigger_area()
	if _area == null:
		set_physics_process(false)
		return
	if ResourceLoader.exists(BUBBLES):
		_bubbles = load(BUBBLES)
	for shape: CollisionShape3D in _area.find_children("*", "CollisionShape3D", false):
		var size := (shape.shape as BoxShape3D).size
		_water = shape.global_transform * AABB(size * -0.5, size)
	_area.body_entered.connect(_on_body_entered)
	_area.area_entered.connect(_on_area_entered)


func is_for_show() -> bool:
	return true  # (it bubbles; the washing is up to the host's game)


func notices_for_show() -> bool:
	return true


func _physics_process(delta: float) -> void:
	_bubble_hands()
	if Net.is_guest():
		return
	for b in _area.get_overlapping_bodies():
		var plate := Plate.of(b)
		if plate and plate.get_dirt() > 0.0:
			plate.set_dirt(plate.get_dirt() - delta * WASH_SPEED)


## (In every game by itself, for everybody's hands.)
func _bubble_hands() -> void:
	for player: Player in get_tree().get_nodes_in_group("Player"):
		for arm: PlayerArm in [player.left_arm, player.right_arm]:
			var at := arm.hand.global_position
			var is_wet := arm.visible and _water.grow(HAND_REACH).has_point(at)
			var id := arm.get_instance_id()
			if is_wet:
				if not _hands.has(id):
					_hands[id] = _make_hand_bubbles()
				_hands[id].global_position = Vector3(at.x, _water.end.y, at.z)
			if _hands.has(id) and _hands[id].emitting != is_wet:
				_hands[id].emitting = is_wet  # (the last ones still rise and fade)
	for id: int in _hands.keys():
		if not is_instance_id_valid(id):
			_hands[id].queue_free()
			_hands.erase(id)


func _make_hand_bubbles() -> CPUParticles3D:
	var bubbles := make_bubbles()
	bubbles.amount = HAND_BUBBLES
	bubbles.local_coords = false  # (they stay behind when the hand moves on)
	bubbles.emission_box_extents = Vector3(0.6, 0.05, 0.6)
	bubbles.emitting = false
	add_child(bubbles)
	return bubbles


func _on_body_entered(b: Node3D) -> void:
	if _bubbles:
		var fx: Node3D = _bubbles.instantiate()
		spawn_in_world(fx)
		fx.global_transform = Transform3D(Basis(), b.global_position)
		var p := make_bubbles()
		fx.add_child(p)
		p.emitting = true
		# Stop making bubbles after 4 s, and let the last ones rise and fade.
		# (A tween of its own: it goes away with the bubbles if the game ends.)
		var steps := fx.create_tween()
		steps.tween_property(p, "emitting", false, 0.0).set_delay(BUBBLES_EMIT_FOR)
		steps.tween_callback(fx.queue_free).set_delay(p.lifetime)
	if Net.is_guest():
		return
	# A rat dropped in the water lets go of its loot and drowns (stops moving).
	var rat := Rat.of(b)
	if rat:
		rat.drown()
	# Burning objects are put out.
	var flamable := Flamable.of(b)
	if flamable and flamable.is_on_fire:
		flamable.fire_burn_out()
	# Water washes the pencil off the notepad and its pages (the original
	# only cleaned the staff menu, which is not in the level).
	var drawing := DrawTexture.of(b)
	if drawing:
		drawing.wash()



## A burning arm dipped in the water ("FireCatcher" area of a player arm).
func _on_area_entered(a: Area3D) -> void:
	var flamable := Flamable.of(a.get_parent())
	if flamable and flamable.is_on_fire:
		flamable.fire_burn_out()


## The bubbles prefab's legacy particle emitter, which the converter cannot
## translate (EllipsoidParticleEmitter + ParticleAnimator + ParticleRenderer):
## 2-5 bubbles a second, 0.01-0.3 wide, living 1-2 s, rising at 0.2 with a
## random drift, from a flat 1 x 0.1 x 1 ellipsoid, SoapBubble material.
static func make_bubbles() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Bubbles"
	p.amount = 8
	p.lifetime = 2.0
	p.lifetime_randomness = 0.5
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.0, 0.1, 1.0)
	p.direction = Vector3.UP
	p.spread = 35.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.4
	# ParticleAnimator.rndForce: bubbles wobble as they rise.
	p.tangential_accel_min = -0.3
	p.tangential_accel_max = 0.3
	p.scale_amount_min = 0.01
	p.scale_amount_max = 0.3
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(0.15, 1.0))
	curve.add_point(Vector2(0.85, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := (load(BUBBLE_MATERIAL) as StandardMaterial3D).duplicate()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true  # otherwise every bubble is 1 unit wide
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
