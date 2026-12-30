class_name Creature
extends Node3D
## A creature standing on the board, with its status effects and movements.

const HOME_Y := 0.14
const MODEL_SCALE := 0.82

var side := 0
var lane := 0
var leaving := false
var _facing := 0.0
var _home := Vector3.ZERO
var _attack: Tween
var _hop: Tween
var _squash: Tween

@onready var model: ModelAnimator = %Model
@onready var bubble: MeshInstance3D = %Bubble
@onready var vines: Node3D = %Vines
@onready var fire: Node3D = %Fire
@onready var wall: MeshInstance3D = %Wall
## A small copy of the card that gave it its power.
@onready var emblem: ModelAnimator = %Emblem
@onready var glow: Node3D = %Glow


func arrive(kith: Kith, on_side: int, on_lane: int, at: Vector3) -> void:
	side = on_side
	lane = on_lane
	_home = Vector3(at.x, HOME_Y, at.z)
	_facing = 0.45 if side == 0 else -0.12 # yours look back at you until they attack
	model.card = kith.card
	model.offset = randf() * 6.0
	model.scale = Vector3.ONE * MODEL_SCALE
	model.rotation.y = _facing
	wall.position.z = -0.95 if side == 0 else 0.95
	position = _home + Vector3.UP * 2.4
	scale = Vector3.ONE * 0.35
	_hop = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_hop.tween_property(self, "position", _home, 0.45)
	_hop.tween_property(self, "scale", Vector3.ONE, 0.45)
	show_state(kith)


func show_state(kith: Kith) -> void:
	bubble.visible = kith.shield > 0
	vines.visible = kith.rooted
	fire.visible = kith.burn > 0
	wall.visible = kith.guarding
	glow.visible = kith.boost > 0
	emblem.visible = kith.power != CardData.Effect.NONE
	if emblem.visible:
		emblem.card = Cards.with_power(kith.power)


func attack(impact: float) -> void:
	var ahead := -1.0 if side == 0 else 1.0
	_settle()
	_attack = create_tween().set_trans(Tween.TRANS_SINE)
	_attack.tween_property(self, "position", _home + Vector3(0, 0.3, ahead * 2.5), impact)
	_attack.parallel().tween_property(model, "rotation:y", PI if side == 0 else 0.0, impact * 0.6)
	_attack.tween_property(self, "position", _home, 0.34)
	_attack.parallel().tween_property(model, "rotation:y", _facing, 0.34)


func flinch(delay: float) -> void:
	if _squash:
		_squash.kill()
	_squash = create_tween().set_trans(Tween.TRANS_SINE)
	_squash.tween_interval(maxf(delay, 0.001))
	_squash.tween_property(self, "scale", Vector3(1.18, 0.74, 1.18), 0.1)
	_squash.tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func move_to(new_lane: int, at: Vector3) -> void:
	lane = new_lane
	_home = Vector3(at.x, HOME_Y, at.z)
	_settle()
	var middle := (position + _home) / 2 + Vector3.UP * 0.6
	_hop = create_tween().set_trans(Tween.TRANS_SINE)
	_hop.tween_property(self, "position", middle, 0.2).set_ease(Tween.EASE_OUT)
	_hop.tween_property(self, "position", _home, 0.2).set_ease(Tween.EASE_IN)


## Spins, and changes model at the fastest point. Awaits the moment of change.
func evolve(into: CardData) -> void:
	_settle()
	_hop = create_tween().set_trans(Tween.TRANS_SINE)
	_hop.tween_property(model, "rotation:y", _facing + TAU, 0.45).set_ease(Tween.EASE_IN)
	_hop.parallel().tween_property(model, "scale", Vector3.ONE * MODEL_SCALE * 0.6, 0.45)
	_hop.tween_callback(func() -> void: model.card = into)
	_hop.tween_property(model, "rotation:y", _facing + TAU * 2, 0.55).set_ease(Tween.EASE_OUT)
	_hop.parallel().tween_property(model, "scale", Vector3.ONE * MODEL_SCALE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hop.tween_callback(func() -> void: model.rotation.y = _facing)


func leave(delay: float) -> void:
	leaving = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_interval(delay + 0.2)
	tween.tween_property(self, "scale", Vector3.ONE * 0.02, 0.4)
	tween.parallel().tween_property(self, "rotation:y", rotation.y + 6.0, 0.4)
	tween.tween_callback(queue_free)


## Finishes any movement at once, so a new one starts from a clean pose.
func _settle() -> void:
	for tween: Tween in [_attack, _hop]:
		if tween and tween.is_running():
			tween.kill()
	model.scale = Vector3.ONE * MODEL_SCALE
	model.rotation.y = _facing
	scale = Vector3.ONE
