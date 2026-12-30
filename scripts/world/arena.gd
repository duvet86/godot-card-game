class_name Arena
extends Node3D
## The battlefield. sync() makes it match a MatchState; it never changes the match.

## Seconds from the start of an attack to contact.
const IMPACT := 0.26
const CREATURE := preload("res://scenes/creature.tscn")
const EMPTY_PAD := Color("737a94")
## Colour of each element effect, and of Infuse and Deep Roots, here and in the words that float up. Named after its event.
const EFFECT_COLORS: Dictionary[String, Color] = {
	stoke = Color("ff8a2a"), tend = Color("9be36a"), ram = Color("a6ecff"), drift = Color("d9d2ff"), ebb = Color("4fb4ff"),
	infuse = Color("ffcf4a"), regrow = Color("9be36a"), guard = Color("f2f0e4"), shift = Color("f2f0e4"),
}
## Seconds an attacker needs to get back to its place.
const RETURN := 0.34

## Creatures on the board, by Kith.uid.
var _creatures: Dictionary[int, Creature] = {}
var _jolt := 0.0
var _camera_home: Vector3
var _targets: Array[Vector2i] = []

@onready var camera: Camera3D = %Camera
@onready var _lanes: Array[Node] = %Lanes.get_children()
@onready var _hearths: Array[Node3D] = [%HearthYou, %HearthRival]


func _ready() -> void:
	_camera_home = camera.position


func _process(delta: float) -> void:
	if not visible:
		return
	var t := Time.get_ticks_msec() / 1000.0
	# The camera stays still, except for a shake when something lands.
	_jolt = move_toward(_jolt, 0.0, delta * 3.0)
	camera.position = _camera_home + Vector3(sin(t * 91), cos(t * 77), 0) * _jolt * 0.09
	for target in _targets:
		var material := _frame(target.x, target.y).material_override as StandardMaterial3D
		material.emission_energy_multiplier = 0.8 + sin(t * 5) * 0.3


func pad(side: int, lane: int) -> Node3D:
	return _lanes[lane].get_child(side)


func _frame(side: int, lane: int) -> MeshInstance3D:
	return pad(side, lane).get_node("Frame")


## Where a pad's centre appears on screen, for lining up the interface.
func screen_position(side: int, lane: int) -> Vector2:
	return camera.unproject_position(pad(side, lane).global_position)


## Draws one of everything that appears during a match, for two frames. A browser prepares each
## kind of material the first time it's drawn, which would otherwise freeze the first match.
func warm_up() -> void:
	var was_visible := visible
	show()
	var things: Array[Node3D] = [CREATURE.instantiate()]
	add_child(things[0])
	(things[0] as Creature).model.card = Cards.find("grittle")
	for part: String in ["bubble", "vines", "fire", "wall", "glow"]:
		(things[0].get(part) as Node3D).show()
	for effect: Node3D in [%Burst, %Beam, %Ring]:
		var copy: Node3D = effect.duplicate()
		add_child(copy)
		copy.show()
		things.append(copy)
	(things[1] as CPUParticles3D).emitting = true
	var trap: Node3D = pad(0, 0).get_node("Trap")
	var had_trap := trap.visible
	trap.show()
	for i in 2:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	trap.visible = had_trap
	for thing in things:
		thing.queue_free()
	visible = was_visible


func clear() -> void:
	for creature: Creature in _creatures.values():
		creature.queue_free()
	_creatures.clear()


func sync(m: MatchState) -> void:
	var wait := 0.0
	for e in m.events:
		match e.type:
			"attack":
				wait = IMPACT
				_creature_at(e.side, e.lane).attack(IMPACT)
			"hit":
				var hurt := _creature_at(e.side, e.lane)
				if hurt:
					hurt.flinch(wait)
					_burst(hurt.position + Vector3.UP * 0.8, hurt.model.card.color(), 10, wait)
			"health":
				_burst(_hearths[e.side].position + Vector3.UP * 0.6, Color("ff8a3c"), 14, wait)
			"trap":
				_burst(Vector3(pad(e.side, e.lane).global_position.x, 0.3, 0), Color("ffb347"), 22, wait * 0.6)
			"stoke", "tend", "ram", "drift", "ebb", "infuse", "regrow":
				_show_effect(e, wait)

	var present := {}
	for side in 2:
		for lane in MatchState.LANES:
			var kith := m.players[side].lanes[lane]
			var at := pad(side, lane).global_position
			_show_pad(side, lane, kith, m.players[side].traps[lane] != "")
			if kith == null:
				continue
			present[kith.uid] = true
			if not _creatures.has(kith.uid):
				var creature: Creature = CREATURE.instantiate()
				%Creatures.add_child(creature)
				creature.arrive(kith, side, lane, at)
				_creatures[kith.uid] = creature
				_beam(at, kith.card.color())
				continue
			var here := _creatures[kith.uid]
			if here.lane != lane:
				here.move_to(lane, at)
			if here.model.card != kith.card:
				here.evolve(kith.card)
				_beam(at, kith.card.color())
				_burst(at + Vector3.UP * 0.9, kith.card.color(), 20, 0.45)
			here.show_state(kith)
		var glow := maxf(0.15, float(m.players[side].health) / MatchState.START_HEALTH)
		var flames: Node3D = _hearths[side].get_node("Flames")
		create_tween().tween_property(flames, "scale", Vector3.ONE * glow, 0.6)
		create_tween().tween_property(_hearths[side].get_node("Glow"), "light_energy", 1.6 * glow, 0.6)
	for uid: int in _creatures.keys():
		if not present.has(uid):
			_burst(_creatures[uid].position + Vector3.UP * 0.5, Color("f4ead0"), 18, wait + 0.55)
			_creatures[uid].leave(wait)
			_creatures.erase(uid)


## Makes these pads glow. Each is Vector2i(side, lane).
func highlight(targets: Array[Vector2i]) -> void:
	for target in _targets:
		(_frame(target.x, target.y).material_override as StandardMaterial3D).emission_energy_multiplier = 0.0
	_targets = targets


func _creature_at(side: int, lane: int) -> Creature:
	for creature: Creature in _creatures.values():
		if creature.side == side and creature.lane == lane:
			return creature
	return null


func _show_pad(side: int, lane: int, kith: Kith, trapped: bool) -> void:
	var face: MeshInstance3D = pad(side, lane).get_node("Face")
	(face.material_override as StandardMaterial3D).albedo_color = \
			kith.card.color().darkened(0.4) if kith else EMPTY_PAD
	pad(side, lane).get_node("Trap").visible = trapped


func _show_effect(e: Dictionary, wait: float) -> void:
	var color := EFFECT_COLORS[e.type]
	# Ebb is felt by the player, not by a creature.
	var at: Vector3 = _hearths[e.side].position if e.type == "ebb" else pad(e.side, e.lane).global_position
	match e.type:
		"stoke":
			_rise(at, color, 60, 4.2, wait)
			_rise(at, Color("ffd75a"), 30, 3.2, wait + 0.08)
			for i in 2:
				_ring(at + Vector3.UP * (0.25 + i * 0.7), color, 0.5, 1.9 - i * 0.4, wait + i * 0.1)
		"infuse":
			_rise(at, color, 30, 2.6, wait)
			_ring(at + Vector3.UP * 0.25, color, 1.9, 0.6, wait)
		"tend", "regrow":
			_rise(at, color, 16, 1.3, wait + 0.15)
			_ring(at + Vector3.UP * 0.25, color, 1.4, 0.7, wait + 0.15)
		"ram":
			# Upright, facing the way the attacker charged.
			var front := pad(1 - e.side, e.lane).global_position.lerp(at, 0.3) + Vector3.UP * 1.0
			_ring(front, color, 0.6, 1.8, wait, PI / 2)
			_burst(front, color, 34, wait)
		"drift":
			for i in 3:
				_ring(at + Vector3.UP * (0.4 + i * 0.6), color, 0.6, 1.35 - i * 0.2, wait + RETURN + i * 0.09, 0.22)
		"ebb":
			for i in 3:
				_ring(at + Vector3.UP * 0.2, color, 0.4, 2.3, wait + i * 0.16)
			_burst(at + Vector3.UP * 0.6, color, 18, wait)


## Bits that drift upwards around a creature.
func _rise(at: Vector3, color: Color, amount: int, speed: float, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var bits: CPUParticles3D = %Burst.duplicate()
	bits.position = at + Vector3.UP * 0.3
	_glow(bits, color)
	bits.amount = amount
	bits.lifetime = 0.9
	bits.explosiveness = 0.6
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 0.85
	bits.spread = 12.0
	bits.gravity = Vector3.UP
	bits.initial_velocity_min = speed * 0.5
	bits.initial_velocity_max = speed
	add_child(bits)
	bits.visible = true
	bits.emitting = true
	bits.finished.connect(bits.queue_free)


## A glowing ring that changes size as it fades. `tilt` stands it up.
func _ring(at: Vector3, color: Color, from: float, to: float, delay: float, tilt := 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var ring: MeshInstance3D = %Ring.duplicate()
	var material := _glow(ring, color)
	material.albedo_color.a = 0.9
	add_child(ring)
	ring.position = at
	ring.rotation.x = tilt
	ring.scale = Vector3.ONE * from
	ring.visible = true
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "scale", Vector3.ONE * to, 0.6)
	if tilt < 1.0: # an upright ring would turn its edge to the camera
		tween.tween_property(ring, "rotation:y", 2.5, 0.6)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ring.queue_free)


## Bits that fly out when something lands, breaks or evolves.
func _burst(at: Vector3, color: Color, amount: int, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var bits: CPUParticles3D = %Burst.duplicate()
	add_child(bits)
	bits.position = at
	_glow(bits, color)
	bits.amount = amount
	bits.visible = true
	bits.emitting = true
	bits.finished.connect(bits.queue_free)
	_jolt = 1.0


## Gives a mesh or its particles a plain colour that light doesn't change. Done with a glow on
## black, because an unshaded material would be one more kind for a browser to prepare.
func _glow(thing: GeometryInstance3D, color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = thing.material_override.duplicate()
	material.emission = color
	thing.material_override = material
	return material


func _beam(at: Vector3, color: Color) -> void:
	var beam: MeshInstance3D = %Beam.duplicate()
	var material: StandardMaterial3D = beam.material_override.duplicate()
	material.albedo_color = Color(color, 0.4)
	material.emission = color
	beam.material_override = material
	add_child(beam)
	beam.position = Vector3(at.x, 2.5, at.z)
	beam.visible = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(beam, "scale", Vector3(0.02, 1, 0.02), 0.75)
	tween.tween_callback(beam.queue_free)
