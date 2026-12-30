class_name Showcase
extends SubViewportContainer
## A turntable for looking at models. Drag to spin it.

## Backdrop for each element, then charms and traps.
const ELEMENT_TINTS: Array[Color] = [
	Color("33323f"), Color("7a2419"), Color("285230"), Color("5a4a3f"), Color("4b4a86"), Color("123f63"),
]
const TRAP_TINT := Color("26313f")

## Distance between creatures in a wide showcase, which has room for four big ones.
const SPACING := 2.95

## Spreads the creatures out evenly. Otherwise three stand close together, smallest first.
@export var wide := false
## Ids of the cards to show side by side: up to three, or up to four in a wide showcase.
@export var card_ids: Array[String] = []

var _spin := -0.4
var _dragging := false


func _ready() -> void:
	show_cards(card_ids)


func show_cards(ids: Array[String]) -> void:
	card_ids = ids
	for child in %Stands.get_children():
		child.queue_free()
	if ids.is_empty():
		return
	var tallest := 0.0
	for i in ids.size():
		var stand := ModelAnimator.new()
		%Stands.add_child(stand)
		stand.card = Cards.find(ids[i])
		if wide:
			stand.position.x = (i - (ids.size() - 1) / 2.0) * SPACING
		elif ids.size() == 2:
			stand.position.x = [-1.3, 1.1][i]
		elif ids.size() == 3:
			stand.position.x = [-1.9, -0.35, 1.6][i]
		tallest = maxf(tallest, stand.card.form)
	_spin = -0.4 if ids.size() == 1 else 0.0
	var single := ids.size() == 1
	%Camera.position = Vector3(0, 1.0 + 0.25 * tallest, 5.0 + tallest * 0.75) if single else Vector3(0, 2.6, 8.4)
	%Camera.look_at(Vector3(0, 0.75 + 0.1 * tallest if single else 1.05, 0))
	var lead := Cards.find(ids[0])
	var tint := TRAP_TINT if lead.kind == CardData.Kind.TRAP else ELEMENT_TINTS[lead.element]
	%Environment.environment.background_color = tint
	%Environment.environment.fog_light_color = tint
	(%Floor.material_override as StandardMaterial3D).albedo_color = tint.lightened(0.15)


func _process(delta: float) -> void:
	if not _dragging:
		_spin += delta * 0.5
	for stand: Node3D in %Stands.get_children():
		# A group sways so every creature keeps facing you; a single one goes right round.
		stand.rotation.y = _spin if card_ids.size() == 1 or _dragging else sin(_spin) * 0.45


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_spin += event.relative.x * 0.01
