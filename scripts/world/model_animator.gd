class_name ModelAnimator
extends Node3D
## Holds a card's 3D model and gives it idle motion.
##
## Parts move according to their name in the model file, so a model made in Blender can
## use the same motions. Start a part's name with one of these:
##   flame_   flickers               hover_   floats up and down     bounce_  hops
##   wing_    flaps about its Y axis  swing_   rocks about Z          sock_    ripples about Z
##   spin_    turns about Z           wobble_  tips slightly           jaw_     opens about X

const KINDS := ["flame", "hover", "bounce", "wing", "swing", "sock", "spin", "wobble", "jaw"]

@export var card: CardData:
	set(value):
		if card != value:
			card = value
			_rebuild()

## Seconds added to the clock, so creatures don't all move together.
var offset := 0.0
var _parts: Array[Dictionary] = []


func _process(_delta: float) -> void:
	pose(Time.get_ticks_msec() / 1000.0 + offset)


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
	_parts.clear()
	if card == null or card.model == null:
		return
	var model := card.model.instantiate()
	add_child(model)
	for node: Node3D in model.find_children("*", "Node3D"):
		var kind := node.name.get_slice("_", 0)
		if kind in KINDS:
			_parts.append({node = node, kind = kind, rest = node.transform, phase = _parts.size() * 1.3})


func pose(t: float) -> void:
	for part in _parts:
		var node: Node3D = part.node
		var rest: Transform3D = part.rest
		var phase: float = part.phase
		var turn := Basis.IDENTITY
		var lift := 0.0
		match part.kind:
			"flame":
				turn = Basis(Vector3.BACK, sin(t * 5 + phase) * 0.08).scaled(
						Vector3(1 + sin(t * 9 + phase) * 0.06, 1 + sin(t * 13 + phase) * 0.12, 1))
			"hover": lift = sin(t * 1.8 + phase) * 0.07
			"bounce": lift = absf(sin(t * 2.2 + phase)) * 0.06
			"wing": turn = Basis(Vector3.UP, 0.1 - sin(t * 7) * 0.45)
			"swing": turn = Basis(Vector3.BACK, sin(t * 1.7 + phase) * 0.1)
			"sock": turn = Basis(Vector3.BACK, sin(t * 2.4 - phase * 0.6) * 0.13)
			"spin": turn = Basis(Vector3.BACK, t * 1.2)
			"wobble": turn = Basis(Vector3.BACK, sin(t * 1.4 + phase) * 0.03)
			"jaw": turn = Basis(Vector3.RIGHT, -0.1 - maxf(0, sin(t * 1.6)) * 0.16)
		node.transform = Transform3D(rest.basis * turn, rest.origin + Vector3.UP * lift)
