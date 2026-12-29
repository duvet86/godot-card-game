class_name Arena
extends Node3D
## The battlefield. sync() makes it match a MatchState; it never changes the match.

## Seconds from the start of an attack to contact.
const IMPACT := 0.26
const CREATURE := preload("res://scenes/creature.tscn")
const EMPTY_PAD := Color("737a94")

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
	# The camera leans a little towards the mouse, and shakes when something lands.
	var size := get_viewport().get_visible_rect().size
	var lean := (get_viewport().get_mouse_position() / size - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_jolt = move_toward(_jolt, 0.0, delta * 3.0)
	var shake := Vector3(sin(t * 91), cos(t * 77), 0) * _jolt * 0.09
	var goal := _camera_home + Vector3(lean.x * 0.8, -lean.y * 0.5, 0)
	camera.position = camera.position.lerp(goal, minf(1.0, delta * 3.0)) + shake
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


## Bits that fly out when something lands, breaks or evolves.
func _burst(at: Vector3, color: Color, amount: int, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var bits: CPUParticles3D = %Burst.duplicate()
	add_child(bits)
	bits.position = at
	bits.color = color
	bits.amount = amount
	bits.visible = true
	bits.emitting = true
	bits.finished.connect(bits.queue_free)
	_jolt = 1.0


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
