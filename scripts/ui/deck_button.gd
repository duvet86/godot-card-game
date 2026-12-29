class_name DeckButton
extends Button
## A deck to choose on the home screen.


func show_deck(deck: DeckData, legal: bool) -> void:
	disabled = not legal
	%Name.text = deck.name
	%About.text = deck.about if legal else "Unfinished"
	var lead: CardData = null
	var elements := {}
	for id in deck.card_list():
		var card := Cards.find(id)
		if card and card.is_creature():
			elements[card.element] = true
			if lead == null or card.form > lead.form:
				lead = card
	if lead:
		%Picture.texture = lead.picture
	for element: CardData.Element in elements:
		var chip := Label.new()
		chip.text = CardData.ELEMENT_NAMES[element]
		chip.theme_type_variation = &"Chip"
		var style: StyleBoxFlat = chip.get_theme_stylebox("normal", &"Chip").duplicate()
		style.bg_color = CardData.ELEMENT_COLORS[element]
		chip.add_theme_stylebox_override("normal", style)
		%Elements.add_child(chip)
