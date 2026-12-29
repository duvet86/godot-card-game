class_name DeckPick
extends VBoxContainer
## A card in the deck builder, with buttons to add or remove copies.

signal changed(card: CardData, by: int)
signal looked_at(card: CardData)

var card: CardData


func show_card(new_card: CardData) -> void:
	card = new_card
	%Card.show_card(card)
	%Card.pressed.connect(func() -> void: looked_at.emit(card))
	%Remove.pressed.connect(func() -> void: changed.emit(card, -1))
	%Add.pressed.connect(func() -> void: changed.emit(card, 1))


func show_count(count: int, deck_full: bool) -> void:
	%Count.text = str(count)
	%Remove.disabled = count == 0
	%Add.disabled = deck_full or count >= DeckData.MAX_COPIES
	%Card.set_state(true, count > 0)
