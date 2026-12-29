class_name CardView
extends Button
## A card as it appears in your hand, in the deck builder and in reveals.

signal drag_started

const MOVE_ROW := preload("res://scenes/ui/move_row.tscn")

var card: CardData
## Position in the hand. Dropping the card on the board hands this over.
var hand_index := -1
## Whether it can be played right now, and so dragged.
var playable := false


func show_card(new_card: CardData) -> void:
	card = new_card
	%Cost.text = str(card.cost)
	%Name.text = card.name
	%Picture.texture = card.picture
	%Health.text = "%d HP" % card.health if card.is_creature() else ""
	match card.kind:
		CardData.Kind.CHARM: %Type.text = "Charm"
		CardData.Kind.TRAP: %Type.text = "Trap, set face down"
		_: %Type.text = "From " + Cards.find(card.evolves_from).name if card.evolves_from else card.element_name()
	%Text.text = card.text
	%Text.visible = not card.is_creature()
	for child in %Moves.get_children():
		child.queue_free()
	for move in card.moves:
		var row: MoveRow = MOVE_ROW.instantiate()
		%Moves.add_child(row)
		row.theme_type_variation = &"MovePlain"
		row.mouse_filter = MOUSE_FILTER_IGNORE
		row.focus_mode = FOCUS_NONE
		row.custom_minimum_size.y = 34
		row.show_move(move, move.damage)
	var paper: StyleBoxFlat = %Paper.get_theme_stylebox("panel").duplicate()
	paper.bg_color = card.color()
	%Paper.add_theme_stylebox_override("panel", paper)


## `reason` is a short badge saying why the card can't be used, or "".
func set_state(can_play: bool, chosen: bool, reason := "") -> void:
	playable = can_play
	%Reason.text = reason
	%Reason.visible = reason != ""
	%Paper.modulate = Color.WHITE if can_play or reason == "" else Color(0.68, 0.7, 0.7)
	%Chosen.visible = chosen


func _get_drag_data(at_position: Vector2) -> Variant:
	if not playable or hand_index < 0:
		return null
	var ghost: CardView = load("res://scenes/ui/card_view.tscn").instantiate()
	var holder := Control.new()
	holder.add_child(ghost)
	ghost.show_card(card)
	ghost.scale = Vector2.ONE * 0.8
	ghost.position = -at_position * 0.8
	ghost.rotation_degrees = -3
	set_drag_preview(holder)
	drag_started.emit()
	return {hand = hand_index}
